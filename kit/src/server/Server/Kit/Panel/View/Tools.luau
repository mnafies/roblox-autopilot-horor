--!strict
-- The tools that run on the owner's or a member's own device: watching a player, flying, and the camera for videos. The server
-- has said yes before the first two start; the third one only moves this camera.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local kit = ReplicatedStorage:WaitForChild("Client"):WaitForChild("Kit")
local Controls = (require :: any)(kit:WaitForChild("Controls"))
local Hud = (require :: any)(kit:WaitForChild("Hud"))
local Show = (require :: any)(kit:WaitForChild("Show"))
local Ui = (require :: any)(kit:WaitForChild("Ui"))

local FLY, FILM = 60, 28 -- studs per second

local Tools = {}
Tools.act = function(_: string, _: { [string]: any }) end -- set by the main script
Tools.active = "" -- for tests

local gui = script.Parent :: any
local bar = Ui.new("Frame", { Name = "ToolBar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Ui.theme.color.panel, Visible = false }, gui)
Ui.corner(bar, Ui.theme.corner.button)
Ui.pad(bar, 12, 6)
Ui.row(bar, 12)
local barScale = Ui.new("UIScale", {}, bar)
local label = Ui.new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44), LayoutOrder = 1 }, bar)
local stopTool: (() -> ())? = nil
local stopButton = Ui.button({ text = "Stop", kind = "danger", height = 44, order = 2 }, bar, function()
	Tools.stop()
end)

local function showBar(text: string, choose: boolean)
	label.Text, barScale.Scale, bar.Visible = text, Ui.scale(), true
	if choose and Controls.device() == "Gamepad" then
		GuiService.SelectedObject = stopButton
	end
end

local function humanoidOf(who: Player): Humanoid?
	return if who.Character then who.Character:FindFirstChildOfClass("Humanoid") else nil
end

function Tools.stop()
	local stop = stopTool
	stopTool, Tools.active = nil, ""
	bar.Visible = false
	if GuiService.SelectedObject == stopButton then
		GuiService.SelectedObject = nil
	end
	if stop then
		stop()
	end
end

-- Where the stick, the keys or the thumb point, seen from this camera and with its slope, and up while jump is held. Roblox
-- already turns every device into the direction of the character, also when the character itself cannot walk.
local function wish(facing: CFrame): Vector3
	local humanoid = humanoidOf(player)
	if not humanoid then
		return Vector3.zero
	end
	local flat = facing.LookVector * Vector3.new(1, 0, 1)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local move = humanoid.MoveDirection
	local way = facing.LookVector * move:Dot(flat) + facing.RightVector * move:Dot(facing.RightVector)
	return if humanoid.Jump then way + Vector3.yAxis else way
end

---------------------------------------------------------------- watching a player

local function watch(who: Player)
	local camera = workspace.CurrentCamera
	local function look()
		camera.CameraSubject = humanoidOf(who) or camera.CameraSubject
	end
	look()
	local connections = {
		who.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			look()
		end),
		Players.PlayerRemoving:Connect(function(left)
			if left == who then
				Hud.say(`{who.Name} left`)
				Tools.stop()
			end
		end),
	}
	showBar(`Watching {who.Name}`, true)
	stopTool = function()
		for _, connection in connections do
			connection:Disconnect()
		end
		camera.CameraSubject = humanoidOf(player)
		Tools.act("StopWatching", {})
	end
end

---------------------------------------------------------------- flying

local stopFlying: (() -> ())? = nil
local function fly(on: boolean)
	if stopFlying then
		stopFlying()
		stopFlying = nil
	end
	local humanoid = humanoidOf(player)
	local root = humanoid and humanoid.RootPart
	if not on or not humanoid or not root then
		return
	end
	local spot = Ui.new("Attachment", { Name = "KitFly" }, root)
	local push = Ui.new("LinearVelocity", { Attachment0 = spot, MaxForce = math.huge, VectorVelocity = Vector3.zero, RelativeTo = Enum.ActuatorRelativeTo.World }, spot)
	local turn = Ui.new("AlignOrientation", { Attachment0 = spot, Mode = Enum.OrientationAlignmentMode.OneAttachment, MaxTorque = math.huge, Responsiveness = 30, CFrame = root.CFrame.Rotation }, spot)
	humanoid.PlatformStand = true
	local connection = RunService.PreSimulation:Connect(function()
		local camera = workspace.CurrentCamera
		local way = wish(camera.CFrame)
		push.VectorVelocity = if way.Magnitude > 0.05 then way.Unit * FLY * math.min(1, way.Magnitude) else Vector3.zero
		local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.05 then
			turn.CFrame = CFrame.lookAt(Vector3.zero, flat)
		end
	end)
	stopFlying = function()
		connection:Disconnect()
		spot:Destroy()
		humanoid.PlatformStand = false
	end
	humanoid.Died:Once(function()
		if stopFlying then
			stopFlying()
			stopFlying = nil
		end
	end)
