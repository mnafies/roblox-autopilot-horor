--!strict
-- What all servers of the game share for the owner panel. The truth is in a data store. Messages between servers only say
-- "read it again", because Roblox does not promise that they arrive; every server also reads again by itself.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PanelRules = require(script.Parent.Parent.PanelRules)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Store = {}

local TOPIC = "KitPanel"
Store.REREAD = 45 -- seconds
local BEAT, GONE = 30, 100 -- seconds between two signs of life, and until a server counts as closed

export type Event = { id: string, kind: string, startsAt: number, endsAt: number, by: string, server: string? }
export type News = { id: string, text: string, at: number, by: string, server: string? }
export type State = {
	off: { [string]: boolean },
	emergency: boolean?,
	teamFrozen: boolean?,
	quiet: boolean?, -- no sign above the owner's head
	pins: { string },
	events: { Event },
	news: { News },
	gifts: { { id: string, coins: number?, item: string?, untilAt: number, by: string } }, -- for everyone who plays until then
}
export type Alert = { id: string, at: number, text: string, kind: string, who: number? }

Store.state = { off = {}, pins = {}, events = {}, news = {}, gifts = {} } :: State
Store.team = {} :: { [string]: any } -- [user id] = the short version of each member
Store.loaded = false
Store.changed = Signal.new() -- after the state or the team was read
Store.act = Signal.new() -- (message) from any server, also this one

local store: DataStore
local fresh = Instance.new("DataStoreGetOptions")
fresh.UseCache = false

---------------------------------------------------------------- reading and writing

-- Tries a few times. Answers whether it worked, and the result.
function Store.try(what: string, call: () -> any): (boolean, any)
	local problem
	for i = 1, 3 do
		local worked, result = pcall(call)
		if worked then
			return true, result
		end
		problem = result
		task.wait(i)
	end
	warn(`Owner panel, {what}: {problem}`)
	return false, nil
end

