--!strict
-- The first thing a player sees. It covers the whole world until Client/Kit/Kit says that everything behind it is ready.
-- Light on purpose: only shapes and words, and the pictures of this game when they are there.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Look = require(script.Parent:WaitForChild("LoadingLook")) :: any
local Theme = require(script.Parent:WaitForChild("Theme")) :: any

local CHOICE_TIME = 5 -- seconds before the recommended quality is taken
local STUCK = 75 -- seconds without a step forward: something broke, and a half-loaded game beats no game
local SKIP_AFTER = 15 -- seconds before "Play now" appears

local LoadingScreen = {}
LoadingScreen.since = os.clock()
LoadingScreen.shown = false

local color = Theme.color
local gui: ScreenGui, back: Frame, fill: Frame, tip: TextLabel, middle: Frame, skipButton: TextButton
local wantsSkip, skipAllowed = false, false
local lastStep = os.clock()

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class :: any) :: any
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	if item:IsA("TextLabel") or item:IsA("TextButton") then
		item.FontFace = Theme.font.title
		item.TextColor3 = color.loadingText
		item.Text = ""
	end
	if item:IsA("TextLabel") then
		item.BackgroundTransparency = 1
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function round(item: Instance, radius: UDim)
	new("UICorner", { CornerRadius = radius }, item)
end

function LoadingScreen.show()
	if LoadingScreen.shown then
		return
	end
	LoadingScreen.shown = true
	gui = new("ScreenGui", { Name = "KitLoading", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 1000, ResetOnSpawn = false })
	back = new("Frame", { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.loading, Active = true }, gui)
	if Look.image ~= "" then
		new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Look.image, ScaleType = Enum.ScaleType.Crop }, back)
	end
	middle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.5), BackgroundTransparency = 1 }, back)
	local logo = new("TextLabel", { Name = "Logo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.35), Size = UDim2.fromScale(1, 0.34), Text = Look.title, TextScaled = true }, middle)
	new("UITextSizeConstraint", { MaxTextSize = 96 }, logo)
	if Look.logo ~= "" then
		logo.Text = ""
		new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Look.logo, ScaleType = Enum.ScaleType.Fit }, logo)
	end

	-- One small thing to touch while waiting: a block that hops.
	local toy = new("TextButton", { Name = "Toy", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.95), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = color.coin, AutoButtonColor = false, Text = "◕‿◕", TextSize = 34, TextColor3 = color.loading }, middle)
	round(toy, UDim.new(0, 16))
	local hopping = false
	toy.Activated:Connect(function()
		if hopping then
			return
		end
		hopping = true
		TweenService:Create(toy, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Position = UDim2.new(0.5, 0, 0.95, -56) }):Play()
		TweenService:Create(toy, TweenInfo.new(0.44), { Rotation = toy.Rotation + 90 }):Play()
		task.wait(0.46)
		hopping = false
	end)

	local track = new("Frame", { Name = "Track", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.new(0.6, 0, 0, 12), BackgroundColor3 = color.loadingText, BackgroundTransparency = 0.75 }, back)
	round(track, UDim.new(0.5, 0))
	fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = color.coin }, track)
	round(fill, UDim.new(0.5, 0))
	tip = new("TextLabel", { Name = "Tip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.new(0.9, 0, 0, 30), FontFace = Theme.font.body, TextSize = 18, TextWrapped = true }, back)
	skipButton = new("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -92), Size = UDim2.fromOffset(160, 48), BackgroundColor3 = color.buttonPrimary, TextColor3 = color.buttonPrimaryText, Text = "Play now", TextSize = 20, Visible = false }, back)
	round(skipButton, UDim.new(0, Theme.corner.button))
	skipButton.Activated:Connect(function()
		wantsSkip = true
	end)
	local toyScale, skipScale = new("UIScale", {}, toy), new("UIScale", {}, skipButton)
	local function fit() -- made for a phone, and bigger on a bigger screen
		local scale = math.clamp(gui.AbsoluteSize.Y / 540, 1, 2.6)
		toyScale.Scale, skipScale.Scale = scale, scale
		tip.TextSize, tip.Size, tip.Position = 18 * scale, UDim2.new(0.9, 0, 0, 30 * scale), UDim2.new(0.5, 0, 1, -18 * scale)
		track.Size, track.Position = UDim2.new(0.6, 0, 0, 12 * scale), UDim2.new(0.5, 0, 1, -58 * scale)
		skipButton.Position = UDim2.new(0.5, 0, 1, -86 * scale)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	fit()

	task.spawn(function()
		local i = 0
		while gui.Parent do
			if #Look.tips > 0 then
				tip.Text = Look.tips[i % #Look.tips + 1]
				i += 1
			end
			task.wait(4)
		end
	end)
	task.spawn(function()
		while gui.Parent do
			if not GuiService.ReducedMotionEnabled then
				logo.Rotation = math.sin(os.clock() * 1.6) * 1.5
			end
			if skipAllowed and os.clock() - LoadingScreen.since > SKIP_AFTER and not wantsSkip then
				skipButton.Visible = true
			end
			if os.clock() - lastStep > STUCK then
				warn("Loading took too long, so the game opens as it is")
				LoadingScreen.open(true)
				break
			end
			RunService.PreRender:Wait()
		end
	end)
end

-- How far it really is, 0 to 1. It never goes back, and never moves by itself.
function LoadingScreen.step(part: number)
	lastStep = os.clock()
	TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.max(part, 0.04), 1) }):Play()
end

function LoadingScreen.allowSkip()
	skipAllowed = true
end

function LoadingScreen.skipped(): boolean
	return wantsSkip
end

-- A small drawing of the same place at each quality, so nobody has to read to choose.
local function scene(level: number, picture: string, parent: Instance)
	local frame = new("Frame", { Name = "Scene", Size = UDim2.new(1, -16, 0.62, 0), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = if level == 3 and picture == "" then Color3.new(1, 1, 1) else Color3.fromRGB(150, 212, 245), ClipsDescendants = true }, parent)
	round(frame, UDim.new(0, 10))
	if picture ~= "" then
		new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = picture, ScaleType = Enum.ScaleType.Crop }, frame)
		return
	end
	if level == 3 then
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(120, 196, 250), Color3.fromRGB(255, 226, 190)) }, frame)
	end
	local function shape(x: number, y: number, width: number, height: number, paint: Color3, soft: number?, clear: number?)
		local item = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(width, height), BackgroundColor3 = paint, BackgroundTransparency = clear or 0 }, frame)
		round(item, UDim.new(soft or 0, 0))
	end
	shape(0.82, 0.2, 0.16, 0.24, Color3.fromRGB(255, 236, 150), 0.5)
	if level > 1 then
		shape(0.82, 0.2, 0.3, 0.44, Color3.fromRGB(255, 240, 170), 0.5, if level == 3 then 0.6 else 0.8)
	end
	shape(0.5, 0.92, 1.1, 0.4, Color3.fromRGB(104, 190, 100), 0)
	local trees = ({ { 0.25 }, { 0.2, 0.62 }, { 0.14, 0.4, 0.64, 0.9 } })[level]
	for i, x in trees do
		local tall = if i % 2 == 1 then 1 else 0.8
		if level > 1 then
			shape(x + 0.05, 0.8, 0.22, 0.07, Color3.fromRGB(50, 110, 60), 0.5, 0.45)
		end
		shape(x, 0.68, 0.04, 0.24, Color3.fromRGB(140, 94, 60))
		shape(x, 0.5 - tall * 0.02, 0.19 * tall, 0.34 * tall, Color3.fromRGB(56, 150, 80), 0.3)
	end
	for i = 1, ({ 0, 3, 9 })[level] do
		shape((i * 0.37) % 1, 0.12 + (i * 0.23) % 0.6, 0.02, 0.035, Color3.new(1, 1, 1), 0.5)
	end
