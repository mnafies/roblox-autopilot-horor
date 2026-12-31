--!strict
-- Everything in the game that a monster can hear: steps, doors, things that fall. Never a microphone.

local Players = game:GetService("Players")

local SenseRules = require(script.Parent.SenseRules)
local Stance = require(script.Parent.Stance)

local EVERY = 0.35 -- seconds between two steps

export type Sound = { at: Vector3, range: number, kind: string, who: Player? }

local Noise = {}
Noise.last = nil :: Sound? -- for tests

local ears: { (Sound) -> () } = {}

function Noise.listen(ear: (Sound) -> ())
	table.insert(ears, ear)
end

-- kind: a name in SenseRules.LOUD, or any name with a range of its own in studs.
function Noise.make(at: Vector3, kind: string, who: Player?, range: number?)
	local sound: Sound = { at = at, range = range or SenseRules.LOUD[kind] or 20, kind = kind, who = who }
	Noise.last = sound
	for _, ear in ears do
		ear(sound)
	end
end

function Noise.start()
	task.spawn(function()
		while true do
			task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and not root.Anchored then
					local v = root.AssemblyLinearVelocity
					local speed = Vector3.new(v.X, 0, v.Z).Magnitude
					if speed > 1.5 then
						Noise.make(root.Position, if speed <= Stance.SPEED.Low * 1.3 then "Crouch" elseif speed > Stance.SPEED.Walk * 1.2 then "Run" else "Walk", player)
					end
				end
			end
		end
	end)
end

return Noise
