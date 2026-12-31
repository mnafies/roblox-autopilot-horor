--!strict
-- Remembers what looked like cheating. One sign proves nothing: a bad connection can look the same. So signs add up, fade
-- away again, and only a lot of them in a short time have a result: first rewards and records wait, then the player is
-- removed, and that last step is off until the owner turns it on. Nobody is ever banned from here.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Suspicion = {}
Suspicion.held = Signal.new() -- (player), when somebody has just collected too many signs

export type Sign = { at: number, kind: string, detail: string, score: number }
type Record = { score: number, at: number, signs: { Sign }, unsaved: number, warned: { [string]: number } }

local FADE = 1 / 30 -- points per second: a point is gone after half a minute
local HOLD, KICK = 8, 25 -- points
local KEPT = 50 -- signs per player
local STORE = "Suspicion"

local records: { [Player]: Record } = {}
local mayKick = false
local store: DataStore? = nil

local function record(player: Player): Record
	local mine = records[player]
	if not mine then
		mine = { score = 0, at = os.clock(), signs = {}, unsaved = 0, warned = {} }
		records[player] = mine
	end
	return mine
end

function Suspicion.score(player: Player): number
	local mine = records[player]
	return if mine then math.max(0, mine.score - (os.clock() - mine.at) * FADE) else 0
end

-- While true: give no rewards and accept no records from this player. It ends by itself.
function Suspicion.isHeld(player: Player): boolean
	return Suspicion.score(player) >= HOLD
end

function Suspicion.signs(player: Player): { Sign }
	local mine = records[player]
	return if mine then table.clone(mine.signs) else {}
end

-- points: 1 for what an unlucky player can also cause, 3 for what this game's own scripts never send.
function Suspicion.add(player: Player, kind: string, points: number, detail: string?)
	if player.Parent ~= Players then
		return
	end
	local mine = record(player)
	local now = os.clock()
	local before = Suspicion.score(player)
	mine.score, mine.at = before + points, now
	if before < HOLD and mine.score >= HOLD then
		Suspicion.held:Fire(player)
	end
	-- A flood of the same sign is one line in the log.
	if now - (mine.warned[kind] or -10) >= 1 then
		mine.warned[kind] = now
		table.insert(mine.signs, { at = os.time(), kind = kind, detail = string.sub(detail or "", 1, 120), score = math.floor(mine.score * 10) / 10 })
		mine.unsaved += 1
		if #mine.signs > KEPT then
			table.remove(mine.signs, 1)
		end
	end
	if mayKick and mine.score >= KICK then
		player:Kick("Something went wrong with your connection. Please join again!")
	end
end

-- The log of a player, also when they are not here. For the owner.
function Suspicion.readAsync(userId: number): { Sign }
	local worked, signs = pcall(function()
		return (store :: DataStore):GetAsync(`User_{userId}`)
	end)
	return if worked and type(signs) == "table" then signs else {}
end

function Suspicion.eraseAsync(userId: number): boolean
	return (pcall(function()
		(store :: DataStore):RemoveAsync(`User_{userId}`)
	end))
end

local function save(player: Player)
	local mine = records[player]
	records[player] = nil
	if not mine or mine.unsaved == 0 or not store or player.UserId <= 0 then
		return
	end
	local new = {}
	for i = math.max(1, #mine.signs - mine.unsaved + 1), #mine.signs do
		table.insert(new, mine.signs[i])
	end
	local worked, problem = pcall(function()
		(store :: DataStore):UpdateAsync(`User_{player.UserId}`, function(old: any)
			local all = if type(old) == "table" then old else {}
			for _, sign in new do
				table.insert(all, sign)
			end
			while #all > KEPT do
				table.remove(all, 1)
			end
			return all, { player.UserId } -- the user id lets Roblox erase it on request
		end)
	end)
	if not worked then
		warn(`Suspicion log of {player.UserId} was not saved: {problem}`)
	end
end

function Suspicion.start(kick: boolean?)
	mayKick = kick == true
	local worked, found = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	store = if worked then found else nil
	Players.PlayerRemoving:Connect(save)
	game:BindToClose(function()
		for player in table.clone(records) do
			task.spawn(save, player)
		end
		task.wait(2)
	end)
end

return Suspicion
