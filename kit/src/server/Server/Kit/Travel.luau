--!strict
-- Moves a player to another map or area without showing a half-built world: their screen is covered, the place around the
-- goal is loaded, and only then the character moves. The device opens its screen again when it sees the goal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MoveCheck = require(script.Parent.MoveCheck)
local perPlayer = require(script.Parent.PerPlayer)

local COVER = 0.45 -- seconds the screen needs to close
local STREAM_LIMIT = 8

local Travel = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "KitTravel"
local busy: { [Player]: boolean } = perPlayer()

-- Waits until the player is there. False when they left, or were on their way already.
function Travel.goAsync(player: Player, target: CFrame): boolean
	if busy[player] or not player.Character then
		return false
	end
	busy[player] = true
	remote:FireClient(player, target.Position, target.LookVector)
	task.wait(COVER)
	pcall(player.RequestStreamAroundAsync, player, target.Position, STREAM_LIMIT)
	busy[player] = nil
	if player.Parent ~= Players or not player.Character then
		return false
	end
	MoveCheck.teleport(player, target)
	return true
end

function Travel.start()
	remote.Parent = ReplicatedStorage
end

return Travel
