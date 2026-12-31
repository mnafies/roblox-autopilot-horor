--!strict
-- Shows the gestures of all characters, from the poses in Shared/Kit/Poses. The server only says who does what.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Joints = require("./Joints")
local Net = require("./Net")
local Poses = require(ReplicatedStorage.Shared.Kit.Poses)

local FADE = 0.15 -- seconds back into the normal movement

type Show = { pose: Poses.Pose, since: number, joints: { Joints.Joint }, humanoid: Humanoid, ending: number? }
local shows: { [Model]: Show } = {}

local Gestures = {}

local function begin(character: Model)
	local words = character:GetAttribute("Gesture") :: string?
	local name = words and string.match(words, "^(%w+)")
	local pose = name and Poses.list[name]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not pose or not humanoid then
		return
	end
	-- Only the joints this gesture uses, so the legs go on walking under a wave.
	local joints = {}
	for _, joint in Joints.all(character) do
		for _, step in pose.steps do
			if (step :: any)[joint.name] then
				table.insert(joints, joint)
				break
			end
		end
	end
	shows[character] = { pose = pose, since = os.clock(), joints = joints, humanoid = humanoid }
end

-- After the normal animations of this frame and before anything is drawn.
local function step()
	local now = os.clock()
	for character, show in shows do
		local time = now - show.since
		local stays = show.pose.loop or show.pose.hold
		local moving = stays and (show.humanoid.MoveDirection.Magnitude > 0.1 or show.humanoid.Jump)
		local over = not stays and time > Poses.length(show.pose)
		if not show.ending and time > 0.2 and (moving or over) then
			show.ending = now
		end
		local part = if show.ending then 1 - (now - show.ending) / FADE else math.min(1, time / FADE)
		if part <= 0 or character.Parent == nil then
			shows[character] = nil
			continue
		end
		for _, joint in show.joints do
			local turn = Joints.turn(joint, Poses.at(show.pose, joint.name, time))
			if joint.name == "Body" then
				turn = CFrame.new(0, Poses.lift(show.pose, time), 0) * turn
			end
			joint.motor.Transform = joint.motor.Transform:Lerp(Joints.carry(joint, turn), part)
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