end

Show.panelGone = function() -- the role was taken away while a tool was on: nobody stays stuck
	Tools.stop()
	fly(false)
end

---------------------------------------------------------------- the camera for videos

local function film()
	local camera, humanoid = workspace.CurrentCamera, humanoidOf(player)
	local speed, height = 16, 7.2
	if humanoid then -- the body stays where it is, while its keys move the camera
		speed, height = humanoid.WalkSpeed, humanoid.JumpHeight
		humanoid.WalkSpeed, humanoid.JumpHeight = 0, 0
	end
	local at, pace = camera.CFrame.Position, Vector3.zero
	local pitch, yaw = camera.CFrame:ToOrientation()
	local wantPitch, wantYaw = pitch, yaw
	camera.CameraType = Enum.CameraType.Scriptable
	Hud.setHidden(true)
	Controls.setMenuOpen(true, "")
	local chrome = {}
	for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Captures } do
		chrome[kind] = StarterGui:GetCoreGuiEnabled(kind)
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
	end
	local shownAt = os.clock()
	local device = Controls.device()
	-- Nothing is chosen here on a gamepad: a chosen button would take the stick that moves the camera.
	showBar(if device == "Gamepad" then "B stops. Y shows this again" elseif device == "Touch" then "Tap the screen to see this again" else "X or a click shows this again", false)

	local connections = {}
	local function turn(x: number, y: number)
		wantYaw -= x
		wantPitch = math.clamp(wantPitch - y, -1.45, 1.45)
	end
	table.insert(connections, UserInputService.InputChanged:Connect(function(input, used)
		if input.UserInputType == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			turn(input.Delta.X * 0.004, input.Delta.Y * 0.004)
		elseif input.UserInputType == Enum.UserInputType.Touch and not used and input.Position.X > camera.ViewportSize.X * 0.4 then
			turn(input.Delta.X * 0.006, input.Delta.Y * 0.006)
		end
	end))
	table.insert(connections, UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		elseif input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.X or input.KeyCode == Enum.KeyCode.ButtonY then
			shownAt = os.clock()
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end))
	local forgetBack = Controls.back:Connect(function() -- a signal of the kit gives back a function
		Tools.stop()
	end)
	RunService:BindToRenderStep("KitFilm", Enum.RenderPriority.Camera.Value + 2, function(dt)
		if Controls.device() == "Gamepad" then
			for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
				if input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.15 then
					turn(input.Position.X * dt * 1.6, -input.Position.Y * dt * 1.6)
				end
			end
		end
		local soft = 1 - math.exp(-6 * dt) -- slow starts and stops look calm on a video
		pitch += (wantPitch - pitch) * soft
		yaw += (wantYaw - yaw) * soft
		local facing = CFrame.fromOrientation(pitch, yaw, 0)
		pace += (wish(facing) * FILM - pace) * soft
		at += pace * dt
		camera.CFrame = CFrame.new(at) * facing
		local shown = os.clock() - shownAt < 4
		if bar.Visible ~= shown then
			bar.Visible = shown
		end
	end)
	stopTool = function()
		RunService:UnbindFromRenderStep("KitFilm")
		forgetBack()
		for _, connection in connections do
			connection:Disconnect()
		end
		for kind, on in chrome do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, on)
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		camera.CameraType = Enum.CameraType.Custom
		if humanoid and humanoid.Parent then
			humanoid.WalkSpeed, humanoid.JumpHeight = speed, height
		end
		Controls.setMenuOpen(false)
		Hud.setHidden(false)
	end
end

function Tools.run(extra: any)
	if extra.tool == "Fly" then
		fly(extra.on)
		return
	end
	Tools.stop()
	Tools.active = extra.tool
	if extra.tool == "Watch" then
		local who = Players:GetPlayerByUserId(extra.who)
		if who then
			watch(who)
		end
	elseif extra.tool == "Cinematic" then
		film()
	end
end

return Tools
