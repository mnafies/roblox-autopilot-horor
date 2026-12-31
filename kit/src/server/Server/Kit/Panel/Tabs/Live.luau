--!strict
-- What happens in the world: events, messages to everybody, and the switches of the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Events = require(script.Parent.Parent.Events)
local LiveState = require(script.Parent.Parent.Parent.Live)
local Panel = require(script.Parent.Parent.Panel)
local Show = require(script.Parent.Parent.Parent.Show)
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local BUSY = "Roblox did not answer. Try again"
local WHERE = { { false, "This server" }, { true, "All servers" } }
local EVENT_DELAYS = { { 0, "Now" }, { 300, "In 5 minutes" }, { 1800, "In 30 minutes" }, { 3600, "In 1 hour" }, { 86400, "Tomorrow at this time" } }
local LENGTHS = { { 300, "5 minutes" }, { 600, "10 minutes" }, { 1800, "30 minutes" }, { 3600, "1 hour" } }
local NEWS_DELAYS = { { 0, "Now" }, { 600, "In 10 minutes" }, { 3600, "In 1 hour" }, { 86400, "Tomorrow at this time" } }
local MESSAGES = Panel.config.messages or {
	"Welcome! Have fun and be kind.", "Please be nice to each other.", "An event starts soon. Stay here!", "The game will restart soon. Your things are saved.",
	"Never share your password, not even with the team.",
}

local LiveTab = {}

local function values(options: { { any } }): { any }
	local list = {}
	for i, option in options do
		list[i] = option[1]
	end
	return list
end

---------------------------------------------------------------- events

Panel.page("Events", { order = 5 }, function()
	local kinds = {}
	for name, kind in Events.kinds do
		table.insert(kinds, { name, kind.label })
	end
	table.sort(kinds, function(a: any, b: any)
		return a[2] < b[2]
	end)
	local items: { any } = {}
	if not LiveState.isOn("Events") then
		table.insert(items, { type = "text", text = "Events are closed now.", tone = "bad" })
	end
	table.insert(items, { type = "form", button = { text = "Start", act = "StartEvent", confirm = "Players see it right away, or a countdown when it starts later." }, fields = {
		{ name = "kind", label = "What?", kind = "choice", options = kinds },
		{ name = "everywhere", label = "Where?", kind = "choice", options = WHERE },
		{ name = "delay", label = "When?", kind = "choice", options = EVENT_DELAYS },
		{ name = "seconds", label = "How long?", kind = "choice", options = LENGTHS },
	} })
	table.insert(items, { type = "head", text = "On, or coming" })
	local list, now = Events.list(), os.time()
	for _, event in list do
		local kind = Events.kinds[event.kind]
		table.insert(items, {
			type = "row", text = if kind then kind.label else event.kind, tone = if event.startsAt <= now then "good" else nil,
			note = `{if event.startsAt <= now then Words.left(event.endsAt) else `Starts in {Words.span(event.startsAt - now)}`}, {if event.server then "this server" else "all servers"}, by {event.by}`,
			buttons = { { text = "Stop", kind = "danger", act = "StopEvent", args = { id = event.id }, confirm = "It ends for everybody." } },
		})
	end
	if #list == 0 then
		table.insert(items, { type = "text", text = "No events." })
	end
	return { title = "Events", items = items }
end)

Panel.action("StartEvent", {
	args = {
		kind = function(value)
			return type(value) == "string" and Events.kinds[value] ~= nil
		end,
		everywhere = Check.boolean, delay = Check.oneOf(values(EVENT_DELAYS)), seconds = Check.oneOf(values(LENGTHS)),
	},
	run = function(actor, args)
		if not LiveState.isOn("Events") then
			return false, "Events are closed now"
		elseif #Events.list() >= 10 then
			return false, "10 events at most. Stop one first"
		end
		local worked = Events.startAsync(args.kind, actor.name, args.everywhere, args.delay, args.seconds)
		local label = Events.kinds[args.kind].label
		return worked, if not worked then BUSY elseif args.delay == 0 then `{label} is on` else `{label} starts in {Words.span(args.delay)}`
	end,
})

Panel.action("StopEvent", {
	args = { id = Check.string(40) },
	run = function(_, args)
		local worked = Events.stopAsync(args.id)
		return worked, if worked then "The event is over" else BUSY
	end,
})

---------------------------------------------------------------- messages

local seen: { [string]: boolean } = {}
local since = os.time()

local function step()
	local now = os.time()
	for _, news in Store.state.news do
		if not seen[news.id] and news.at <= now then
			seen[news.id] = true
			if news.at >= since and now - news.at < 120 then
				Show.send(nil, "News", { text = news.text })
			end
		end
	end
end

local function send(id: string, text: string, by: string, everywhere: boolean, delay: number): (boolean, string)
	if not everywhere then
		Show.send(nil, "News", { text = text })
		return true, `Sent: {text}`
	end
	local worked = Store.changeStateAsync(function(state)
		for _, news in state.news do
			if news.id == id then
				return
			end
		end
		table.insert(state.news, { id = id, text = text, at = os.time() + delay, by = by })
	end)
	return worked, if not worked then BUSY elseif delay > 0 then `Goes out in {Words.span(delay)}: {text}` else `Sent: {text}`
end

