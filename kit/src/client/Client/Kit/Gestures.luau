--!strict
-- Shows the gestures of all R6 characters, from the poses in Shared/Kit/Poses. The server only says who does what.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require("./Net")
local Poses = require(ReplicatedStorage.Shared.Kit.Poses)

local FADE = 0.15 -- seconds back into the normal movement

type Joint = { motor: any, turn: CFrame, back: CFrame, name: string }
type Show = { pose: Poses.Pose, since: number, joints: { Joint }, body: Joint?, humanoid: Humanoid, ending: number? }
local shows: { [Model]: Show } = {}

local Gestures = {}

-- The joints of an R6 body, by the part they move. Both kinds of joint that Roblox uses have a Transform.
local PARTS = { RightArm = "Right Arm", LeftArm = "Left Arm", RightLeg = "Right Leg", LeftLeg = "Left Leg", Head = "Head", Body = "Torso" }

-- Turns are written for a body that looks along -Z. A joint has its own axes, so they are carried over.
local function jointFor(character: Model, name: string): Joint?
	local part = character:FindFirstChild(PARTS[name])
	if not part then
		return nil
	end
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") and item.Part1 == part then
			local axes = item.C0.Rotation
			return { motor = item, turn = axes:Inverse(), back = axes, name = name }
		elseif item:IsA("AnimationConstraint") and item.Attachment1 and item.Attachment1.Parent == part and item.Attachment0 then
			local axes = item.Attachment0.CFrame.Rotation
			return { motor = item, turn = axes:Inverse(), back = axes, name = name }
		end
	end
	return nil
end

local function turnOf(name: string, turn: Poses.Turn): CFrame
	-- The same numbers mean the same thing left and right: Z always goes away from the body.
	local side = if name == "LeftArm" or name == "LeftLeg" then -1 else 1
	return CFrame.fromEulerAnglesYXZ(math.rad(turn[1]), math.rad(turn[2]) * side, math.rad(turn[3]) * side)
end

local function begin(character: Model)
	local words = character:GetAttribute("Gesture") :: string?
	local name = words and string.match(words, "^(%w+)")
	local pose = name and Poses.list[name]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not pose or not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return
	end
	local joints = {}
	for _, joint in Poses.JOINTS do
		local found = jointFor(character, joint)
		if found then
			table.insert(joints, found)
		end
	end
	shows[character] = { pose = pose, since = os.clock(), joints = joints, humanoid = humanoid }
end

-- After the normal animations of this frame and before anything is drawn.
local function step()
	local now = os.clock()
	for character, show in shows do
		local time = now - show.since
		local moving = show.humanoid.MoveDirection.Magnitude > 0.1 or show.humanoid.Jump
		local over = not show.pose.loop and not show.pose.hold and time > Poses.length(show.pose)
		if not show.ending and time > 0.2 and (moving or over) then
			show.ending = now
		end
		local part = if show.ending then 1 - (now - show.ending) / FADE else math.min(1, time / FADE)
		if part <= 0 or character.Parent == nil then
			shows[character] = nil
			continue
		end
		for _, joint in show.joints do
			local turn = turnOf(joint.name, Poses.at(show.pose, joint.name, time))
			if joint.name == "Body" then
				turn = CFrame.new(0, Poses.lift(show.pose, time), 0) * turn
			end
			local goal = joint.turn * turn * joint.back
			joint.motor.Transform = joint.motor.Transform:Lerp(goal, part)
		end
	end
end

function Gestures.isPlaying(character: Model): boolean
	return shows[character] ~= nil
end

function Gestures.play(name: string)
	Net.send("Gesture", name)
end

function Gestures.start()
	local function watch(player: Player)
		local function follow(character: Model)
			character:GetAttributeChangedSignal("Gesture"):Connect(function()
				begin(character)
			end)
		end
		player.CharacterAdded:Connect(follow)
		if player.Character then
			follow(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	RunService.PreSimulation:Connect(step)
end

return Gestures
