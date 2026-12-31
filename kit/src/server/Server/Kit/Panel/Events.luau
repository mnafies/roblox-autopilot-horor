--!strict
-- Runs events: at once or later, in this server or in all of them. Which events are on follows from the clock and the stored
-- list, so a server that starts late, or missed a message, does the right thing by itself.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Economy = require(script.Parent.Parent.Economy)
local GiftBox = require(script.Parent.GiftBox)
local Live = require(script.Parent.Parent.Live)
local Panel = require(script.Parent.Panel)
local Show = require(script.Parent.Parent.Show)
local Store = require(script.Parent.Store)
local World = require(script.Parent.Parent.World)

local Events = {}

export type Kind = { label: string, start: ((event: Store.Event) -> ())?, stop: ((event: Store.Event) -> ())? }

local TOGETHER = Panel.config.together or { goal = 100, reward = 25 }
local SOON = 600 -- seconds before the start that players see it coming
local running: { [string]: Store.Event } = {}
local here: { Store.Event } = {} -- only for this server
local progress: { [string]: { count: number, helpers: { [Player]: boolean }, done: boolean } } = {}

local function byKind(kind: string): Store.Event?
	for _, event in running do
		if event.kind == kind then
			return event
		end
	end
	return nil
end

Events.kinds = {
	DoubleCoins = {
		label = "Double coins",
		start = function()
			Live.setCoinFactor(2)
		end,
		stop = function()
			Live.setCoinFactor(1)
		end,
	},
	Rain = { label = "Rain" },
	Snow = { label = "Snow" },
	Fireworks = { label = "Fireworks" }, -- the devices draw them while the event is on
	Together = {
		label = "Collect together",
		start = function(event)
			progress[event.id] = { count = 0, helpers = {}, done = false }
		end,
		stop = function(event)
			progress[event.id] = nil
		end,
	},
} :: { [string]: Kind }

-- An event that belongs to the game, like a boss. stop also runs when an emergency closes the events.
function Events.add(name: string, kind: Kind)
	assert(not Events.kinds[name], `The event {name} is there already`)
	Events.kinds[name] = kind
end

-- All events that are on or still to come, for this server.
function Events.list(): { Store.Event }
	local list: { Store.Event }, now = {}, os.time()
	for _, from in { Store.state.events, here } do
		for _, event in from do
			if event.endsAt > now then
				table.insert(list, event)
			end
		end
	end
	table.sort(list, function(a: Store.Event, b: Store.Event)
		return a.startsAt < b.startsAt
	end)
	return list
end

function Events.isRunning(kind: string): boolean
	return byKind(kind) ~= nil
end

local function publish()
	local shown = {}
	for _, event in Events.list() do
		local kind = Events.kinds[event.kind]
		if kind and Live.isOn("Events") and event.startsAt - os.time() < SOON and #shown < 3 then
			local mine = progress[event.id]
			table.insert(shown, {
				kind = event.kind, label = kind.label, startsAt = event.startsAt, endsAt = event.endsAt,
				count = if mine then math.min(mine.count, TOGETHER.goal) else nil, goal = if mine then TOGETHER.goal else nil,
			})
		end
	end
	Live.show("Events", if #shown > 0 then HttpService:JSONEncode(shown) else nil)
end

local function call(event: Store.Event, what: string)
	local kind = Events.kinds[event.kind] :: any
	if kind and kind[what] then
		local worked, problem = pcall(kind[what], event)
		if not worked then
			warn(`Event {event.kind}: {problem}`)
		end
	end
end

local function step()
	local now, wanted = os.time(), {}
	if Live.isOn("Events") then
		for _, event in Events.list() do
			-- Two of the same kind at once are one: double coins never become four times.
			if event.startsAt <= now and Events.kinds[event.kind] and not wanted[event.kind] then
				wanted[event.kind] = event
			end
		end
	end
	for id, event in running do
		if not wanted[event.kind] or wanted[event.kind].id ~= id then
			running[id] = nil
			call(event, "stop")
		end
	end
	for _, event in wanted do
		if not running[event.id] then
			running[event.id] = event
			call(event, "start")
			Show.say(nil, `{Events.kinds[event.kind].label} has started!`, "good")
		end
	end
	World.setWeather("Event", if wanted.Snow then "Snow" elseif wanted.Rain then "Rain" else "Clear")
	publish()
end

function Events.startAsync(kind: string, by: string, everywhere: boolean, delay: number, seconds: number): boolean
	local event: Store.Event = { id = Store.newId(), kind = kind, startsAt = os.time() + delay, endsAt = os.time() + delay + seconds, by = by, server = if everywhere then nil else game.JobId }
	if not everywhere then
		table.insert(here, event)
		step()
		return true
	end
	return Store.changeStateAsync(function(state)
		table.insert(state.events, event)
	end)
end

function Events.stopAsync(id: string): boolean
	for i, event in here do
		if event.id == id then
			table.remove(here, i)
			step()
			return true
		end
	end
	return Store.changeStateAsync(function(state)
		for i = #state.events, 1, -1 do
			if state.events[i].id == id then
				table.remove(state.events, i)
			end
		end
	end)
end

function Events.start()
	Economy.earned:Connect(function(player: Player, coins: number)
		local event = byKind("Together")
		local mine = event and progress[event.id]
		if not event or not mine or mine.done then
			return
		end
		mine.count += coins
		mine.helpers[player] = true
		if mine.count >= TOGETHER.goal then
			mine.done = true
			Show.say(nil, "You did it together!", "good")
			Show.send(nil, "Fireworks", {})
			for helper in mine.helpers do
				if helper.Parent == Players then
					task.spawn(GiftBox.giveAsync, helper.UserId, `together:{event.id}`, { coins = TOGETHER.reward }, "everyone")
				end
			end
		end
		publish()
	end)
	Store.changed:Connect(step)
	Live.changed:Connect(step)
	task.spawn(function()
		while true do
			task.wait(1)
			step()
		end
	end)
end

return Events
