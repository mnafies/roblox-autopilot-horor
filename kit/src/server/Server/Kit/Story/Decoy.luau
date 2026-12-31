--!strict
-- Something to throw. Where it lands, it is loud: the monster goes there. It costs one of a few, so it is a choice.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local MoveCheck = require(script.Parent.Parent.MoveCheck)
local Noise = require(script.Parent.Noise)
local Remotes = require(script.Parent.Parent.Remotes)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Supplies = require(script.Parent.Supplies)

local SPEED, LONGEST = 60, 4 -- studs per second; seconds in the air

local Decoy = {}
Decoy.landed = Signal.new() -- (at, player)
Decoy.model = nil :: BasePart? -- what the game wants it to look like

function Decoy.throw(player: Player, direction: Vector3): boolean
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not head or direction.Magnitude < 0.5 or player:GetAttribute("Life") == "Down" or player:GetAttribute("Life") == "Out" or player:GetAttribute("Hidden") then
		return false
	end
	if not MoveCheck.isTrusted(player) or not Supplies.use(player, "Decoy") then
		return false
	end
	local thing: BasePart
	if Decoy.model then
		thing = Decoy.model:Clone()
	else
		local plain = Instance.new("Part")
		plain.Shape, plain.Size, plain.Material = Enum.PartType.Cylinder, Vector3.new(1.1, 0.5, 0.5), Enum.Material.Glass
		thing = plain
	end
	thing.Name = "KitDecoy"
	thing.CFrame = CFrame.lookAlong(head.Position + direction.Unit * 2, direction)
	thing.CanCollide, thing.CanTouch = true, true
	thing.AssemblyLinearVelocity = direction.Unit * SPEED
	thing.Parent = workspace
	thing:SetNetworkOwner(nil)
	local done = false
	local function land()
		if done then
			return
		end
		done = true
		Noise.make(thing.Position, "Decoy", player)
		Decoy.landed:Fire(thing.Position, player)
		Debris:AddItem(thing, 6)
	end
	thing.Touched:Connect(function(other)
		if other.CanCollide and not other:IsDescendantOf(player.Character :: Model) then
			land()
		end
	end)
	task.delay(LONGEST, land)
	return true
end

function Decoy.start()
	Remotes.on("Decoy", { rate = 1, burst = 2, args = { Check.vector3(1.01) } }, function(player, direction)
		Decoy.throw(player, direction)
	end)
end

return Decoy
