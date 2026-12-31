--!strict
-- What players report, and signs of cheating. Reports about the same player are one entry. A report about somebody from the
-- team only goes to the owner.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Panel = require(script.Parent.Parent.Panel)
local People = require(script.Parent.Parent.People)
local PlayerData = require(script.Parent.Parent.Parent.PlayerData)
local Remotes = require(script.Parent.Parent.Parent.Remotes)
local Show = require(script.Parent.Parent.Parent.Show)
local Store = require(script.Parent.Parent.Store)
local Suspicion = require(script.Parent.Parent.Parent.Suspicion)
local Words = require(script.Parent.Parent.Words)

local PER_VISIT, AGAIN, GONE = 5, 86400, 900 -- reports of one player, seconds until the same one can be reported again, and how long after leaving
local REASONS = { "Cheating", "Mean", "Spam", "Blocking", "Scam", "Unfair" }

local Reports = {}

local function manyAsync(ids: { number }): { [number]: People.Person }
	local all: { [number]: People.Person }, left = {}, #ids
	for _, id in ids do
		task.spawn(function()
			all[id] = People.readAsync(id)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return all
end

local function reasonsOf(reports: People.Reports): string
	local parts = {}
	for reason, count in reports.reasons do
		table.insert(parts, `{if reason == "Unfair" then "Unfair decision" else Panel.reasonWords(reason)} ×{count}`)
	end
	table.sort(parts)
	return table.concat(parts, ", ")
end

local function members(): { { any } }
	local list = {}
	for id, member in Store.team do
		table.insert(list, { tonumber(id), member.name })
	end
	return list
end

Panel.page("Reports", { order = 3 }, function(actor)
	local items: { any } = {}
	local function add(list: string, field: string, team: boolean)
		local ids = People.listAsync(list, 25)
		local people = manyAsync(ids)
		local any = false
		for _, id in ids do
			local person = people[id] :: any
			local reports = person[field]
			if reports then
				any = true
				local buttons: { any } = { { text = "Open", open = "Player", arg = id } }
				if not team and not reports.assigned then
					table.insert(buttons, { text = "I take it", kind = "quiet", act = "TakeReport", args = { target = id } })
				end
				if not team and actor.role ~= "Moderator" and next(Store.team) then
					table.insert(buttons, { text = "Give to", kind = "quiet", act = "AssignReport", args = { target = id }, fields = { { name = "to", label = "Who?", kind = "choice", options = members() } } })
				end
				table.insert(buttons, {
					text = "Close", kind = "quiet", act = "CloseReport", args = { target = id, team = team },
					fields = { { name = "result", label = "What was it?", kind = "choice", options = { { "Handled", "Handled" }, { "Nothing", "Nothing was wrong" } } } },
				})
				table.insert(items, {
					type = "row", text = `{person.name}: {reports.count} {if reports.count == 1 then "report" else "reports"}`, tone = if reports.count >= 3 then "bad" else nil,
					note = `{reasonsOf(reports)}. Last one {Words.ago(reports.last)}{if reports.assignedName then `. {reports.assignedName} looks at it` else ""}`, buttons = buttons,
				})
			end
		end
		if not any then
			table.insert(items, { type = "text", text = "No open reports." })
		end
	end
	if actor.role == "Owner" then
		table.insert(items, { type = "head", text = "About the team (only you see these)" })
		add("PanelTeamReports", "teamReports", true)
		table.insert(items, { type = "head", text = "About players" })
	end
	add("PanelReports", "reports", false)
	return { title = "Reports", items = items }
end)

local function assignAsync(userId: number, to: number, name: string): (boolean, string)
	local found = false
	local worked = People.changeAsync(userId, function(person)
		found = person.reports ~= nil
		if person.reports then
			person.reports.assigned, person.reports.assignedName = to, name
		end
	end)
	return worked and found, if not worked then "Roblox did not answer. Try again" elseif found then `{name} looks at it` else "This report is closed already"
end

Panel.action("TakeReport", {
	target = true,
	run = function(actor, args)
		return assignAsync(args.target, actor.id, actor.name)
	end,
})

Panel.action("AssignReport", {
	target = true, args = { to = Check.integer(-1e15, 1e15) },
	run = function(_, args)
		local member = Store.team[tostring(args.to)]
		if not member then
			return false, "This person is not in the team"
		end
		return assignAsync(args.target, args.to, member.name)
	end,
})

Panel.action("CloseReport", {
	target = true, own = true, args = { result = Check.oneOf({ "Handled", "Nothing" }), team = Check.boolean },
	run = function(actor, args)
		if args.team and actor.role ~= "Owner" then
			return false, "Only the owner sees reports about the team"
		end
		local worked = People.changeAsync(args.target, function(person)
			if args.team then
				person.teamReports = nil
			else
				person.reports = nil
			end
		end)
		if worked then
			People.mark(if args.team then "PanelTeamReports" else "PanelReports", args.target, false)
		end
		return worked, if worked then `Closed: {if args.result == "Handled" then "handled" else "nothing was wrong"}` else "Roblox did not answer. Try again"
	end,
})

---------------------------------------------------------------- signs of cheating

Panel.page("Suspicious", { order = 4 }, function()
	local items: { any } = { { type = "text", text = "One sign proves nothing: a slow connection can look the same. Watch the player before you do something." } }
	local ids = People.listAsync("PanelSuspects", 20)
	for _, player in Players:GetPlayers() do
		if Suspicion.score(player) >= 3 and not table.find(ids, player.UserId) then
			table.insert(ids, 1, player.UserId)
		end
	end
	local people = manyAsync(ids)
	for _, id in ids do
		local player = Players:GetPlayerByUserId(id)
		local signs = Suspicion.readAsync(id)
		for _, sign in if player then Suspicion.signs(player) else {} do
			table.insert(signs, sign)
		end
		local lines, counts = {}, {} :: { [string]: number }
		for _, sign in signs do
			counts[sign.kind] = (counts[sign.kind] or 0) + 1
		end
		for kind, count in counts do
			table.insert(lines, `{kind} ×{count}`)
		end
		table.sort(lines)
		local last = signs[#signs]
		table.insert(items, {
			type = "row", text = `{People.nameAsync(id)}{if people[id].watched then " (watched)" else ""}`,
			note = table.concat(lines, ", ") .. (if last then `. Last: {last.kind} {last.detail}, {Words.ago(last.at)}` else "No signs stored"),
			tone = if player and Suspicion.isHeld(player) then "bad" else nil,
			buttons = {
				{ text = "Act", open = "Player", arg = id },
				{ text = if people[id].watched then "Stop watching" else "Keep watching", kind = "quiet", act = "WatchSuspect", args = { target = id } },
				{ text = "Ignore", kind = "quiet", act = "IgnoreSuspect", args = { target = id } },
			} :: { any },
		})
	end
	if #ids == 0 then
		table.insert(items, { type = "text", text = "Nobody looks suspicious." })
	end
	return { title = "Suspicious", items = items }
end)

Panel.action("IgnoreSuspect", {
	target = true, own = true,
	run = function(_, args)
		People.changeAsync(args.target, function(person)
			person.watched = nil
		end)
		People.mark("PanelSuspects", args.target, false)
		return true, "Taken off the list"
	end,
})

Panel.action("WatchSuspect", {
	target = true, own = true,
	run = function(_, args)
		local on = false
		local worked = People.changeAsync(args.target, function(person)
			on = not person.watched
			person.watched = on or nil
		end)
		if worked and on then
			People.mark("PanelSuspects", args.target, true)
		end
		return worked, if not worked then "Roblox did not answer. Try again" elseif on then "Stays on the list" else "Not watched any more"
	end,
})

---------------------------------------------------------------- from the players

local gone: { [number]: { name: string, at: number } } = {} -- who left a moment ago
local sent: { [number]: { count: number, last: { [number]: number } } } = {} -- by user id, so joining again changes nothing

local function report(player: Player, target: number, reason: string)
	local mine = sent[player.UserId] or { count = 0, last = {} }
	sent[player.UserId] = mine
	local decision = target == 0
	if decision then
		local history = People.readAsync(player.UserId).history
		for i = #history, 1, -1 do
			local item = history[i]
			if item.byId ~= player.UserId and (item.action == "Kick" or item.action == "Mute" or item.action == "Ban") then
				target = item.byId
				break
			end
		end
	end
	local here = Players:GetPlayerByUserId(target)
	local left = gone[target]
	if target == 0 or target == player.UserId or not (here or decision or (left and os.time() - left.at < GONE)) then
		Show.say(player, "This player cannot be reported now")
		return
	elseif mine.count >= PER_VISIT or os.time() - (mine.last[target] or 0) < AGAIN then
		Show.say(player, "You reported this already. The team will look at it")
		return
	end
	mine.count += 1
	mine.last[target] = os.time()
	Show.say(player, "Thank you! The team will look at it", "good")
	local team = Panel.isOwner(target) or Store.team[tostring(target)] ~= nil or decision
	local name = if here then here.Name else People.nameAsync(target)
	People.report(target, name, reason, team)
	if team then
		Store.alert("Team", `Somebody reported {name} from the team`, target)
	else
		Panel.push("Moderator", "")
	end
end

function Reports.start()
	Remotes.on("Report", { rate = 0.2, burst = 3, args = { Check.integer(-1e15, 1e15), Check.oneOf(REASONS) } }, report)
	Players.PlayerRemoving:Connect(function(player)
		gone[player.UserId] = { name = player.Name, at = os.time() }
		for id, item in gone do
			if os.time() - item.at > GONE then
				gone[id] = nil
			end
		end
	end)
	Suspicion.held:Connect(function(player: Player)
		People.mark("PanelSuspects", player.UserId, true)
	end)
	PlayerData.alsoErase("PanelReportsHere", function(userId)
		sent[userId], gone[userId] = nil, nil
		return true
	end)
end

return Reports
