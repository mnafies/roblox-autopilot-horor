--!strict
-- The settings: Graphics, Sound, HUD, Controls and Comfort. Everything works at once, so the game behind it is the preview.
-- Also the small wheel with gestures, and the tab More: reporting a player, gift codes, and the rules.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Controls = require("./Controls")
local DevicePicture = require("./DevicePicture")
local Gestures = require("./Gestures")
local Graphics = require("./Graphics")
local Hud = require("./Hud")
local Language = require("./Language")
local Net = require("./Net")
local KeyRules = require(ReplicatedStorage.Shared.Kit.KeyRules)
local Place = require(ReplicatedStorage.Shared.Kit.Place)
local Poses = require(ReplicatedStorage.Shared.Kit.Poses)
local Settings = require("./Settings")
local SettingsSpec = require(ReplicatedStorage.Shared.Kit.SettingsSpec)
local TouchEdit = require("./TouchEdit")
local Ui = require("./Ui")

local color = Ui.theme.color
local TABS = { "Graphics", "Sound", "HUD", "Controls", "Comfort", "More" }

local Menu = {}

local gui = Ui.screen("KitMenu", 100, Enum.ScreenInsets.DeviceSafeInsets)
local panel = Ui.new("Frame", { Name = "Settings", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color.panel, Visible = false, Active = true }, gui)
Ui.corner(panel, Ui.theme.corner.panel)
Ui.new("UIStroke", { Thickness = 3, Color = color.buttonPrimary }, panel)
local panelScale = Ui.new("UIScale", {}, panel)
local title = Ui.new("TextLabel", { Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -100, 0, 48), Text = "Settings", TextSize = 26, FontFace = Ui.theme.font.title, TextXAlignment = Enum.TextXAlignment.Left }, panel)
local closeButton: TextButton
local tabs = Ui.new("ScrollingFrame", {
	Name = "Tabs", Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 0, 52), ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
}, panel)
Ui.pad(tabs, 3, 3)
Ui.row(tabs, 6)
local body = Ui.new("ScrollingFrame", {
	Name = "Body", Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 122), Size = UDim2.new(1, -32, 1, -136), ScrollBarThickness = 6,
	ScrollBarImageColor3 = color.textMuted, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, panel)
Ui.pad(body, 4, 4)
Ui.row(body, 8, true)

local wheel = Ui.new("Frame", { Name = "Gestures", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -90), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = color.panel, Visible = false, Active = true }, gui)
Ui.corner(wheel, Ui.theme.corner.panel)
Ui.pad(wheel, 10, 10)
Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(104, 64), CellPadding = UDim2.fromOffset(8, 8), FillDirectionMaxCells = 3 }, wheel)
local wheelScale = Ui.new("UIScale", {}, wheel)

local tab = "Graphics"
local tabButtons: { [string]: TextButton } = {}
local stopCapture: (() -> ())? = nil

---------------------------------------------------------------- rows

