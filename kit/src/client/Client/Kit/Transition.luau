--!strict
-- Covers the screen while something changes behind it: a new map, a new life, a new place. Two doors in the colours of the
-- game close and open again. With less motion it is a quiet fade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Settings = require("./Settings")
local Ui = require("./Ui")

local CLOSE, OPEN = 0.35, 0.5 -- seconds
local LONGEST = 12 -- then the screen opens, whatever is missing

local Transition = {}
Transition.covered = false

local gui = Ui.screen("KitTransition", 900, Enum.ScreenInsets.None)
local top = Ui.new("Frame", { Name = "Top", Size = UDim2.fromScale(1, 0.505), BackgroundColor3 = Ui.theme.color.loading }, gui)
local bottom = Ui.new("Frame", { Name = "Bottom", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1, 0.505), BackgroundColor3 = Ui.theme.color.loading }, gui)
for _, door in { top, bottom } do
	Ui.new("Frame", { AnchorPoint = Vector2.new(0, if door == top then 1 else 0), Position = UDim2.fromScale(0, if door == top then 1 else 0), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Ui.theme.color.coin }, door)
end
gui.Enabled = false

local turn = 0

local function move(closed: boolean, seconds: number)
	turn += 1
	local mine = turn
	local calm = Settings.calm()
	gui.Enabled = true
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, if closed then Enum.EasingDirection.Out else Enum.EasingDirection.In)
	for _, door in { top, bottom } do
		local home = if door == top then 0 else 1
		local away = if door == top then -0.53 else 1.53
		if calm then
			door.Position = UDim2.fromScale(0, home)
			door.BackgroundTransparency = if closed then 1 else 0
			TweenService:Create(door, info, { BackgroundTransparency = if closed then 0 else 1 }):Play()
		else
			door.BackgroundTransparency = 0
			if not Transition.covered and closed then
				door.Position = UDim2.fromScale(0, away)
			end
			TweenService:Create(door, info, { Position = UDim2.fromScale(0, if closed then home else away) }):Play()
		end
	end
	task.wait(seconds)
	if mine == turn and not closed then
		gui.Enabled = false
	end
end

function Transition.close(instantly: boolean?)
	move(true, if instantly then 0 else CLOSE)
	Transition.covered = true
end

function Transition.open()
	Transition.covered = false
	move(false, OPEN)
end

-- Something solid under this place, and the camera looking at the character that stands there.
function Transition.waitForGround(position: Vector3, limit: number?): boolean
	local since = os.clock()
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	while os.clock() - since < (limit or LONGEST) do
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		params.FilterDescendantsInstances = { character :: any }
		if root and (root.Position - position).Magnitude < 40 and workspace:Raycast(root.Position, Vector3.new(0, -60, 0), params) then
			return true
		end
		task.wait()
	end
	return false
end

function Transition.start()
	local player = Players.LocalPlayer
	gui.Parent = player:WaitForChild("PlayerGui")
	local travel = ReplicatedStorage:WaitForChild("KitTravel") :: RemoteEvent
	travel.OnClientEvent:Connect(function(goal: Vector3, look: Vector3)
		Transition.close()
		Transition.waitForGround(goal)
		local camera = workspace.CurrentCamera
		if camera and player.CameraMode == Enum.CameraMode.LockFirstPerson then -- there the body follows the eyes, not the other way round
			camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, look)
		end
		task.wait(0.25) -- two or three frames of the new place, still behind the doors
		Transition.open()
	end)

	-- A new life: close before the body disappears, open when the new one stands.
	local function follow(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.Died:Connect(function()
				task.wait(math.max(0, Players.RespawnTime - CLOSE - 0.15))
				if player.Character == character then
					Transition.close()
					local since = os.clock()
					while player.Character == character and os.clock() - since < LONGEST do
						task.wait()
					end
					local new = player.Character or player.CharacterAdded:Wait()
					local root = new:WaitForChild("HumanoidRootPart", 10) :: BasePart?
					if root then
						Transition.waitForGround(root.Position)
					end
					task.wait(0.2)
					Transition.open()
				end
			end)
		end
	end
	player.CharacterAdded:Connect(follow)
	if player.Character then
		task.spawn(follow, player.Character)
	end
end

return Transition
