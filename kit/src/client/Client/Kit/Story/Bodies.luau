--!strict
-- What the movement animations do not know about: staying low, crawling, lying still, and holding a lamp where you look. Laid
-- over the normal animations on every device, for everybody. Also the light of each lamp.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Graphics = require("../Graphics")
local Joints = require("../Joints")
local Poses = require(ReplicatedStorage.Shared.Kit.Poses)
local Ui = require("../Ui")

local FAR = 90 -- studs; nobody sees the difference beyond that
local LIGHT = { range = 46, angle = 62, brightness = 2.4 }
local GLOW = { range = 15, angle = 80, brightness = 0.5 } -- an empty lamp: enough to go on

type Layer = { [string]: Poses.Turn }
-- over: on top of the walking legs. Otherwise the joint does only this.
local LOW: Layer = { Body = { -16, 0, 0 }, Chest = { -16, 0, 0 }, Head = { 26, 0, 0 }, RightLeg = { 84, 0, 4 }, RightKnee = { -98, 0, 0 }, LeftLeg = { 46, 0, 4 }, LeftKnee = { -96, 0, 0 } }
local DOWN: Layer = { Body = { -84, 0, 0 }, Chest = { 12, 0, 0 }, Head = { 48, 0, 0 }, RightArm = { 118, 0, 14 }, RightElbow = { 62, 0, 0 }, LeftArm = { 150, 0, 14 }, LeftElbow = { 40, 0, 0 }, RightKnee = { -18, 0, 0 } }
local OUT: Layer = { Body = { -88, 0, 4 }, Head = { 6, 34, 0 }, RightArm = { 128, 0, 34 }, RightElbow = { 30, 0, 0 }, LeftArm = { 24, 0, 26 }, LeftElbow = { 18, 0, 0 }, RightLeg = { 0, 0, 12 }, LeftKnee = { -22, 0, 0 } }

type Body = { character: Model, joints: { Joints.Joint }, low: number, down: number, out: number, lamp: number, light: SpotLight?, holder: Part?, torch: BasePart?, player: Player }
local bodies: { [Model]: Body } = {}

local Bodies = {}
Bodies.lampModel = nil :: (() -> BasePart)? -- what a lamp of this game looks like: a part that is held along its -Z

local function toward(now: number, on: boolean, dt: number, speed: number): number
	return math.clamp(now + (if on then dt else -dt) * speed, 0, 1)
end

local function layer(joint: Joints.Joint, turns: Layer, weight: number, lift: number, alone: boolean)
	local turn = turns[joint.name]
	if weight <= 0 or (not turn and not (joint.name == "Body" and lift ~= 0)) then
		return
	end
	local goal = Joints.turn(joint, turn or { 0, 0, 0 })
	if joint.name == "Body" then
		goal = CFrame.new(0, lift, 0) * goal
	end
	goal = Joints.carry(joint, goal)
	if alone then
		joint.motor.Transform = joint.motor.Transform:Lerp(goal, weight)
	else
		joint.motor.Transform = CFrame.identity:Lerp(goal, weight) * joint.motor.Transform
	end
end

local function pose(dt: number)
	local camera = workspace.CurrentCamera
	for character, body in bodies do
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character.Parent or not root then
			bodies[character] = nil
			if body.holder then
				body.holder:Destroy()
			end
			continue
		end
		local life = character:GetAttribute("Life")
		body.low = toward(body.low, character:GetAttribute("Stance") == "Low" and life ~= "Down" and life ~= "Out", dt, 5)
		body.down = toward(body.down, life == "Down", dt, 3)
		body.out = toward(body.out, life == "Out", dt, 2)
		body.lamp = toward(body.lamp, character:GetAttribute("LampOn") == true and life ~= "Out", dt, 6)
		if camera and (camera.CFrame.Position - root.Position).Magnitude > FAR then
			continue
		end
		local pitch = if body.player == Players.LocalPlayer and camera and camera.CameraType == Enum.CameraType.Custom
			then math.deg(math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))) else (character:GetAttribute("LookPitch") :: number?) or 0
		local arm: Layer = { RightArm = { 38 + pitch * 0.9, 0, -8 }, RightElbow = { 48, 0, 0 }, RightHand = { 0, 0, 0 } }
		for _, joint in body.joints do
			layer(joint, LOW, body.low, 0, false)
			layer(joint, DOWN, body.down, -0.7, true)
			layer(joint, OUT, body.out, -0.9, true)
			if body.down < 0.5 then
				layer(joint, arm, body.lamp, 0, true)
			end
		end
	end