local order = 0
local function row(label: string, note: string?): Frame
	order += 1
	local frame = Ui.new("Frame", { Name = label, LayoutOrder = order, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
	local list = Ui.row(frame, 12)
	list.Wraps = true
	local words = Ui.new("TextLabel", {
		Name = "Label", LayoutOrder = 1, Size = UDim2.fromOffset(190, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, RichText = true,
		Text = if note then `{label}\n<font size="14">{note}</font>` else label,
	}, frame)
	Ui.new("UISizeConstraint", { MinSize = Vector2.new(0, 46) }, words)
	return frame
end

local function switch(label: string, name: string, note: string?)
	local frame = row(label, note)
	Ui.switch(Settings.get(name), frame, function(value)
		Settings.set(name, value)
	end).LayoutOrder = 2
end

local function percent(value: number): string
	return `{math.round(value * 100)}%`
end

local function steps(label: string, name: string, from: number, to: number, step: number, words: (number) -> string)
	local frame = row(label)
	Ui.steps(from, to, step, Settings.get(name), words, frame, function(value)
		Settings.set(name, value)
	end).LayoutOrder = 2
end

local function volume(label: string, name: string)
	steps(label, name, 0, SettingsSpec.VOLUME_STEPS, 1, function(value)
		return if value == 0 then "Off" else tostring(value)
	end)
end

local draw: (name: string) -> ()

local WHY = { Reserved = "Roblox uses that key", Wrong = "Use a key of this device" }

local function controlsPage()
	local device = Controls.device()
	if device == "Touch" then
		row("Your buttons")
		local frame = row("Move and resize", "Drag them where your thumbs are")
		Ui.button({ text = "Edit buttons", order = 2 }, frame, function()
			Menu.close()
			TouchEdit.open(function()
				Menu.open("Controls")
			end)
		end)
		switch("Left-handed", "LeftHanded", "Puts the buttons on the left")
		return
	end
	local used = {}
	for _, def in Place.actions do
		local key = KeyRules.current(def, device, Settings.get(device))
		if key then
			used[key] = def.label
		end
	end
	order += 1
	local holder = Ui.new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 128), BackgroundTransparency = 1 }, body)
	DevicePicture.draw(device, used, holder)
	for _, def in Place.actions do
		local frame = row(def.label)
		Ui.key(Controls.action(def.name), 40, frame).LayoutOrder = 2
		local note = Ui.new("TextLabel", { Name = "Note", LayoutOrder = 4, Size = UDim2.fromOffset(220, 46), TextSize = 15, TextWrapped = true, TextColor3 = color.danger, TextXAlignment = Enum.TextXAlignment.Left }, frame)
		local button: TextButton
		button = Ui.button({ text = "Change", name = `Change{def.name}`, kind = "quiet", order = 3 }, frame, function()
			if stopCapture then
				stopCapture()
			end
			button.Text, note.Text = "Press a key…", ""
			local asked = ""
			stopCapture = Controls.capture(device, function(key)
				local problem = Controls.problem(device, def.name, key)
				if problem and problem.kind ~= "Taken" then
					note.Text = `{WHY[problem.kind]}. Try another one.`
					return false
				elseif problem and asked ~= key then
					asked = key -- the same key again means: yes, swap them
					note.Text = `{problem.by} uses that key. Press it again to swap.`
					return false
				end
				Controls.rebind(device, def.name, key)
				return true
			end, function()
				stopCapture = nil
				if panel.Visible and tab == "Controls" then
					draw("Controls")
				end
			end)
		end)
	end
end

local PANEL = (Config :: any).panel or {}
local RULES = PANEL.rules or { "Be kind to everybody.", "No cheating.", "Do not trick others out of their things.", "Never tell anybody your name, address or password." }
local APPEAL = PANEL.appeal or "If this is a mistake, write to us on the page of this game."
local REASONS = { { "Cheating", "Cheating" }, { "Mean", "Being mean" }, { "Spam", "Spamming" }, { "Blocking", "Blocking others" }, { "Scam", "Tricking others" }, { "Unfair", "Unfair member of the team" } }
local gone: { { id: number, name: string } } = {} -- the last few who left

