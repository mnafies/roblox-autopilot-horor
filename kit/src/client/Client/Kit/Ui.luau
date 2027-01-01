--!strict
-- The building blocks of every screen. Colours, corners and letters come from the theme, so a game changes its look there and
-- not here.

local GuiService = game:GetService("GuiService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ids = require(ReplicatedStorage.Shared.Ids)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Theme = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Theme")) :: any

local Ui = {}
Ui.theme = Theme
Ui.pressed = Signal.new() -- any button, for the click sound

function Ui.new(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class :: any) :: any
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
		item.FontFace = Theme.font.body
		item.TextColor3 = Theme.color.textMain
		item.TextSize = Theme.textSize
		item.Text = ""
	end
	if class == "TextLabel" or class == "ImageLabel" then
		item.BackgroundTransparency = 1
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

function Ui.corner(item: Instance, pixels: number)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, pixels) }, item)
end

function Ui.pad(item: Instance, x: number, y: number)
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y) }, item)
end

function Ui.row(parent: Instance, gap: number, vertical: boolean?): UIListLayout
	return Ui.new("UIListLayout", {
		FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
		VerticalAlignment = if vertical then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap),
	}, parent)
end

-- A picture from Ids.images, or the character that stands in for it until the picture is there.
function Ui.icon(name: string, instead: string, size: number, color: Color3, parent: Instance): GuiObject
	local image = Ids.images[name]
	if image then
		return Ui.new("ImageLabel", { Name = "Icon", Image = image, ImageColor3 = color, Size = UDim2.fromOffset(size, size), ScaleType = Enum.ScaleType.Fit }, parent)
	end
	if instead == "●" then -- drawn, because the letter is tiny in most fonts
		local holder = Ui.new("Frame", { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) }, parent)
		local dot = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), BackgroundColor3 = color }, holder)
		Ui.corner(dot, size)
		return holder
	end
	return Ui.new("TextLabel", { Name = "Icon", Text = instead, TextColor3 = color, Size = UDim2.fromOffset(size, size), TextSize = size * 0.8 }, parent)
end

local KEY_WORDS = { Space = "Space", LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Tab = "Tab", Return = "Enter" }

-- What is written on a key of this player's own keyboard.
function Ui.keyWords(code: Enum.KeyCode): string
	local words = KEY_WORDS[code.Name] or UserInputService:GetStringForKeyCode(code)
	return if string.match(words, "%S") then words else code.Name
end

-- The key of an action, for the device in use. It follows a new device and a new key by itself. (Roblox has an
-- InputActionLabel for this, but in December 2026 it still showed nothing.)
function Ui.key(action: InputAction, size: number, parent: Instance): Frame
	local frame = Ui.new("Frame", { Name = "Key", Size = UDim2.fromOffset(size, size), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.color.textMain }, parent)
	frame:SetAttribute("KitKeep", true) -- a key has one name
	Ui.corner(frame, math.round(size / 4))
	local image = Ui.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size - 4, size - 4), ScaleType = Enum.ScaleType.Fit, ImageColor3 = Theme.color.panel }, frame) -- the pictures of Roblox are white
	local words = Ui.new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(size, size), TextSize = math.round(size * 0.55), FontFace = Theme.font.title, TextColor3 = Theme.color.panel }, frame)
	Ui.pad(words, 6, 0)
	local function show()
		local kind = UserInputService.PreferredInput
		local item = (action.PreferredBinding or -- nothing in it yet while the game starts
			action:FindFirstChild(if kind == Enum.PreferredInput.KeyboardAndMouse then "Keyboard" elseif kind == Enum.PreferredInput.Gamepad then "Gamepad" else "Touch")) :: InputBinding?
		local code = item and item.KeyCode
		local known = code ~= nil and code ~= Enum.KeyCode.None
		local picture = if known then UserInputService:GetImageForKeyCode(code :: any) else ""
		image.Image, image.Visible = picture, picture ~= ""
		words.Visible = picture == ""
		words.Text = if known and picture == "" then Ui.keyWords(code :: any) else ""
		frame.BackgroundTransparency = if known then 0 else 1
	end
	local connections = { UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		task.defer(show)
	end) }
	for _, item in action:GetChildren() do
		if item:IsA("InputBinding") then
			table.insert(connections, item:GetPropertyChangedSignal("KeyCode"):Connect(function()
				task.defer(show)
			end))
		end
	end
	frame.Destroying:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)
	show()
	return frame
end

local FACE = {
	primary = { "buttonPrimary", "buttonPrimaryText" },
	quiet = { "buttonQuiet", "textMain" },
	danger = { "danger", "buttonPrimaryText" },
	success = { "success", "buttonPrimaryText" },
}

function Ui.paint(button: GuiButton, kind: string)
	local face = FACE[kind]
	button.BackgroundColor3 = Theme.color[face[1]]
	if button:IsA("TextButton") then
		button.TextColor3 = Theme.color[face[2]]
	end
	local stroke = button:FindFirstChild("Edge") :: UIStroke?
	if stroke then
		stroke.Color = Theme.color[face[1]]:Lerp(Color3.new(), 0.35)
	end
end

type ButtonOptions = { text: string?, kind: string?, width: number?, height: number?, name: string?, order: number? }

