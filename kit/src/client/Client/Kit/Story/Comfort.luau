--!strict
-- The first screen a player sees once: what is in this game, right next to the switches that soften it. Everything on it is in
-- the settings too, under Comfort. Nothing here changes the story, the endings or the rewards, and nothing here is for sale.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Controls = require("../Controls")
local Net = require("../Net")
local Settings = require("../Settings")
local SettingsSpec = require(ReplicatedStorage.Shared.Kit.SettingsSpec)
local Ui = require("../Ui")

local STEP = 0.16 -- how much brighter one step is, in stops
local SIGNS = { { shade = 10, words = "just gone" }, { shade = 26, words = "barely" }, { shade = 70, words = "clear" } }

local Comfort = {}
Comfort.exposure = 0 -- what the game itself wants. Set it with Comfort.setExposure, or the two fight each other.

local color = Ui.theme.color

local function brighter(): number
	return (Settings.get("Brightness") - 5) * STEP
end

local function light()
	Lighting.ExposureCompensation = Comfort.exposure + brighter()
end

function Comfort.setExposure(value: number)
	Comfort.exposure = value
	light()
end

-- Three signs on black. What the player sees here is what the setting does to dark places in the world.
function Comfort.picture(parent: Instance): Frame
	local frame = Ui.new("Frame", { Name = "Signs", Size = UDim2.fromOffset(264, 84), BackgroundColor3 = Color3.new() }, parent)
	Ui.corner(frame, 8)
	local signs = {}
	for i, sign in SIGNS do
		local label = Ui.new("TextLabel", { Position = UDim2.new((i - 1) / 3, 0, 0, 6), Size = UDim2.new(1 / 3, 0, 0, 46), Text = "✚", TextSize = 38 }, frame)
		Ui.new("TextLabel", { Position = UDim2.new((i - 1) / 3, 0, 0, 54), Size = UDim2.new(1 / 3, 0, 0, 22), Text = sign.words, TextSize = 14, TextColor3 = Color3.fromRGB(170, 170, 170) }, frame)
		signs[i] = label
	end
	local function show()
		for i, sign in SIGNS do
			local shade = math.clamp(sign.shade * 2 ^ (brighter() * 1.6), 0, 255)
			signs[i].TextColor3 = Color3.fromRGB(shade, shade, shade)
		end
	end
	show()
	local stop = Settings.changed:Connect(function(name)
		if name == "Brightness" then
			show()
		end
	end)
	frame.Destroying:Connect(stop)
	return frame
end

function Comfort.warning(): string
	local list = Config.warnings
	if #list == 0 then
		return "This game wants to scare you. You can soften it here."
	end
	local words = if #list == 1 then list[1] else `{table.concat(list, ", ", 1, #list - 1)} and {list[#list]}`
	return `This game has {words}. You can soften it here.`
end

-- Waits until the player goes on. Shown once, unless again is true.
function Comfort.showAsync(again: boolean?)
	if Settings.get("WarningSeen") and not again then
		return
	end
	local gui = Ui.screen("KitComfort", 700, Enum.ScreenInsets.DeviceSafeInsets)
	local back = Ui.new("Frame", { Name = "Back", Size = UDim2.new(1, 0, 1, 200), Position = UDim2.fromOffset(0, -100), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.25, Active = true }, gui)
	local panel = Ui.new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color.panel, Active = true }, gui)
	Ui.corner(panel, Ui.theme.corner.panel)
	local scale = Ui.new("UIScale", {}, panel)
	local body = Ui.new("ScrollingFrame", {
		Name = "Body", Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 1, -86), ScrollBarThickness = 6, ScrollBarImageColor3 = color.textMuted,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, panel)
	Ui.row(body, 10, true)
	local order = 0
	local function text(words: string, size: number, bold: boolean?)
		order += 1
		Ui.new("TextLabel", {
			LayoutOrder = order, Text = words, TextSize = size, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = if bold then Ui.theme.font.title else Ui.theme.font.body,
		}, body)
	end
	local function row(label: string, note: string?): Frame
		order += 1
		local frame = Ui.new("Frame", { Name = label, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
		Ui.row(frame, 12).Wraps = true
		Ui.new("TextLabel", {
			Name = "Label", LayoutOrder = 1, Size = UDim2.fromOffset(230, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, RichText = true,
			Text = if note then `{label}\n<font size="14">{note}</font>` else label,
		}, frame)
		return frame
	end
	text("Before you start", 26, true)
	text(Comfort.warning(), 18)
	Ui.choice(SettingsSpec.SCARES, Settings.get("JumpScares"), row("Sudden scares"), function(value)
		Settings.set("JumpScares", value)
	end).LayoutOrder = 2
	Ui.switch(Settings.get("StoryMode"), row("Story Mode", "A gentler threat for your whole group. Same story, same endings."), function(value)
		Settings.set("StoryMode", value)
	end).LayoutOrder = 2
	Ui.switch(Settings.get("Captions"), row("Captions", "Words for speech and important sounds"), function(value)
		Settings.set("Captions", value)
	end).LayoutOrder = 2
	order += 1
	Comfort.picture(body).LayoutOrder = order -- above its switch, so both are in view on a small phone
	Ui.steps(0, 10, 1, Settings.get("Brightness"), tostring, row("Brightness", "Until the middle sign is barely there"), function(value)
		Settings.set("Brightness", value)
	end).LayoutOrder = 2
	text("All of this stays in Settings, under Comfort.", 15)
	local done = false
	local go = Ui.button({ text = "Start", name = "Start", width = 200, height = 52 }, panel, function()
		done = true
	end)
	go.AnchorPoint, go.Position, go.Modal = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14), true
	local function fit()
		local s = Ui.scale()
		local area = gui.AbsoluteSize / s
		scale.Scale = s
		panel.Size = UDim2.fromOffset(math.min(600, area.X - 24), math.min(560, area.Y - 16))
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	Controls.setMenuOpen(true, "")
	if Controls.device() == "Gamepad" then
		GuiService.SelectedObject = go
	end
	while not done do
		task.wait(0.1)
	end
	GuiService.SelectedObject = nil
	Controls.setMenuOpen(false)
	Settings.set("WarningSeen", true)
	back:Destroy()
	gui:Destroy()
end

function Comfort.start()
	Comfort.exposure = Lighting.ExposureCompensation
	Settings.use({ "Brightness" }, light)
	-- One person who needs it is enough, so every device tells the server its own wish.
	local told: boolean? = nil
	Settings.use({ "StoryMode" }, function()
		local want = Settings.get("StoryMode") == true
		if want ~= (told or false) then
			told = want
			Net.send("StoryMode", want)
		end
	end)
end

return Comfort
