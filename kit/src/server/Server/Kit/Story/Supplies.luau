--!strict
-- The few things that run out: batteries, bottles to throw. Each has a least number that everybody gets back at a point in the
-- story, so nobody is ever stuck without them. Also the things the story needs, which can never leave the world.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Interact = require(script.Parent.Parent.Interact)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Supplies = {}
Supplies.returned = Signal.new() -- (key) a thing of the story is back in the world
Supplies.taken = Signal.new() -- (player, key)

local kept: { [number]: { [string]: number } } = {} -- [user id] what they had at the last point, also for whoever comes back
local keys: { [string]: { player: Player?, thing: Instance, home: Instance? } } = {}

local function set(player: Player, name: string, count: number)
	player:SetAttribute(`Has{name}`, count)
end

function Supplies.count(player: Player, name: string): number
	return (player:GetAttribute(`Has{name}`) :: number?) or 0
end

-- Answers whether there was room for it.
function Supplies.give(player: Player, name: string, count: number?): boolean
	local def, now = Config.supplies[name], Supplies.count(player, name)
	assert(def, `GameConfig.supplies has no {name}`)
	if now >= def.most then
		return false
	end
	set(player, name, math.min(def.most, now + (count or 1)))
	return true
end

function Supplies.use(player: Player, name: string): boolean
	local now = Supplies.count(player, name)
	if now < 1 then
		return false
	end
	set(player, name, now - 1)
	return true
end

-- At a point of the story: nobody goes on with less than the least.
function Supplies.keep()
	for _, player in Players:GetPlayers() do
		local mine = {}
		for name, def in Config.supplies do
			set(player, name, math.max(def.least, Supplies.count(player, name)))
			mine[name] = Supplies.count(player, name)
		end
		kept[player.UserId] = mine
	end
end

-- Back at a point: what they had there.
function Supplies.restore(player: Player)
	for name, def in Config.supplies do
		set(player, name, math.max(def.least, (kept[player.UserId] and kept[player.UserId][name]) or 0))
	end
end

---------------------------------------------------------------- things the story needs

function Supplies.whoHas(key: string): Player?
	return keys[key] and keys[key].player
end

function Supplies.has(player: Player, key: string): boolean
	return keys[key] ~= nil and keys[key].player == player
end

-- Whether anybody of the group carries it: a door asks this, so it does not matter who found the key.
function Supplies.groupHas(key: string): boolean
	return Supplies.whoHas(key) ~= nil
end

function Supplies.putBack(key: string)
	local item = keys[key]
	if item and item.player then
		item.player = nil
		item.thing.Parent = item.home
		Supplies.returned:Fire(key)
	end
end

-- Used up for good: the door is open now.
function Supplies.spend(key: string)
	keys[key] = nil
end

function Supplies.start()
	-- A thing of the story: tag KitKey, attribute Key, on a part or model with a ProximityPrompt inside.
	local function follow(thing: Instance)
		local key, prompt = thing:GetAttribute("Key") :: string?, thing:FindFirstChildWhichIsA("ProximityPrompt", true)
		if not key or not prompt or keys[key] then
			return
		end
		keys[key] = { player = nil, thing = thing, home = thing.Parent }
		Interact.prompt(prompt, {}, function(player)
			local item = keys[key]
			if item and not item.player and player:GetAttribute("Life") ~= "Down" then
				item.player, item.home = player, thing.Parent
				thing.Parent = nil
				Supplies.taken:Fire(player, key)
			end
		end)
	end
	CollectionService:GetInstanceAddedSignal("KitKey"):Connect(follow)
	for _, thing in CollectionService:GetTagged("KitKey") do
		follow(thing)
	end
	Players.PlayerRemoving:Connect(function(player)
		for key, item in keys do
			if item.player == player then
				Supplies.putBack(key)
			end
		end
	end)
	Players.PlayerAdded:Connect(Supplies.restore)
	for _, player in Players:GetPlayers() do
		Supplies.restore(player)
	end
end

return Supplies
