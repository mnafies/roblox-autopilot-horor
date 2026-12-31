--!strict
-- "Look here": marks a place for the whole group, without chat or a microphone. Whoever is out can do it too, less often. It
-- marks a place and never a monster: it does not follow anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Interact = require(script.Parent.Parent.Interact)
local Remotes = require(script.Parent.Parent.Remotes)
local Show = require(script.Parent.Parent.Show)

local FAR = 80 -- studs
local WAIT, WAIT_OUT = 3, 8 -- seconds

local Ping = {}

function Ping.start()
	-- watched: whoever is out looks through the eyes of this friend.
	Remotes.on("Ping", { rate = 1, burst = 2, args = { Check.vector3(1.01), Check.optional(Check.number(-1e13, 1e13)) } }, function(player, direction, watched)
		local from = if watched and player:GetAttribute("Life") == "Out" then Players:GetPlayerByUserId(watched) else player
		local head = from and from.Character and from.Character:FindFirstChild("Head") :: BasePart?
		if not head or direction.Magnitude < 0.5 or not Interact.notTooSoon(player, "Ping", if player:GetAttribute("Life") == "Out" then WAIT_OUT else WAIT) then
			return
		end
		local params = RaycastParams.new()
		local bodies = {}
		for _, other in Players:GetPlayers() do
			table.insert(bodies, other.Character :: any)
		end
		params.FilterDescendantsInstances = bodies
		local hit = workspace:Raycast(head.Position, direction.Unit * FAR, params)
		if hit then
			Show.send(nil, "Ping", { at = hit.Position, name = player.DisplayName })
		end
	end)
end

return Ping
