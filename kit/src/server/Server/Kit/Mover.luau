--!strict
-- Sends players to another server of this game, together, and keeps trying for a limited time. A move can still fail after
-- Roblox accepted it, so the only proof that somebody went is that they are no longer here.

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local PlayerData = require(script.Parent.PlayerData)

-- group: a story server of their own, made by the first who arrives. server: one that is there already. Never both.
export type Target = { place: number, group: string?, server: string? }

local HOPELESS = { [Enum.TeleportResult.GameNotFound] = true, [Enum.TeleportResult.GameEnded] = true, [Enum.TeleportResult.GameFull] = true, [Enum.TeleportResult.Unauthorized] = true }
local AGAIN, FLOODED = 2, 8 -- seconds before the next try

local Mover = {}
Mover.log = {} :: { string } -- for tests

-- The move itself. Tests in a place without other places put their own here.
Mover.go = function(target: Target, players: { Player })
	assert(target.place ~= 0, "Ids.places is not filled in")
	local options = Instance.new("TeleportOptions")
	if target.group then
		options.ReservedServerId = target.group
	elseif target.server then
		options.ServerInstanceId = target.server
	end
	TeleportService:TeleportAsync(target.place, players, options)
end

local states: { [Player]: { again: number?, hopeless: boolean } } = {}

-- Called by the event below, and by tests.
function Mover.failed(player: Player, result: Enum.TeleportResult, problem: string)
	local state = states[player]
	if state then
		table.insert(Mover.log, `{player.Name}: {result.Name}`)
		state.hopeless = HOPELESS[result] == true
		state.again = os.clock() + (if result == Enum.TeleportResult.Flooded then FLOODED else AGAIN)
		if state.hopeless then
			warn(`Move of a player: {result.Name}, {problem}`)
		end
	end
end
TeleportService.TeleportInitFailed:Connect(function(player, result, problem)
	Mover.failed(player :: Player, result, problem)
end)

function Mover.isMoving(player: Player): boolean
	return states[player] ~= nil
end

-- Answers who is still here when everybody else is gone, when the time is over, or when there is no hope. stays: whether
-- somebody changed their mind.
function Mover.sendAsync(players: { Player }, target: Target, seconds: number, stays: ((Player) -> boolean)?): { Player }
	local ends = os.clock() + seconds
	local mine: { Player } = {}
	for _, player in players do
		if player.Parent == Players and not states[player] then
			states[player] = { hopeless = false }
			table.insert(mine, player)
			PlayerData.save(player) -- the other server opens the save as soon as this one lets go of it
		end
	end
	local function try(list: { Player })
		local worked, problem = pcall(Mover.go, target, list)
		if not worked then
			table.insert(Mover.log, tostring(problem))
			warn(`Move to another server: {problem}`)
			for _, player in list do
				if states[player] then
					states[player].again = os.clock() + AGAIN
					states[player].hopeless = target.place == 0
				end
			end
		end
	end
	local function here(): { Player }
		local list = {}
		for _, player in mine do
			if player.Parent == Players then
				table.insert(list, player)
			end
		end
		return list
	end
	if #mine > 0 then
		try(mine)
	end
	local left = here()
	while #left > 0 and os.clock() < ends do
		task.wait(0.25)
		left = here()
		local hope, again = false, {}
		for _, player in left do
			local state = states[player]
			if stays and stays(player) then
				state.hopeless = true
			elseif not state.hopeless and state.again and os.clock() >= state.again then
				state.again = nil
				table.insert(again, player)
			end
			hope = hope or not state.hopeless
		end
		if #again > 0 then
			try(again)
		elseif not hope then
			break
		end
	end
	for _, player in mine do
		states[player] = nil
	end
	return left
end

return Mover