end

-- Three cards. One tap is enough, and without a tap the recommended one is taken. Waits for the choice.
function LoadingScreen.chooseQuality(recommended: string): string
	local choice: string? = nil
	local touched = false
	local holder = new("Frame", { Name = "Quality", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.92, 0.56), BackgroundTransparency = 1 }, back)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	new("TextLabel", { Name = "Title", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.14, -12), Size = UDim2.new(0.9, 0, 0.06, 0), Text = "Choose your graphics", TextScaled = true }, back).ZIndex = 2
	middle.Visible = false
	local cards = {}
	for level, name in { "Low", "Medium", "High" } do
		local card = new("TextButton", { Name = name, LayoutOrder = level, Size = UDim2.fromScale(0.31, 1), BackgroundColor3 = color.panel, AutoButtonColor = true }, holder)
		new("UIAspectRatioConstraint", { AspectRatio = 1.05 }, card)
		round(card, UDim.new(0, Theme.corner.panel))
		scene(level, Look.quality[name] or "", card)
		new("TextLabel", { Position = UDim2.fromScale(0, 0.66), Size = UDim2.fromScale(1, 0.18), Text = name, TextColor3 = color.textMain, TextScaled = true }, card)
		local best = name == recommended
		new("TextLabel", { Position = UDim2.fromScale(0.04, 0.84), Size = UDim2.fromScale(0.92, 0.12), Text = if best then "★ Recommended" else ({ "Smooth", "Balanced", "Beautiful" })[level], TextColor3 = if best then color.success else color.textMuted, TextScaled = true, FontFace = Theme.font.body }, card)
		if best then
			new("UIStroke", { Thickness = 4, Color = color.success, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
		end
		card.Activated:Connect(function()
			choice, touched = name, true
		end)
		cards[name] = card
	end
	if GuiService:IsTenFootInterface() or game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cards[recommended]
	end
	local since = os.clock()
	while not choice and os.clock() - since < CHOICE_TIME do
		task.wait()
	end
	local result = choice or recommended
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(holder) then
		GuiService.SelectedObject = nil
	end
	if touched then
		task.wait(0.15)
	end
	holder:Destroy();
	(back:FindFirstChild("Title") :: Instance):Destroy()
	middle.Visible = true
	return result
end

local opening = false

-- Two halves slide apart, like the doors between maps.
function LoadingScreen.open(calm: boolean)
	if not LoadingScreen.shown or not gui.Parent or opening then
		return
	end
	opening = true
	if calm then
		for _, item in back:GetDescendants() do
			if item:IsA("GuiObject") then
				item.Visible = false
			end
		end
		local tween = TweenService:Create(back, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
	else
		local halves = {}
		for i = 0, 1 do
			local half = new("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.505), BackgroundColor3 = color.loading }, gui)
			new("Frame", { AnchorPoint = Vector2.new(0, 1 - i), Position = UDim2.fromScale(0, 1 - i), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = color.coin }, half)
			halves[i] = half
		end
		back.Visible = false
		for i, half in halves do
			TweenService:Create(half, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, if i == 0 then -0.53 else 1.53) }):Play()
		end
		task.wait(0.62)
	end
	gui:Destroy()
end

return LoadingScreen