-- A place file that was never published has no data stores. In Studio this remembers until Play stops, so everything else runs.
local function forgetful(): DataStore
	local values: { [string]: any } = {}
	local stand = {}
	function stand.GetAsync(_: any, key: string): any
		return values[key]
	end
	function stand.UpdateAsync(_: any, key: string, change: (any) -> any): any
		local new = change(values[key])
		if new ~= nil then
			values[key] = new
		end
		return new
	end
	function stand.RemoveAsync(_: any, key: string)
		values[key] = nil
	end
	function stand.ListKeysAsync(_: any, prefix: string?): any
		local keys = {}
		for key in values do
			if string.sub(key, 1, #(prefix or "")) == (prefix or "") then
				table.insert(keys, { KeyName = key })
			end
		end
		return { IsFinished = true, GetCurrentPage = function() return keys end }
	end
	return stand :: any
end

function Store.open(name: string): DataStore
	if RunService:IsStudio() and game.GameId == 0 then
		return forgetful()
	end
	return DataStoreService:GetDataStore(name)
end

function Store.readAsync(from: DataStore, key: string): (boolean, any)
	return Store.try(`reading {key}`, function()
		return (from:GetAsync(key, fresh))
	end)
end

-- change gets the old value and answers the new one, or nil to leave it alone. It can run more than once, so it changes nothing
-- else. about: the player this is about, so Roblox can find it.
function Store.updateAsync(on: DataStore, key: string, change: (any) -> any, about: number?): (boolean, any)
	return Store.try(`writing {key}`, function()
		return (on:UpdateAsync(key, function(old)
			return change(old), if about and about > 0 then { about } else nil
		end))
	end)
end

local function fill(value: any): State
	local state = if type(value) == "table" then value else {}
	for _, name in { "off", "pins", "events", "news", "gifts" } do
		state[name] = state[name] or {}
	end
	return state
end

-- Fresh from the store. Without an answer the last known state counts.
function Store.stateAsync(): State
	local worked, value = Store.readAsync(store, "State")
	if worked then
		Store.state = fill(value)
	end
	return Store.state
end

function Store.changeStateAsync(change: (State) -> ()): boolean
	local worked, value = Store.updateAsync(store, "State", function(old)
		local state = fill(old)
		local now = os.time()
		for i = #state.events, 1, -1 do
			if state.events[i].endsAt < now then
				table.remove(state.events, i)
			end
		end
		for i = #state.news, 1, -1 do
			if state.news[i].at < now - 600 then
				table.remove(state.news, i)
			end
		end
		for i = #state.gifts, 1, -1 do
			if state.gifts[i].untilAt < now then
				table.remove(state.gifts, i)
			end
		end
		change(state)
		return state
	end)
	if worked then
		Store.state = fill(value)
		Store.changed:Fire()
		Store.tell({ kind = "Reread" })
	end
	return worked
end

---------------------------------------------------------------- the team

local function memberKey(userId: number): string
	return `Member_{userId}`
end

function Store.memberAsync(userId: number): any
	local _, value = Store.readAsync(store, memberKey(userId))
	return value
end

-- Changes one member, and the short list that every server keeps. change answers the member, or nil to leave it alone.
function Store.changeMemberAsync(userId: number, change: (any) -> any): (boolean, any)
	local worked, member = Store.updateAsync(store, memberKey(userId), change, userId)
	return worked, member
end

function Store.listMemberAsync(userId: number, member: any): boolean
	local worked, value = Store.updateAsync(store, "Team", function(old)
		local team = if type(old) == "table" then old else {}
		team[tostring(userId)] = if member and member.role then { role = member.role, name = member.name, since = member.since, ends = member.ends, frozen = member.frozen, trial = member.trial } else nil
		return team
	end)
	if worked then
		Store.team = value or {}
		Store.changed:Fire()
		Store.tell({ kind = "Reread" })
	end
	return worked
end

-- The role that this server knows of. Enough to show something, not to do something.
function Store.knownRole(userId: number): string?
	return PanelRules.roleOf(Store.team[tostring(userId)], os.time())
end

---------------------------------------------------------------- alerts for the owner

-- every: not again when there was one of this kind in the last so many seconds, from any server.
function Store.alert(kind: string, text: string, who: number?, every: number?)
	local id = HttpService:GenerateGUID(false)
	task.spawn(function()
		local new = true
		Store.updateAsync(store, "Alerts", function(old)
			local list = if type(old) == "table" then old else {}
			new = true
			for _, item in list do
				if every and item.kind == kind and os.time() - item.at < every then
					new = false
					return nil
				end
			end
			table.insert(list, { id = id, at = os.time(), text = text, kind = kind, who = who })
			while #list > 60 do
				table.remove(list, 1)
			end
			return list
		end)
		if new then
			Store.tell({ kind = "Alert", text = text })
		end
	end)
end

function Store.alertsAsync(): { Alert }
	local _, list = Store.readAsync(store, "Alerts")
	return list or {}
end

function Store.clearAlertAsync(id: string): boolean
	return (Store.updateAsync(store, "Alerts", function(old)
		local list = {}
		for _, item in old or {} do
			if item.id ~= id and id ~= "All" then
				table.insert(list, item)
			end
		end
		return list
	end))
end

---------------------------------------------------------------- other servers

-- Tells every server, this one first. The others may miss it.
function Store.tell(message: { [string]: any })
	message.from = game.JobId
	Store.act:Fire(message)
	task.spawn(function()
		pcall(function()
			MessagingService:PublishAsync(TOPIC, message)
		end)
	end)
end

local errors: { number } = {} -- when the last errors happened
local failed: { number } = {} -- and purchases that were not given

local function inLast(list: { number }, seconds: number): number
	local count, now = 0, os.time()
	for i = #list, 1, -1 do
		if now - list[i] > seconds then
			table.remove(list, i)
		else
			count += 1
		end
	end
	return count
end
Store.countError = function()
	if #errors < 500 then
		table.insert(errors, os.time())
	end
end
Store.countFailed = function()
	table.insert(failed, os.time())
end

-- Errors in the last ten minutes, and purchases that were not given in the last hour, in this server.
function Store.recent(): (number, number)
	return inLast(errors, 600), inLast(failed, 3600)
end

export type Server = { id: string, players: number, version: number, errors: number, failed: number, at: number }

local function myself(): Server
	return { id = game.JobId, players = #Players:GetPlayers(), version = game.PlaceVersion, errors = inLast(errors, 600), failed = inLast(failed, 3600), at = os.time() }
end

-- Every server that gave a sign of life. Without an answer from Roblox at least this one.
function Store.serversAsync(): { Server }
	local list: { Server } = { myself() }
	pcall(function()
		local map = MemoryStoreService:GetSortedMap("KitServers")
		for _, item in map:GetRangeAsync(Enum.SortDirection.Descending, 200) do
			if item.value.id ~= game.JobId and os.time() - item.value.at < GONE then
				table.insert(list, item.value)
			end
		end
	end)
	return list
end

function Store.newId(): string
	return HttpService:GenerateGUID(false)
end

function Store.rereadAsync()
	local worked, team = Store.readAsync(store, "Team")
	if worked then
		Store.team = team or {}
	end
	Store.stateAsync()
	Store.loaded = true
	Store.changed:Fire()
end

function Store.start()
	store = Store.open("Panel")
	task.spawn(function()
		while true do
			Store.rereadAsync()
			task.wait(Store.REREAD)
		end
	end)
	task.spawn(function()
		Store.try("listening to other servers", function()
			return MessagingService:SubscribeAsync(TOPIC, function(message)
				local data = message.Data
				if type(data) == "table" and data.from ~= game.JobId then
					if data.kind == "Reread" then
						Store.rereadAsync()
					else
						Store.act:Fire(data)
					end
				end
			end)
		end)
	end)
	task.spawn(function()
		while true do
			pcall(function()
				local me = myself()
				MemoryStoreService:GetSortedMap("KitServers"):SetAsync(if me.id == "" then "studio" else me.id, me, GONE, me.players)
			end)
			task.wait(BEAT)
		end
	end)
end

-- Takes one player out of everything in here, for a request that Roblox passes on.
function Store.eraseAsync(userId: number, names: { [string]: boolean }): boolean
	local gone = Store.try("deleting a member", function()
		store:RemoveAsync(memberKey(userId))
		return true
	end)
	local all = gone and Store.listMemberAsync(userId, nil)
	all = Store.try("cleaning the team", function()
		local pages = store:ListKeysAsync("Member_") -- also those who are not in the team any more
		while true do
			for _, item in pages:GetCurrentPage() do
				Store.updateAsync(store, item.KeyName, function(member)
					if not member then
						return nil
					end
					member.given[tostring(userId)] = nil
					for i = #member.done, 1, -1 do
						if member.done[i].target == userId then
							table.remove(member.done, i)
						end
					end
					return member
				end)
			end
			if pages.IsFinished then
				return true
			end
			pages:AdvanceToNextPageAsync()
		end
	end) and all
	return Store.updateAsync(store, "Alerts", function(old)
		local list = {}
		for _, item in old or {} do
			local about = item.who == userId
			for name in names do
				about = about or string.find(item.text, name, 1, true) ~= nil
			end
			if not about then
				table.insert(list, item)
			end
		end
		return list
	end) and all
end

return Store
