--!strict
-- What the servers of this game tell each other about groups: who comes to a story server, and where somebody plays now. All of
-- it goes away by itself a few minutes after it was last written, and nothing in it is trusted for progress or belongings: those
-- come from the save of each player. A place that was never published has no such memory, so there it stays in this server.

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GroupRules = require(ReplicatedStorage.Shared.Kit.GroupRules)

-- people: everybody who belongs to this story. here: how many of them play now.
export type Record = { people: { number }, kind: GroupRules.Kind, chapter: number?, gentle: boolean, here: number }
-- ends: for somebody who lost the connection, the time of os.time() until which the seat is kept.
export type Where = { kind: "Lobby" | "Story", server: string, name: string, ends: number? }

local TRIES = 3

local GroupStore = {}

local own: { [string]: { value: any, ends: number } } = {}
local isReal = game.GameId ~= 0

local function call(map: string, work: (MemoryStoreHashMap) -> any): (boolean, any)
	local worked, answer = false, nil
	for try = 1, TRIES do
		worked, answer = pcall(function()
			return work(MemoryStoreService:GetHashMap(map))
		end)
		if worked then
			return true, answer
		end
		task.wait(try * 0.5)
	end
	warn(`{map}: {answer}`)
	return false, nil
end

local function writeAsync(map: string, key: string, value: any, seconds: number): boolean
	if not isReal then
		own[map .. key] = { value = value, ends = os.clock() + seconds }
		return true
	end
	return (call(map, function(store)
		store:SetAsync(key, value, seconds)
		return true
	end))
end

local function readAsync(map: string, key: string): any
	if not isReal then
		local mine = own[map .. key]
		return if mine and mine.ends > os.clock() then mine.value else nil
	end
	local _, value = call(map, function(store)
		return store:GetAsync(key)
	end)
	return value
end

-- server: the id of a story server, the same one the group is sent to.
function GroupStore.setGroupAsync(server: string, record: Record): boolean
	return writeAsync("KitGroups", server, record, 300)
end

function GroupStore.groupAsync(server: string): Record?
	return readAsync("KitGroups", server)
end

function GroupStore.setWhereAsync(userId: number, where: Where?, seconds: number?)
	if where then
		writeAsync("KitWhere", tostring(userId), where, seconds or 240)
	elseif isReal then
		call("KitWhere", function(store)
			store:RemoveAsync(tostring(userId))
			return true
		end)
	else
		own["KitWhere" .. userId] = nil
	end
end

function GroupStore.whereAsync(userId: number): Where?
	return readAsync("KitWhere", tostring(userId))
end

return GroupStore
