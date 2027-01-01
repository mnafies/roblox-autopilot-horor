--!strict
-- Playing with friends: the invitation of Roblox, and photos together. A photo spot is a part with the tag KitPhotoSpot. Its
-- front looks at the camera. Everyone who stands near takes a pose, and the pictures belong to each player.

local CaptureService = game:GetService("CaptureService")
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Audio = require("./Audio")
local Controls = require("./Controls")
local Gestures = require("./Gestures")
local Hud = require("./Hud")
local Ui = require("./Ui")

local NEAR = 14 -- studs around a photo spot
local INVITE_AGAIN = 600 -- seconds between two offers

local Social = {}

local player = Players.LocalPlayer
local gui = Ui.screen("KitPhoto", 50, Enum.ScreenInsets.DeviceSafeInsets)
local tools = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Visible = false }, gui)
Ui.row(tools, 10)
local count = Ui.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(200, 160), TextSize = 120, FontFace = Ui.theme.font.title, TextColor3 = Color3.new(1, 1, 1), Visible = false }, gui)
Ui.new("UIStroke", { Thickness = 4, Color = Ui.theme.color.textMain }, count)
local takeButton: TextButton
local busy = false
local spot: BasePart? = nil

---------------------------------------------------------------- friends

function Social.canInviteAsync(): boolean
	local worked, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	return worked and can == true
end

-- The window of Roblox itself. Only from a button the player pressed. The invitation says who sent it, so that the lobby can
-- bring the friend to the right group.
function Social.invite()
	task.spawn(function()
		if Social.canInviteAsync() then
			pcall(function()
				local options = Instance.new("ExperienceInviteOptions")
				options.LaunchData = `from={player.UserId}`
				SocialService:PromptGameInvite(player, options)
			end)
		else
			Hud.say("Invites are not available here")
		end
	end)
end

local lastOffer = -INVITE_AGAIN
-- Call it after a happy moment. It asks now and then, never twice in a row, and nothing depends on the answer.
function Social.offerInvite()
	if os.clock() - lastOffer < INVITE_AGAIN then
		return
	end
	lastOffer = os.clock()
	task.spawn(function()
		if Social.canInviteAsync() then
			Hud.ask("Play this with a friend?", "Invite", function(yes)
				if yes then
					Social.invite()
				end
			end)
		end
	end)
end

---------------------------------------------------------------- photos

local function nearest(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		for _, item in CollectionService:GetTagged("KitPhotoSpot") do
			if item:IsA("BasePart") and (item.Position - root.Position).Magnitude < NEAR then
				return item
			end
		end
	end
	return nil
end

local function aim()
	local camera = workspace.CurrentCamera
	if spot and camera then
		local from = (spot.CFrame * CFrame.new(0, 5, -13)).Position
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(from, spot.Position + Vector3.new(0, 3, 0))
	end
end

function Social.isPhotoMode(): boolean
	return Hud.isHidden()
end

-- On a gamepad a button has to be chosen, or there is nothing to press.
local function showTools(shown: boolean)
	tools.Visible = shown
	GuiService.SelectedObject = if shown and Controls.device() == "Gamepad" then takeButton else nil
end

function Social.setPhotoMode(on: boolean)
	if on == Hud.isHidden() or busy then
		return
	end
	Hud.setHidden(on)
	Controls.setMenuOpen(on, "Photo")
	showTools(on)
	spot = if on then nearest() else nil
	if spot then
		RunService:BindToRenderStep("KitPhoto", Enum.RenderPriority.Camera.Value + 1, aim)
	else
		pcall(RunService.UnbindFromRenderStep, RunService, "KitPhoto")
		if workspace.CurrentCamera then
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
	end
end

-- Counts down, takes the picture without any buttons in it, and asks where it should go.
function Social.takePhoto(onDone: ((string) -> ())?)
	if busy then
		return
	end
	busy = true
	showTools(false)
	task.spawn(function()
		if spot then
			Gestures.play("Brave")
		end
		count.Visible = true
		for i = 3, 1, -1 do
			count.Text = tostring(i)
			Audio.play("Count")
			task.wait(0.7)
		end
		count.Visible = false
		RunService.PreRender:Wait()
		RunService.PreRender:Wait()
		local finished = false
		local worked = pcall(CaptureService.CaptureScreenshot, CaptureService, function(content: any)
			finished = true
			busy = false
			showTools(Hud.isHidden())
			if onDone then
				onDone(tostring(content))
			else
				CaptureService:PromptShareCapture(Content.fromUri(content), "", function() end, function()
					CaptureService:PromptSaveCapturesToGallery({ content }, function() end)
				end)
			end
		end)
		task.wait(5)
		if not worked or not finished then
			busy = false
			showTools(Hud.isHidden())
		end
	end)
end

function Social.start()
	gui.Parent = player:WaitForChild("PlayerGui")
	takeButton = Ui.button({ text = "Take photo", order = 1 }, tools, function()
		Social.takePhoto()
	end)
	Ui.button({ text = "Done", kind = "quiet", order = 2 }, tools, function()
		Social.setPhotoMode(false)
	end)
	Controls.on("Photo", function()
		Social.setPhotoMode(not Hud.isHidden())
	end)
	Controls.back:Connect(function()
		Social.setPhotoMode(false)
	end)
	Controls.deviceChanged:Connect(function()
		if tools.Visible then
			showTools(true)
		end
	end)
end

return Social