end

-- The light starts at the hand and goes where the player looks. For yourself it follows the camera, a little late: that is what
-- makes it feel like something you hold.
local function lights(dt: number)
	local camera = workspace.CurrentCamera
	local shadows = Graphics.level() > 1
	for character, body in bodies do
		local head = character:FindFirstChild("Head") :: BasePart?
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local on = body.lamp > 0.4 and head ~= nil and root ~= nil and not body.player:GetAttribute("Hidden")
		if body.light then
			body.light.Enabled = on
		end
		if body.torch then
			body.torch.LocalTransparencyModifier = if body.lamp > 0.1 then 0 else 1
		end
		if not on or not head or not root or not camera then
			continue
		end
		local holder = body.holder
		if not holder then
			holder = Ui.new("Part", { Name = "KitLight", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }, workspace)
			body.holder = holder
			body.light = Ui.new("SpotLight", { Face = Enum.NormalId.Front, Color = Color3.fromRGB(255, 244, 222) }, holder)
			local hand = character:FindFirstChild("RightHand") :: BasePart?
			if hand then
				local make = Bodies.lampModel
				local torch: BasePart = if make then make() else Ui.new("Part", { Shape = Enum.PartType.Block, Size = Vector3.new(0.26, 0.26, 0.95), Color = Color3.fromRGB(46, 48, 52), Material = Enum.Material.Metal })
				torch.Name, torch.CanCollide, torch.CanQuery, torch.CanTouch, torch.Massless, torch.Anchored = "KitLamp", false, false, false, true, false
				torch.CFrame = hand.CFrame * CFrame.new(0, -0.2, -0.3) * CFrame.Angles(math.rad(-90), 0, 0)
				Ui.new("WeldConstraint", { Part0 = hand, Part1 = torch }, torch)
				torch.Parent = character
				body.torch = torch
			end
		end
		local mine = body.player == Players.LocalPlayer and camera.CameraType == Enum.CameraType.Custom
		local goal = if mine then camera.CFrame * CFrame.new(0.5, -0.5, -0.4)
			else CFrame.new(head.Position) * root.CFrame.Rotation * CFrame.Angles(math.rad((character:GetAttribute("LookPitch") :: number?) or 0), 0, 0) * CFrame.new(0.6, -0.5, -0.8);
		(holder :: Part).CFrame = CFrame.new(goal.Position) * (holder :: Part).CFrame.Rotation:Lerp(goal.Rotation, math.min(1, dt * (if mine then 16 else 8)))
		local charge = (character:GetAttribute("LampCharge") :: number?) or 1
		local kind = if charge > 0 then LIGHT else GLOW
		local light = body.light :: SpotLight
		light.Range, light.Angle = kind.range, kind.angle
		light.Brightness = kind.brightness * (if charge > 0 and charge < 0.15 then 0.55 + charge * 3 else 1) * body.lamp -- it fades. It never flickers.
		light.Shadows = shadows and (mine or Graphics.level() == 3)
	end
end

-- For tests: how the body of this player is posed now.
function Bodies.state(character: Model): { low: number, down: number, out: number, lamp: number, light: boolean }?
	local body = bodies[character]
	return body and { low = body.low, down = body.down, out = body.out, lamp = body.lamp, light = body.light ~= nil and body.light.Enabled }
end

function Bodies.start()
	local function follow(player: Player, character: Model)
		character:WaitForChild("LowerTorso", 10)
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait() -- the joints are made anew with the body
		end
		if character.Parent then
			bodies[character] = { character = character, joints = Joints.all(character), low = 0, down = 0, out = 0, lamp = 0, light = nil, holder = nil, torch = nil, player = player }
		end
	end
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			follow(player, character)
		end)
		if player.Character then
			task.spawn(follow, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	RunService.PreSimulation:Connect(pose)
	RunService:BindToRenderStep("KitLamps", Enum.RenderPriority.Camera.Value + 8, lights)
end

return Bodies