local function wide(name: string): Frame
	order += 1
	local frame = Ui.new("Frame", { Name = name, LayoutOrder = order, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
	Ui.row(frame, 8).Wraps = true
	return frame
end

local function line(text: string)
	order += 1
	Ui.new("TextLabel", { Name = "Line", LayoutOrder = order, Text = text, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, body)
end

-- One of a few, in as many lines as it needs.
local function pick(frame: Frame, options: { { any } }, onPick: (any) -> ())
	local buttons = {}
	for i, option in options do
		buttons[i] = Ui.button({ text = option[2], name = `Pick{option[1]}`, kind = "quiet", height = 44, order = i }, frame, function()
			for j, other in buttons do
				Ui.paint(other, if i == j then "primary" else "quiet")
			end
			onPick(option[1])
		end)
	end
end

local function morePage()
	local me = Players.LocalPlayer
	if Place.role == "Story" then
		local frame = row("Leave the story", "Your last saved point stays")
		local leave: TextButton
		local sure = false
		leave = Ui.button({ text = "Back to Lobby", name = "ToLobby", order = 2, kind = "quiet" }, frame, function()
			if sure then
				Net.send("ToLobby")
				Menu.close()
			else -- it takes one more press: the others go on without you
				sure, leave.Text = true, "Yes, leave"
				Ui.paint(leave, "danger")
			end
		end)
	end
	local decision = me:GetAttribute("TeamDecision")
	if decision then
		local frame = row("Was the team unfair to you?", "Only the owner sees this")
		Ui.button({ text = "Tell the owner", order = 2, kind = "quiet" }, frame, function()
			Net.send("Report", 0, "Unfair")
		end)
	end
	row("Report a player", "Choose who, and why")
	local people: { { any } } = {}
	for _, other in Players:GetPlayers() do
		if other ~= me then
			table.insert(people, { other.UserId, other.DisplayName })
		end
	end
	for _, other in gone do
		if not Players:GetPlayerByUserId(other.id) then
			table.insert(people, { other.id, `{other.name} (left)` })
		end
	end
	if #people == 0 then
		line("Nobody else is here.")
	else
		local who: number?, why: string? = nil, nil
		local send: TextButton
		local function ready()
			Ui.paint(send, if who and why then "danger" else "quiet")
		end
		pick(wide("Who"), people, function(id)
			who = id
			ready()
		end)
		pick(wide("Why"), REASONS, function(reason)
			why = reason
			ready()
		end)
		send = Ui.button({ text = "Send the report", name = "SendReport", kind = "quiet" }, wide("Send"), function()
			if who and why then
				Net.send("Report", who, why)
				draw("More")
			end
		end)
		line("For bad words, also use Report in the Roblox menu.")
	end
	local frame = row("Gift code")
	local box = Ui.new("TextBox", { Name = "Code", LayoutOrder = 2, Size = UDim2.fromOffset(190, 46), BackgroundColor3 = color.buttonQuiet, PlaceholderText = "Your code", PlaceholderColor3 = color.textMuted, ClearTextOnFocus = false }, frame)
	Ui.corner(box, Ui.theme.corner.button)
	Ui.button({ text = "Use", name = "UseCode", order = 3 }, frame, function()
		local code = string.gsub(box.Text, "%s", "")
		if code ~= "" then
			Net.send("RedeemCode", string.sub(code, 1, 20))
			box.Text = ""
		end
	end)
	row("Rules")
	for i, text in RULES do
		line(`{i}. {text}`)
	end
	line(APPEAL)
end

local pages: { [string]: () -> () } = {
	More = morePage,
	Graphics = function()
		local frame = row("Quality", `Best for this device: {Graphics.recommended()}`)
		Ui.choice(SettingsSpec.QUALITIES, Graphics.quality(), frame, function(value)
			Settings.set("Quality", value)
		end).LayoutOrder = 2
		row("Same game in all three", "Only decoration, shadows and sparkles change")
	end,
	Sound = function()
		volume("Music", "Music")
		volume("Effects", "Effects")
		volume("World sounds", "Ambience")
		if next((Config :: any).lines or {}) then
			volume("Voices", "Voice")
		end
		volume("Sudden scares", "Scares")
	end,
	HUD = function()
		local frame = row("Style")
		Ui.choice(SettingsSpec.HUD_STYLES, Settings.get("HudStyle"), frame, function(value)
			Settings.set("HudStyle", value)
		end).LayoutOrder = 2
		steps("Size", "HudScale", 0.8, 1.3, 0.1, percent)
		steps("Background", "HudOpacity", 0.3, 1, 0.1, percent)
		switch("Missions", "ShowMissions")
		switch("Keys", "ShowKeys")
		switch("Numbers", "ShowNumbers")
		switch("Small map", "ShowMap")
		switch("Player names", "ShowNames")
	end,
	Controls = controlsPage,
	Comfort = function()
		if #Language.options > 1 then
			local languages = row("Language", "Words on the screen")
			Ui.choice(Language.options, Language.now(), languages, function(value)
				Settings.set("Language", value)
			end).LayoutOrder = 2
			for _, setting in { "VoiceLanguage", "SubtitleLanguage" } do
				local choices = table.clone(Language.options)
				table.insert(choices, 1, "Follow interface")
				local saved = Settings.get(setting)
				local label = if setting == "VoiceLanguage" then "Voice language" else "Subtitle language"
				Ui.choice(choices, if saved == "" then choices[1] else saved, row(label), function(value)
					Settings.set(setting, if value == choices[1] then "" else value)
				end).LayoutOrder = 2
			end
		end
		local frame = row("Sudden scares", "Same story in all three")
		Ui.choice(SettingsSpec.SCARES, Settings.get("JumpScares"), frame, function(value)
			Settings.set("JumpScares", value)
		end).LayoutOrder = 2
		switch("Story Mode", "StoryMode", "A gentler threat for your whole group. Same story, same endings")
		switch("Captions", "Captions", "Words for speech and important sounds")
		steps("Brightness", "Brightness", 0, 10, 1, tostring)
		steps("Camera shake", "CameraShake", 0, 1, 0.25, percent)
		switch("Walking bob", "HeadBob")
		steps("Field of view", "FieldOfView", 60, 90, 5, tostring)
		switch("Less flashing", "LessFlashing")
		switch("Vibration", "Vibration")
		if Settings.device == "PC" then
			steps("Mouse speed", "CameraSpeed", 0.4, 2, 0.2, percent)
		end
		row("More in the Roblox menu", "Text size, less motion, and stick speed")
	end,
}

function draw(name: string)
	tab = name
	order = 0
	for _, item in body:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
	body.CanvasPosition = Vector2.zero
	for other, button in tabButtons do
		Ui.paint(button, if other == name then "primary" else "quiet")
	end
	pages[name]()
	if Controls.device() == "Gamepad" and panel.Visible then
		GuiService.SelectedObject = tabButtons[name]
	end
end

---------------------------------------------------------------- open and close

function Menu.isOpen(): boolean
	return panel.Visible or wheel.Visible
end

local function changed(first: GuiObject?)
	local open = Menu.isOpen()
	Controls.setMenuOpen(open)
	GuiService.SelectedObject = if open and Controls.device() == "Gamepad" then first else nil
end

function Menu.close()
	if stopCapture then
		stopCapture()
	end
	panel.Visible, wheel.Visible = false, false
	changed(nil)
end

function Menu.open(name: string?)
	wheel.Visible, panel.Visible = false, true
	draw(name or tab)
	changed(tabButtons[tab])
end

function Menu.toggle()
	if panel.Visible then
		Menu.close()
	else
		Menu.open()
	end
end

function Menu.toggleGestures()
	local show = not wheel.Visible
	Menu.close()
	wheel.Visible = show
	changed(wheel:FindFirstChildWhichIsA("GuiButton"))
end

local function fit()
	local scale = Ui.scale()
	local area = gui.AbsoluteSize / scale
	panelScale.Scale, wheelScale.Scale = scale, scale
	panel.Size = UDim2.fromOffset(math.min(680, area.X - 24), math.min(480, area.Y - 16))
end

local extra: TextButton? = nil
-- One more button on top of the settings, or none. The owner panel uses it, so a gamepad finds the panel too.
function Menu.setExtra(text: string?, onPress: (() -> ())?)
	if extra then
		extra:Destroy()
		extra = nil
	end
	if text then
		local button = Ui.button({ text = text, name = "Extra", height = 44 }, panel, onPress)
		button.AnchorPoint, button.Position = Vector2.new(1, 0), UDim2.new(1, -160, 0, 12)
		extra = button
	end
end

function Menu.start()
	closeButton = Ui.button({ text = "×", name = "Close", width = 48, kind = "danger" }, panel, Menu.close)
	closeButton.AnchorPoint, closeButton.Position, closeButton.TextSize = Vector2.new(1, 0), UDim2.new(1, -12, 0, 10), 28
	closeButton.Modal = true -- frees the mouse, which first person keeps in the middle
	local reset = Ui.button({ text = "Reset", kind = "quiet", height = 44 }, panel, function()
		Settings.reset()
		draw(tab)
	end)
	reset.AnchorPoint, reset.Position = Vector2.new(1, 0), UDim2.new(1, -70, 0, 12)
	for i, name in TABS do
		tabButtons[name] = Ui.button({ text = name, name = name, height = 44, order = i }, tabs, function()
			draw(name)
		end)
	end
	local names: { string } = {}
	for name in Poses.list do
		table.insert(names, name)
	end
	table.sort(names)
	for i, name in names do
		local pose = Poses.list[name]
		Ui.button({ text = `{pose.icon} {pose.label}`, name = name, kind = "quiet", width = 104, height = 64, order = i }, wheel, function()
			Menu.close()
			Gestures.play(name)
		end).Modal = true
	end

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Ui.onScreen(fit)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Controls.on("Settings", Menu.toggle)
	Controls.on("Gestures", Menu.toggleGestures)
	Controls.back:Connect(function()
		if Menu.isOpen() then -- something else may be open instead, like the owner panel
			Menu.close()
		end
	end)
	Players.PlayerRemoving:Connect(function(other)
		table.insert(gone, 1, { id = other.UserId, name = other.DisplayName })
		gone[6] = nil
	end)
	Hud.menuButton().Activated:Connect(Menu.toggle)
	Controls.deviceChanged:Connect(function(device)
		if panel.Visible then
			draw(tab) -- other keys, other pictures
		end
		if Menu.isOpen() then
			GuiService.SelectedObject = if device == "Gamepad" then (if panel.Visible then tabButtons[tab] else wheel:FindFirstChildWhichIsA("GuiButton")) else nil
		end
	end)
	title.Text = "Settings"
end

return Menu
