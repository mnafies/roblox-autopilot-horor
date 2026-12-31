--!strict
-- The joints of an R15 character, by the names in Shared/Kit/Poses. Both kinds of joint that Roblox uses have a Transform, and
-- only that is ever written: the attachments of an avatar are not ours to move.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Poses = require(ReplicatedStorage.Shared.Kit.Poses)

export type Joint = { motor: any, axes: CFrame, name: string, side: number }

local Joints = {}

function Joints.all(character: Model): { Joint }
	local names: { [string]: string } = {}
	for name, part in Poses.PARTS do
		names[part] = name
	end
	local list = {}
	for _, item in character:GetDescendants() do
		local part: Instance?, axes: CFrame? = nil, nil
		if item:IsA("AnimationConstraint") then
			local from, to = item.Attachment0, item.Attachment1
			if from and to then
				part, axes = to.Parent, from.CFrame.Rotation
			end
		elseif item:IsA("Motor6D") then
			part, axes = item.Part1, item.C0.Rotation
		end
		local name = part and part.Parent == character and names[part.Name]
		if name and axes then
			table.insert(list, { motor = item, axes = axes, name = name, side = if string.match(name, "^Left") then -1 else 1 })
		end
	end
	return list
end

-- The same numbers mean the same thing left and right: Z always goes away from the body.
function Joints.turn(joint: Joint, turn: Poses.Turn): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(turn[1]), math.rad(turn[2]) * joint.side, math.rad(turn[3]) * joint.side)
end

-- Turns are written for a body that looks along -Z. A joint can have its own axes, so they are carried over.
function Joints.carry(joint: Joint, turn: CFrame): CFrame
	return joint.axes:Inverse() * turn * joint.axes
end

return Joints