Panel.page("Announce", { order = 7 }, function(actor)
	local items: { any } = {}
	if actor.role == "Owner" then
		table.insert(items, { type = "head", text = "In your own words" })
		table.insert(items, { type = "form", button = { text = "Preview", act = "PreviewNews" }, fields = {
			{ name = "text", label = "Message", kind = "text", max = 160, long = true, placeholder = "What should everybody know?" },
			{ name = "delay", label = "When?", kind = "choice", options = NEWS_DELAYS },
		} })
		for _, news in Store.state.news do
			if news.at > os.time() then
				table.insert(items, {
					type = "row", text = news.text, note = `Goes out in {Words.span(news.at - os.time())}`,
					buttons = { { text = "Do not send", kind = "danger", act = "StopNews", args = { id = news.id } } },
				})
			end
		end
	end
	table.insert(items, { type = "head", text = "Ready to send" })
	for i, text in MESSAGES do
		table.insert(items, { type = "row", text = text, buttons = {
			{ text = "This server", kind = "quiet", act = "Announce", args = { message = i, everywhere = false } },
			{ text = "All servers", act = "Announce", args = { message = i, everywhere = true }, confirm = `Everybody in the game sees: {text}` },
		} :: { any } })
	end
	return { title = "Announce", items = items }
end)

Panel.action("Announce", {
	args = { message = Check.integer(1, #MESSAGES), everywhere = Check.boolean },
	run = function(actor, args, once)
		return send(once, MESSAGES[args.message], actor.name, args.everywhere, 0)
	end,
})

local preview: { text: string, delay: number, id: string }? = nil -- only the owner writes, so there is one

Panel.action("PreviewNews", {
	light = true, args = { text = Check.string(160), delay = Check.oneOf(values(NEWS_DELAYS)) },
	run = function(actor, args)
		preview = nil
		if not string.match(args.text, "%S") then
			return false, "Write something first"
		end
		local worked, text = pcall(function()
			return TextService:FilterStringAsync(args.text, actor.id, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
		end)
		if not worked or type(text) ~= "string" or text == "" then
			return false, "The text filter of Roblox did not answer, so nothing can be sent. Try again" -- never without the filter
		end
		local id = Store.newId()
		preview = { text = text, delay = args.delay, id = id }
		local hidden = if string.find(text, "##", 1, true) then "\n\nRoblox hides a part of it. Maybe use other words." else ""
		return true, "", { confirm = { text = `Everybody sees:\n\n{text}{hidden}`, act = "SendNews", args = { id = id } } }
	end,
})

Panel.action("SendNews", {
	args = { id = Check.string(40) },
	run = function(actor, args)
		local mine = preview
		if not mine or mine.id ~= args.id then
			return false, "Look at the preview first"
		end
		return send(mine.id, mine.text, actor.name, true, mine.delay)
	end,
})

Panel.action("StopNews", {
	args = { id = Check.string(40) },
	run = function(_, args)
		local worked = Store.changeStateAsync(function(state)
			for i = #state.news, 1, -1 do
				if state.news[i].id == args.id then
					table.remove(state.news, i)
				end
			end
		end)
		return worked, if worked then "It will not be sent" else BUSY
	end,
})

---------------------------------------------------------------- switches

local SWITCHES: { { name: string, label: string } } = { { name = "Shop", label = "Shop" }, { name = "Gifts", label = "Gifts" }, { name = "Events", label = "Events" } }
for _, item in Panel.config.switches or {} do
	table.insert(SWITCHES, item)
end

Panel.page("Game", { order = 9 }, function()
	local items: { any } = {}
	if LiveState.isEmergency() then
		table.insert(items, { type = "text", text = "Emergency: the shop, gifts and events stay closed until you end it on the first page.", tone = "bad" })
	end
	for _, item in SWITCHES do
		local on = Store.state.off[item.name] ~= true
		table.insert(items, {
			type = "row", text = item.label, note = if on then "Open" else "Closed", tone = if on then "good" else "bad",
			buttons = { { text = if on then "Close" else "Open", kind = if on then "danger" else "success", act = "Switch", args = { name = item.name, on = not on }, confirm = `{item.label}: {if on then "closed" else "open"} in every server.` } },
		})
	end
	table.insert(items, { type = "head", text = "Versions that are running" })
	local versions: { [number]: { servers: number, players: number } } = {}
	for _, server in Store.serversAsync() do
		local entry = versions[server.version] or { servers = 0, players = 0 }
		versions[server.version] = entry
		entry.servers += 1
		entry.players += server.players
	end
	local newest = 0
	for version in versions do
		newest = math.max(newest, version)
	end
	for version, entry in versions do
		table.insert(items, {
			type = "row", text = `Version {version}{if version == game.PlaceVersion then " (this server)" else ""}`, tone = if version < newest then "bad" else nil,
			note = `{entry.servers} {if entry.servers == 1 then "server" else "servers"}, {entry.players} {if entry.players == 1 then "player" else "players"}`,
		})
	end
	table.insert(items, { type = "text", text = "Old versions end when their players leave, or with a restart in the Creator Hub. Prices and speeds are changed in Experience Configs, not here." })
	return { title = "Game", items = items }
end)

Panel.action("Switch", {
	args = { name = Check.string(30), on = Check.boolean },
	run = function(_, args)
		for _, item in SWITCHES do
			if item.name == args.name then
				local worked = Store.changeStateAsync(function(state)
					state.off[args.name] = if args.on then nil else true
				end)
				return worked, if worked then `{item.label}: {if args.on then "open" else "closed"}` else BUSY
			end
		end
		return false, "There is no such switch"
	end,
})

Panel.pins.Events = { text = "Events", open = "Events" }
Panel.pins.Announce = { text = "Announce", open = "Announce" }

function LiveTab.start()
	Store.changed:Connect(step)
	task.spawn(function()
		while true do
			task.wait(1)
			step()
		end
	end)
end

return LiveTab
