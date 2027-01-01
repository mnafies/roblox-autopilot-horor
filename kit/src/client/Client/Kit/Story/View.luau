--!strict
-- Seeing with the eyes of the character: locked to first person, with your own arms, a small bob, and a lower eye when you
-- crouch or crawl. It never takes the view away while somebody could still run. Whoever is out watches a friend.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Net = require("../Net")
local Settings = require("../Settings")

local BOB = Vector2.new(0.06, 0.1) -- studs, sideways and up. Bigger ones make people sick.
local LOWER = { Down = -1.3, Out = -2 } -- studs the eye sinks, on top of what the body does
local ARMS = { "RightLowerArm", "RightHand", "LeftLowerArm", "LeftHand" }
local UPPER = { "RightUpperArm", "LeftUpperArm" } -- only while the arm is raised: a hanging one is a block next to your eyes
local TELL = 0.2 -- seconds between two messages about where this player looks

local player = Players.LocalPlayer
local View = {}
View.watching = nil :: Player? -- the friend whose eyes are borrowed
View.held = false -- a scene of the game moves the camera now

local bob, sink = 0, 0
local lastPitch, lastTold = 0, 0
local wider = 0

local function lifeOf(who: Player): string
	return (who:GetAttribute("Life") :: string?) or "Up"
end

-- The next friend who can still walk.
function View.next()
	local friends: { Player } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and lifeOf(other) ~= "Out" and other.Character then
			table.insert(friends, other)
		end
	end
	local index = if View.watching then table.find(friends, View.watching) or 0 else 0
	View.watching = friends[index % math.max(1, #friends) + 1]
end

local function watch(camera: Camera): boolean
	if lifeOf(player) ~= "Out" then
		if View.watching then
			View.watching = nil
			camera.CameraType = Enum.CameraType.Custom
		end
		return false
	end
	local friend = View.watching
	if not friend or friend.Parent ~= Players or lifeOf(friend) == "Out" then
		View.next()
		friend = View.watching
	end
	local head = friend and friend.Character and friend.Character:FindFirstChild("Head") :: BasePart?
	local root = friend and friend.Character and friend.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not head or not root then
		return false
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local pitch = math.rad(((friend :: Player).Character :: Model):GetAttribute("LookPitch") :: number? or 0)
	local goal = CFrame.new(head.Position) * root.CFrame.Rotation * CFrame.Angles(pitch, 0, 0) * CFrame.new(0.9, 0.4, 3.4)
	camera.CFrame = camera.CFrame:Lerp(goal, 0.2)
	return true
end

local function step(dt: number)
	local camera, character = workspace.CurrentCamera, player.Character
	if not camera or not character or View.held then
		return
	end
	local humanoid, root = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return
	end
	if watch(camera) then
		return
	end
	local life = lifeOf(player)
	local goal = (LOWER :: any)[life] or 0
	sink += (goal - sink) * math.min(1, dt * 7)

	-- The camera scripts hide the whole body. Your own arms stay, because they hold the lamp and give the signs.
	if camera.CameraType == Enum.CameraType.Custom and life ~= "Out" and not player:GetAttribute("Hidden") then
		for _, name in ARMS do
			local arm = character:FindFirstChild(name)
			if arm and arm:IsA("BasePart") then
				arm.LocalTransparencyModifier = 0
			end
		end
		for _, name in UPPER do
			local arm = character:FindFirstChild(name)
			if arm and arm:IsA("BasePart") and arm.CFrame.UpVector.Y < 0.6 then
				arm.LocalTransparencyModifier = 0
			end
		end
	end

	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local moves = if Settings.get("HeadBob") and not Settings.calm() and humanoid.FloorMaterial ~= Enum.Material.Air and speed > 1 then math.min(1, speed / 14) else 0
	bob += dt * (5 + speed * 0.45)
	camera.CFrame *= CFrame.new(math.cos(bob) * BOB.X * moves, sink + math.abs(math.sin(bob)) * BOB.Y * moves, 0)

	local running = character:GetAttribute("Stance") == "Run" and speed > 11 and not Settings.calm()
	wider += ((if running then 4 else 0) - wider) * math.min(1, dt * 5)
	camera.FieldOfView = Settings.get("FieldOfView") + wider

	-- Friends see where you look: your lamp and your head follow it.
	local pitch = math.deg(math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1)))
	if os.clock() - lastTold > TELL and math.abs(pitch - lastPitch) > 4 then
		lastPitch, lastTold = pitch, os.clock()
		Net.send("Look", math.round(pitch))
	end
end

function View.start()
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	RunService:BindToRenderStep("KitView", Enum.RenderPriority.Camera.Value + 2, step)
end

return View