-- A button that sinks when it is pressed. Never smaller than a thumb needs.
function Ui.button(options: ButtonOptions, parent: Instance, onPress: (() -> ())?): TextButton
	local height = math.max(options.height or 48, 44)
	local button = Ui.new("TextButton", {
		Name = options.name or options.text or "Button", Text = options.text or "", AutoButtonColor = false, FontFace = Theme.font.title,
		Size = UDim2.fromOffset(options.width or 0, height), AutomaticSize = if options.width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		LayoutOrder = options.order or 0,
	}, parent)
	Ui.corner(button, Theme.corner.button)
	Ui.new("UIStroke", { Name = "Edge", Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	if not options.width then
		Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, button)
	end
	Ui.paint(button, options.kind or "primary")
	local shade = Ui.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.88, 0.88, 0.88)) }, button)
	local scale = Ui.new("UIScale", { Name = "Press" }, button)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local state = button.GuiState
		scale.Scale = if state == Enum.GuiState.Press then 0.95 else 1
		shade.Color = if state == Enum.GuiState.Hover then ColorSequence.new(Color3.new(0.94, 0.94, 0.94), Color3.new(0.82, 0.82, 0.82)) else ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.88, 0.88, 0.88))
	end)
	button.Activated:Connect(function()
		Ui.pressed:Fire()
		if onPress then
			onPress()
		end
	end)
	return button
end

-- Yes or no. The knob moves and a check appears: colour alone never says it.
function Ui.switch(value: boolean, parent: Instance, onChange: (boolean) -> ()): TextButton
	local button = Ui.button({ width = 76, height = 44, name = "Switch" }, parent)
	local knob = Ui.new("TextLabel", {
		Name = "Knob", BackgroundTransparency = 0, BackgroundColor3 = Theme.color.panel, Size = UDim2.fromOffset(32, 32),
		TextSize = 20, AnchorPoint = Vector2.new(0, 0.5), FontFace = Theme.font.title,
	}, button)
	Ui.corner(knob, 16)
	local on = value
	local function show(new: boolean, still: boolean?)
		on = new
		Ui.paint(button, if on then "success" else "quiet")
		knob.Text = if on then "✓" else "–"
		local goal = { Position = UDim2.new(0, if on then 38 else 6, 0.5, 0) }
		if still then
			knob.Position = goal.Position
		else
			TweenService:Create(knob, TweenInfo.new(0.14), goal):Play()
		end
	end
	show(value, true)
	button.Activated:Connect(function()
		show(not on)
		onChange(on)
	end)
	return button
end

-- One of a few. Works with a tap, a click, and the stick of a gamepad.
function Ui.choice(options: { string }, value: string, parent: Instance, onChange: (string) -> ()): Frame
	local frame = Ui.new("Frame", { Name = "Choice", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 46) }, parent)
	Ui.row(frame, 6)
	local buttons: { [string]: TextButton } = {}
	local function show(now: string)
		for name, button in buttons do
			Ui.paint(button, if name == now then "primary" else "quiet")
			button.Text = if name == now then `✓ {name}` else name
		end
	end
	for i, name in options do
		buttons[name] = Ui.button({ text = name, height = 44, order = i }, frame, function()
			show(name)
			onChange(name)
		end)
	end
	show(value)
	return frame
end

-- A row of steps with less and more. Easier for a thumb and a gamepad than a thin line to drag.
function Ui.steps(from: number, to: number, step: number, value: number, words: (number) -> string, parent: Instance, onChange: (number) -> ()): Frame
	local frame = Ui.new("Frame", { Name = "Steps", BackgroundTransparency = 1, Size = UDim2.fromOffset(260, 46) }, parent)
	Ui.row(frame, 8)
	local now = value
	local label: TextLabel, fill: Frame
	local function show(new: number)
		now = new
		label.Text = words(new)
		fill.Size = UDim2.fromScale((new - from) / (to - from), 1)
	end
	local function add(amount: number)
		return function()
			local new = math.clamp(math.round((now + amount) / step) * step, from, to)
			if math.abs(new - now) > step / 10 then
				show(new)
				onChange(new)
			end
		end
	end
	Ui.button({ text = "–", name = "Less", kind = "quiet", width = 48, height = 44, order = 1 }, frame, add(-step))
	local bar = Ui.new("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(148, 34), BackgroundColor3 = Theme.color.buttonQuiet, ClipsDescendants = true }, frame)
	Ui.corner(bar, 8)
	fill = Ui.new("Frame", { BackgroundColor3 = Theme.color.buttonPrimary, BackgroundTransparency = 0.74 }, bar) -- the number on it stays readable
	Ui.corner(fill, 8)
	label = Ui.new("TextLabel", { Size = UDim2.fromScale(1, 1), FontFace = Theme.font.title, ZIndex = 2 }, bar)
	Ui.button({ text = "+", name = "More", kind = "quiet", width = 48, height = 44, order = 3 }, frame, add(step))
	show(value)
	return frame
end

-- How big things should be on this screen. A TV is far away, a phone is small.
function Ui.scale(): number
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local display = GuiService.ViewportDisplaySize
	if display == Enum.DisplaySize.Large then
		return math.clamp(size.Y / 760, 1.2, 2.4)
	elseif display == Enum.DisplaySize.Small then
		return math.clamp(math.min(size.X, size.Y) / 390, 0.86, 1.1)
	end
	return math.clamp(math.min(size.Y / 860, size.X / 1100), 0.86, 1.5)
end

-- Calls the function now and whenever the screen changes.
function Ui.onScreen(apply: () -> ())
	local connection: RBXScriptConnection? = nil
	local function follow()
		if connection then
			connection:Disconnect()
		end
		local camera = workspace.CurrentCamera
		if camera then
			connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(apply)
		end
		apply()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(follow)
	GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(apply)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(apply)
	follow()
end

function Ui.screen(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
	return Ui.new("ScreenGui", { Name = name, DisplayOrder = order, ScreenInsets = insets, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
end

return Ui
