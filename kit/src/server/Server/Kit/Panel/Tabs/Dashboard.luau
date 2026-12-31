--!strict
-- The first page: how the game is doing, what needs a look, and the two emergency buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ScriptContext = game:GetService("ScriptContext")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Events = require(script.Parent.Parent.Events)
local Live = require(script.Parent.Parent.Parent.Live)
local Log = require(script.Parent.Parent.Log)
local Panel = require(script.Parent.Parent.Panel)
local People = require(script.Parent.Parent.People)
local Purchases = require(script.Parent.Parent.Parent.Purchases)
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local MANY_ERRORS, MANY_FAILED = 20, 3 -- in ten minutes, and in an hour
local QUIET = 1800 -- seconds between two alerts of the same kind
local MOST_PINS = 8

local Dashboard = {}

local function stat(label: string, value: any, tone: string?): any
	return { type = "stat", label = label, value = tostring(value), tone = tone }
end

Panel.page("Dashboard", { order = 1 }, function(actor)
	local servers, players, errors, failed = Store.serversAsync(), 0, 0, 0
	for _, server in servers do
		players += server.players
		errors += server.errors
		failed += server.failed
	end
	local running = 0
	for _, event in Events.list() do
		running += if event.startsAt <= os.time() then 1 else 0
	end
	local reports = #People.listAsync("PanelReports", 50)
	local items: { any } = {}
	if Live.isEmergency() then
		table.insert(items, { type = "text", text = "Emergency: the shop, gifts and events are closed in every server.", tone = "bad" })
	end
	if Store.state.teamFrozen then
		table.insert(items, { type = "text", text = "The whole team is paused. Only you can use the panel.", tone = "bad" })
	end
	table.insert(items, stat("Players now", players))
	table.insert(items, stat("Servers", #servers))
	table.insert(items, stat("Events on", running))
	table.insert(items, stat("Open reports", if reports >= 50 then "50+" else reports, if reports > 0 then "bad" else nil))
	if actor.role ~= "Owner" then
		return { title = "Dashboard", items = items }
	end
	table.insert(items, stat("Errors, last 10 min", errors, if errors >= MANY_ERRORS then "bad" else nil))
	table.insert(items, stat("Purchases not given, last hour", failed, if failed > 0 then "bad" else nil))

	local pins: { any } = {}
	for _, name in Store.state.pins do
		if Panel.pins[name] then
			table.insert(pins, Panel.pins[name])
		end
	end
	table.insert(pins, { text = "Choose buttons", kind = "quiet", open = "Pins" })
	table.insert(pins, { text = if Store.state.quiet then "Show my Owner sign" else "Hide my Owner sign", kind = "quiet", act = "Quiet", args = { on = not Store.state.quiet } })
	table.insert(items, { type = "head", text = "My buttons" })
	table.insert(items, { type = "buttons", buttons = pins })

	-- Above the list, which can be long exactly when these are needed.
	table.insert(items, { type = "head", text = "Emergency" })
	local emergency, frozen = Live.isEmergency(), Store.state.teamFrozen == true
	table.insert(items, { type = "buttons", buttons = {
		{
			text = if emergency then "End the emergency" else "Close shop, gifts and events", kind = if emergency then "success" else "danger", act = "Emergency", args = { on = not emergency },
			confirm = if emergency then "The shop, gifts and events open again in every server." else "This closes the shop, gifts and events in every server. You can undo it.",
		},
		{
			text = if frozen then "Let the team in again" else "Pause the whole team", kind = if frozen then "success" else "danger", act = "FreezeTeam", args = { on = not frozen },
			confirm = if frozen then "Admins and Moderators can use the panel again." else "For when somebody stole the account of an Admin. You can undo it.",
		},
	} :: { any } })

	table.insert(items, { type = "head", text = "Needs a look" })
	local any = false
	for id, member in Store.team do
		if member.role and member.trial and member.trial <= os.time() and not member.frozen then
			any = true
			table.insert(items, { type = "row", text = `{member.name} was a Moderator for 7 days`, note = "Keep, promote or remove?", buttons = { { text = "Decide", open = "Member", arg = tonumber(id) } } })
		end
	end
	local alerts = Store.alertsAsync()
	for i = #alerts, math.max(1, #alerts - 19), -1 do
		local alert = alerts[i]
		any = true
		local buttons: { any } = { { text = "Done", kind = "quiet", act = "ClearAlert", args = { id = alert.id } } }
		if alert.who then
			table.insert(buttons, 1, { text = "Open", open = if Store.team[tostring(alert.who)] then "Member" else "Player", arg = alert.who })
		end
		table.insert(items, { type = "row", text = alert.text, note = Words.ago(alert.at), tone = "bad", buttons = buttons })
	end
	if not any then
		table.insert(items, { type = "text", text = "Nothing. All is well." })
	elseif #alerts > 1 then
		table.insert(items, { type = "buttons", buttons = { { text = "All done", kind = "quiet", act = "ClearAlert", args = { id = "All" } } } })
	end
	return { title = "Dashboard", items = items }
end)

local function setState(field: string, on: boolean, yes: string, no: string): (boolean, string)
	local worked = Store.changeStateAsync(function(state: any)
		state[field] = on or nil
	end)
	return worked, if not worked then "Roblox did not answer. Try again" elseif on then yes else no
end

Panel.action("Emergency", {
	args = { on = Check.boolean },
	run = function(_, args)
		return setState("emergency", args.on, "Shop, gifts and events are closed", "Shop, gifts and events are open")
	end,
})

Panel.action("FreezeTeam", {
	args = { on = Check.boolean },
	run = function(_, args)
		return setState("teamFrozen", args.on, "The team is paused", "The team can use the panel")
	end,
})

Panel.action("Quiet", {
	args = { on = Check.boolean },
	run = function(_, args)
		return setState("quiet", args.on, "Your sign is hidden", "Your sign is there")
	end,
})

Panel.action("ClearAlert", {
	light = true, args = { id = Check.string(40) },
	run = function(_, args)
		local worked = Store.clearAlertAsync(args.id)
		return worked, if worked then "" else "Roblox did not answer. Try again"
	end,
})

---------------------------------------------------------------- the owner's own buttons

Panel.page("Pins", { tab = false }, function()
	local items: { any }, names = {}, {}
	for name in Panel.pins do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local on = table.find(Store.state.pins, name) ~= nil
		table.insert(items, { type = "row", text = Panel.pins[name].text, buttons = { { text = if on then "Take off" else "Put on the first page", kind = if on then "primary" else "quiet", act = "Pin", args = { name = name } } } })
	end
	return { title = "My buttons", items = items, back = "Dashboard" }
end)

Panel.action("Pin", {
	light = true, args = { name = Check.string(30) },
	run = function(_, args)
		if not Panel.pins[args.name] then
			return false, "There is no such button"
		end
		local full = false
		local worked = Store.changeStateAsync(function(state)
			local at = table.find(state.pins, args.name)
			full = not at and #state.pins >= MOST_PINS
			if at then
				table.remove(state.pins, at)
			elseif not full then
				table.insert(state.pins, args.name)
			end
		end)
		return worked and not full, if full then `{MOST_PINS} buttons at most` elseif worked then "" else "Roblox did not answer. Try again"
	end,
})

---------------------------------------------------------------- the log

Panel.page("Logs", { order = 13 }, function(_, arg)
	local day, words = string.match(if type(arg) == "string" then arg else "0|", "^(%d+)|(.*)$")
	local daysAgo = math.clamp(tonumber(day) or 0, 0, 90)
	local items: { any } = {
		{
			type = "form", button = { text = "Search", act = "FindLogs" },
			fields = { { name = "words", label = "Name, action or reason", kind = "text", max = 40, default = words }, { name = "days", label = "Days ago", kind = "number", min = 0, max = 90, default = daysAgo } },
		},
		{ type = "head", text = if daysAgo == 0 then "Today" else Words.date(os.time() - daysAgo * 86400) },
	}
	local shown, more = 0, 0
	for _, line in Log.readAsync(daysAgo) do
		if Log.matches(line, words or "") then
			if shown < 60 then
				shown += 1
				local parts = { `{os.date("!%H:%M", line.at)} UTC, {line.role}` }
				if line.reason then
					table.insert(parts, Panel.reasonWords(line.reason))
				end
				if line.detail then
					table.insert(parts, line.detail)
				end
				for _, item in line.proof or {} do
					table.insert(parts, item)
				end
				table.insert(items, { type = "row", text = `{line.byName}: {line.action}{if line.targetName then ` {line.targetName}` else ""}`, note = table.concat(parts, ". "), tone = if line.ok then nil else "bad" })
			else
				more += 1
			end
		end
	end
	if shown == 0 then
		table.insert(items, { type = "text", text = "Nothing on this day." })
	elseif more > 0 then
		table.insert(items, { type = "text", text = `{more} more. Search for a name to see less.` })
	end
	return { title = "Logs", items = items }
end)

Panel.action("FindLogs", {
	light = true, args = { words = Check.string(40), days = Check.integer(0, 90) },
	run = function(_, args)
		return true, "", { open = "Logs", arg = `{args.days}|{args.words}` }
	end,
})

function Dashboard.start()
	ScriptContext.Error:Connect(Store.countError)
	Purchases.failed:Connect(function(userId: number, name: string, id: string)
		Store.countFailed()
		People.changeAsync(userId, function(person)
			local list = person.failed or {}
			for _, item in list do
				if item.id == id then
					return
				end
			end
			table.insert(list, { id = id, name = name, at = os.time() })
			while #list > 20 do
				table.remove(list, 1)
			end
			person.failed = list
		end)
	end)
	Store.act:Connect(function(message)
		if message.kind == "Alert" then
			Panel.push("Owner", message.text)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			local errors, failed = Store.recent()
			if errors >= MANY_ERRORS then
				Store.alert("Errors", `{errors} errors in one server in the last 10 minutes`, nil, QUIET)
			end
			if failed >= MANY_FAILED then
				Store.alert("Purchases", `{failed} purchases could not be given in the last hour`, nil, QUIET)
			end
		end
	end)
end

return Dashboard
