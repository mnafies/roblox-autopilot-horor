--!strict
-- What the player sees while playing. Quiet by default: goal on top, coins on the right, missions on the left, and the middle
-- always free. The style (Simple, Normal, Detailed) and the switches in the settings decide what is there.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Audio = require("./Audio")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Controls = require("./Controls")
local Data = require("./Data")
local Settings = require("./Settings")
local TouchPlaces = require(ReplicatedStorage.Shared.Kit.TouchPlaces)
local Ui = require("./Ui")

local color = Ui.theme.color
local player = Players.LocalPlayer

local Hud = {}

-- The coins sit in the bar next to Roblox's own buttons; everything else stays below it and away from notches.
local bar = Ui.screen("KitBar", 10, Enum.ScreenInsets.TopbarSafeInsets)
local gui = Ui.screen("KitHud", 10, Enum.ScreenInsets.CoreUISafeInsets)
gui.Enabled, bar.Enabled = false, false

local groups: { { frame: GuiObject, scale: UIScale } } = {}
local backs: { GuiObject } = {}

-- A group of information in one corner. It grows from its anchor when the player makes the HUD bigger.
local function group(name: string, anchor: Vector2, position: UDim2, vertical: boolean?, parent: Instance?): Frame
	local frame = Ui.new("Frame", { Name = name, AnchorPoint = anchor, Position = position, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, parent or gui)
	local list = Ui.row(frame, 8, vertical)
	list.HorizontalAlignment = if anchor.X == 0 then Enum.HorizontalAlignment.Left elseif anchor.X == 1 then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Center
	table.insert(groups, { frame = frame, scale = Ui.new("UIScale", {}, frame) })
	return frame
end

local function pill(name: string, parent: Instance, height: number): Frame
	local frame = Ui.new("Frame", { Name = name, BackgroundColor3 = color.panel, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, height) }, parent)
	Ui.corner(frame, Ui.theme.corner.button)
	Ui.pad(frame, 14, 0)
	Ui.row(frame, 8)
	table.insert(backs, frame)
	return frame
end

local function words(name: string, parent: Instance, order: number, bold: boolean?): TextLabel
	return Ui.new("TextLabel", {
		Name = name, LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0),
		FontFace = if bold then Ui.theme.font.title else Ui.theme.font.body, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
end

---------------------------------------------------------------- top: goal, time, messages

local top = group("Top", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), true)
local goal = pill("Goal", top, 40)
goal.LayoutOrder, goal.Visible = 1, false
local goalText = words("Words", goal, 1, true)
local goalTime = words("Time", goal, 2, true)
goalTime.AutomaticSize, goalTime.Size, goalTime.TextXAlignment = Enum.AutomaticSize.None, UDim2.new(0, 56, 1, 0), Enum.TextXAlignment.Right -- a fixed width: digits must not push the rest around

function Hud.goal(text: string)
	goalText.Text = text
	goal.Visible = text ~= ""
end

local endsAt: number? = nil
-- Counts down to a moment of workspace:GetServerTimeNow(). nil takes the clock away.
function Hud.clock(moment: number?)
	endsAt = moment
	goalTime.Visible = moment ~= nil
end
Hud.clock(nil)
task.spawn(function()
	while true do
		local moment = endsAt
		if moment then
			local left = math.max(0, math.ceil(moment - workspace:GetServerTimeNow()))
			goalTime.Text = string.format("%d:%02d", left // 60, left % 60)
		end
		task.wait(0.2)
	end
end)

type Message = { text: string, kind: string, urgent: boolean, yes: string?, answer: ((boolean) -> ())? }
local queue: { Message } = {}
local showing = false
local toast = pill("Message", top, 44)
toast.LayoutOrder, toast.Visible = 2, false
local toastIcon = words("Icon", toast, 1, true)
toastIcon.AutomaticSize, toastIcon.Size = Enum.AutomaticSize.XY, UDim2.fromOffset(0, 0) -- never a share of the height: the message grows with what is in it, and the two would push each other down the whole screen
local toastText = words("Words", toast, 2)
toastText.AutomaticSize, toastText.Size, toastText.TextWrapped = Enum.AutomaticSize.XY, UDim2.fromOffset(0, 0), true -- a long message gets more lines instead of leaving the screen
local toastWidth = Ui.new("UISizeConstraint", {}, toastText)
Ui.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, toastText)
toast.AutomaticSize = Enum.AutomaticSize.XY
local toastYes = Ui.button({ text = "Yes", name = "Yes", order = 3, height = 44 }, toast)
toastYes.Modal = true -- frees the mouse, which first person keeps in the middle
local toastNo = Ui.button({ text = "No", name = "No", order = 4, height = 44, kind = "quiet" }, toast)

local function nextMessage()
	if showing or #queue == 0 then
		return
	end
	showing = true
	local message = table.remove(queue, 1) :: Message
	toastText.Text = message.text
	toastIcon.Text = if message.kind == "good" then "✓" elseif message.kind == "bad" then "!" elseif message.kind == "news" then "★" else "•"
	toastIcon.TextColor3 = if message.kind == "good" then color.success elseif message.kind == "bad" then color.danger elseif message.kind == "news" then color.coin else color.buttonPrimary
	toastYes.Visible, toastNo.Visible = message.yes ~= nil, message.yes ~= nil
	toastYes.Text = message.yes or ""
	toast.Size = UDim2.fromOffset(0, if message.yes then 56 else 44)
	toast.Visible = true
	local answer: boolean? = nil
	local a = toastYes.Activated:Connect(function()
		answer = true
	end)
	local b = toastNo.Activated:Connect(function()
		answer = false
	end)
	local since, long = os.clock(), if message.yes then 12 else 1.6 + #message.text * 0.05
	while answer == nil and os.clock() - since < long do
		task.wait(0.1)
	end
	a:Disconnect()
	b:Disconnect()
	toast.Visible = false
	if message.answer then
		message.answer(answer == true)
	end
	task.wait(0.15)
	showing = false
	nextMessage()
end

local function push(message: Message)
	if message.urgent then
		table.insert(queue, 1, message)
	else
		table.insert(queue, message)
	end
	task.spawn(nextMessage)
end

-- Messages wait for each other. Urgent ones go first. kind: "good", "bad", "news", or nothing.
function Hud.say(text: string, kind: string?, urgent: boolean?)
	push({ text = text, kind = kind or "", urgent = urgent == true })
end

-- A question that goes away by itself, which counts as no.
function Hud.ask(text: string, yes: string, answer: (boolean) -> ())
	push({ text = text, kind = "", urgent = false, yes = yes, answer = answer })
end

---------------------------------------------------------------- top: events

export type Chip = { label: string, startsAt: number, endsAt: number, count: number?, goal: number? } -- times of os.time()
local chips = Ui.new("Frame", { Name = "Events", LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1 }, top)
Ui.row(chips, 6)
local chipList: { Chip } = {}
local chipLabels: { { frame: Frame, label: TextLabel } } = {}
for i = 1, 3 do
	local frame = pill(`Event{i}`, chips, 30)
	frame.LayoutOrder, frame.Visible = i, false
	local label = words("Words", frame, 1, true)
	label.TextSize = 15
	chipLabels[i] = { frame = frame, label = label }
end

local function showChips()
	local now = workspace:GetServerTimeNow()
	for i, item in chipLabels do
		local chip = chipList[i]
		local left = if chip then math.max(0, math.ceil((if chip.startsAt > now then chip.startsAt else chip.endsAt) - now)) else 0
		item.frame.Visible = chip ~= nil and left > 0
		if chip then
			local clock = string.format("%d:%02d", left // 60, left % 60)
			local text = if chip.startsAt > now then `{chip.label} in {clock}` elseif chip.goal then `{chip.label} {chip.count}/{chip.goal}, {clock}` else `{chip.label} {clock}`
			if item.label.Text ~= text then
				item.label.Text = text
			end
		end
	end
end

-- Events that are on or start soon, at most three, each with its own clock.
function Hud.events(list: { Chip })
	chipList = list
	showChips()
end
task.spawn(function()
	while true do
		task.wait(0.25)
		showChips()
	end
end)

---------------------------------------------------------------- right: coins and the menu button

local right = group("Right", Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), false, bar)
local coins = pill("Coins", right, 40)
coins.LayoutOrder = 1
local function onlyOutside() -- nothing about money inside the story
	coins.Visible = workspace:GetAttribute("KitStory") ~= true
end
workspace:GetAttributeChangedSignal("KitStory"):Connect(onlyOutside)
onlyOutside()
Ui.icon("Coin", "●", 28, color.coin, coins)
local coinText = words("Amount", coins, 2, true)
local shownCoins = -1

function Hud.short(value: number): string
	if value >= 1e6 then
		return string.format("%.1fM", math.floor(value / 1e5) / 10)
	elseif value >= 1e4 then
		return string.format("%.1fK", math.floor(value / 100) / 10)
	end
	return tostring(value)
end

local function showCoins(value: number, exact: boolean)
	local text = if exact then tostring(value) else Hud.short(value)
	if coinText.Text ~= text then
		coinText.Text = text
	end
	if shownCoins >= 0 and value > shownCoins and not Settings.calm() then
		local pop = coins:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", {}, coins)
		pop.Scale = 1.12
		TweenService:Create(pop, TweenInfo.new(0.25), { Scale = 1 }):Play()
	end
	shownCoins = value
end

local menuButton = Ui.button({ name = "Menu", width = 48, height = 44, kind = "quiet", order = 2 }, right)
Ui.icon("Settings", "⚙", 26, color.textMain, menuButton).Position = UDim2.new(0.5, -13, 0.5, -13)

---------------------------------------------------------------- left: missions

local MISSION = 210 -- wide
local left = group("Left", Vector2.new(0, 0.5), UDim2.new(0, 10, 0.42, 0), true)
local rows: { { frame: Frame, text: TextLabel, count: TextLabel, fill: Frame } } = {}
for i = 1, 3 do
	local frame = Ui.new("Frame", { Name = `Mission{i}`, LayoutOrder = i, Size = UDim2.fromOffset(MISSION, 42), BackgroundColor3 = color.panel, Visible = false }, left)
	Ui.corner(frame, Ui.theme.corner.button)
	table.insert(backs, frame)
	local text = Ui.new("TextLabel", { Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -74, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 16 }, frame)
	local count = Ui.new("TextLabel", { Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4), Size = UDim2.fromOffset(56, 24), TextXAlignment = Enum.TextXAlignment.Right, FontFace = Ui.theme.font.title, TextSize = 16 }, frame)
	local line = Ui.new("Frame", { Position = UDim2.new(0, 12, 1, -11), Size = UDim2.new(1, -24, 0, 5), BackgroundColor3 = color.buttonQuiet }, frame)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color.success }, line)
	Ui.corner(line, 3)
	Ui.corner(fill, 3)
	rows[i] = { frame = frame, text = text, count = count, fill = fill }
end

export type Mission = { text: string, now: number, goal: number }
local missions: { Mission } = {}
local apply: () -> ()

-- At most three. More belongs in a menu.
function Hud.missions(list: { Mission })
	missions = list
	apply()
end

---------------------------------------------------------------- bottom: health, and keys or touch buttons

local health = group("Health", Vector2.new(0, 1), UDim2.new(0, 12, 1, -12))
local healthBar = Ui.new("Frame", { Name = "Bar", Size = UDim2.fromOffset(200, 26), BackgroundColor3 = color.panel }, health)
table.insert(backs, healthBar)
Ui.corner(healthBar, 13)
local healthFill = Ui.new("Frame", { Name = "Fill", BackgroundColor3 = color.success, Size = UDim2.fromScale(1, 1) }, healthBar)
Ui.corner(healthFill, 13)
local healthText = Ui.new("TextLabel", { Size = UDim2.fromScale(1, 1), FontFace = Ui.theme.font.title, TextSize = 15, ZIndex = 2 }, healthBar)
local hurt = false

local keys = group("Keys", Vector2.new(1, 1), UDim2.new(1, -12, 1, -12), true)
local keyRows: { [string]: { frame: Frame, label: TextLabel } } = {}
for i, def in Config.actions do
	local frame = pill(def.name, keys, 38)
	frame.LayoutOrder = i
	Ui.key(Controls.action(def.name), 28, frame).LayoutOrder = 1
	keyRows[def.name] = { frame = frame, label = words("Label", frame, 2) }
	keyRows[def.name].label.Text = def.label
end

local touch = Ui.new("Frame", { Name = "Touch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
Hud.touchButtons = {} :: { [string]: TextButton }
Hud.touchLayer = touch
for _, def in Config.actions do
	if def.touch then
		local button = Ui.new("TextButton", { Name = def.name, AutoButtonColor = true, BackgroundColor3 = color.panel, AnchorPoint = Vector2.new(0.5, 0.5) }, touch)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, button)
		Ui.new("UIStroke", { Thickness = 2, Color = color.textMain, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		local icon = Ui.icon(def.name, def.icon, 30, color.textMain, button)
		icon.AnchorPoint, icon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		table.insert(backs, button)
		Hud.touchButtons[def.name] = button
		Controls.setTouchButton(def.name, button)
	end
end

-- Around the jump button of Roblox, where the thumb already is. The player's own places win.
function Hud.placeTouchButtons()
	local area = touch.AbsoluteSize
	if area.X < 1 then
		return
	end
	local small = math.min(area.X, area.Y) <= 500
	local hudScale, own = Settings.get("HudScale"), Settings.get("Touch")
	local names: { string }, sizes: { number } = {}, {}
	for _, def in Config.actions do
		if Hud.touchButtons[def.name] then
			table.insert(names, def.name)
			table.insert(sizes, math.max(48, (if small then 58 else 72) * hudScale * (if def.main then 1.25 else 1)))
		end
	end
	local spots = TouchPlaces.of(area.X, area.Y, sizes, (if small then 88 else 122) * math.max(1, hudScale), small, Settings.get("LeftHanded"))
	for i, name in names do
		local mine = own[name]
		local size = if mine then math.max(48, sizes[i] * mine.s) else sizes[i]
		local x, y = if mine then mine.x * area.X else spots[i].x, if mine then mine.y * area.Y else spots[i].y
		local half = size / 2 + 4
		Hud.touchButtons[name].Size = UDim2.fromOffset(size, size)
		Hud.touchButtons[name].Position = UDim2.fromOffset(math.clamp(x, half, math.max(half, area.X - half)), math.clamp(y, half, math.max(half, area.Y - half)))
	end
end

---------------------------------------------------------------- what is there

local cards: { GuiObject } = {} -- what is in TopMiddle
local slots: { [string]: { frame: GuiObject, styles: { [string]: boolean }?, switch: string? } } = {}

local function makeRoom()
	local widest = 0
	for _, card in cards do
		widest = math.max(widest, card.AbsoluteSize.X)
	end
	local scale = (left:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	left.Visible = widest < 2 or (gui.AbsoluteSize.X - widest) / 2 > MISSION * scale + 20
end

-- Room for the game's own group. where: "TopLeft" (a small map), "BottomMiddle" (tools and abilities), "TopMiddle" (under the
-- goal and the messages, for a card that comes and goes). On a narrow screen the missions step aside while such a card is there.
-- styles: the HUD styles it is shown in. switch: a setting like ShowMap that hides it.
function Hud.add(name: string, where: string, item: GuiObject, options: { styles: { string }?, switch: string? }?)
	local frame: GuiObject
	if where == "TopMiddle" then
		frame = Ui.new("Frame", { Name = name, LayoutOrder = 4, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, top)
		table.insert(cards, frame)
		frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(makeRoom)
	else
		frame = if where == "TopLeft" then group(name, Vector2.new(0, 0), UDim2.new(0, 10, 0, 8)) else group(name, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12))
	end
	item.Parent = frame
	local styles: { [string]: boolean }? = nil
	if options and options.styles then
		styles = {}
		for _, style in options.styles do
			(styles :: any)[style] = true
		end
	end
	slots[name] = { frame = frame, styles = styles, switch = options and options.switch }
	apply()
end

local hidden, open = false, false

function apply()
	local style, device = Settings.get("HudStyle"), Controls.device()
	local simple, detailed = style == "Simple", style == "Detailed"
	local isTouch = device == "Touch"
	gui.Enabled, bar.Enabled = open and not hidden, open and not hidden
	for i, row in rows do
		local mission = missions[i]
		row.frame.Visible = mission ~= nil and not simple and Settings.get("ShowMissions")
		if mission then
			row.text.Text = mission.text
			row.count.Text = `{Hud.short(mission.now)}/{Hud.short(mission.goal)}`
			row.count.Visible = Settings.get("ShowNumbers")
			row.fill.Size = UDim2.fromScale(math.clamp(mission.now / mission.goal, 0, 1), 1)
		end
	end
	for _, def in Config.actions do
		local row = keyRows[def.name]
		-- Normal shows the keys of this game's own actions. The ones for menus are in Controls, and in Detailed.
		local mainKey = def.name ~= "Settings" and def.name ~= "Photo" and def.name ~= "Gestures"
		row.frame.Visible = not isTouch and not simple and Settings.get("ShowKeys") and (detailed or mainKey)
	end
	touch.Visible = isTouch
	Hud.placeTouchButtons()
	health.Position = if isTouch then UDim2.new(0.5, -100, 0, 60) else UDim2.new(0, 12, 1, -12)
	health.AnchorPoint = if isTouch then Vector2.new(0, 0) else Vector2.new(0, 1)
	health.Visible = hurt or detailed
	healthText.Visible = detailed and Settings.get("ShowNumbers")
	for _, slot in slots do
		slot.frame.Visible = (not slot.styles or slot.styles[style] == true) and (not slot.switch or Settings.get(slot.switch) == true)
	end
	local scale, clear = Ui.scale() * Settings.get("HudScale"), 1 - Settings.get("HudOpacity")
	for _, item in groups do
		item.scale.Scale = scale
	end
	makeRoom()
	toastWidth.MaxSize = Vector2.new(math.clamp(gui.AbsoluteSize.X / scale - 90, 160, 520), math.huge)
	for _, back in backs do
		back.BackgroundTransparency = clear
	end
	-- The bar is only as high as Roblox's own buttons.
	local height = bar.AbsoluteSize.Y
	if height > 0 then
		(right:FindFirstChildOfClass("UIScale") :: UIScale).Scale = math.min(scale, height / 52)
	end
	if Data.view then
		showCoins(Data.view.coins, detailed and Settings.get("ShowNumbers"))
	end
	for _, other in Players:GetPlayers() do
		local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.NameDisplayDistance = if Settings.get("ShowNames") and not hidden then 100 else 0
		end
	end
end

-- For photos: everything away with one key.
function Hud.setHidden(value: boolean)
	hidden = value
	apply()
end

function Hud.isHidden(): boolean
	return hidden
end

function Hud.menuButton(): TextButton
	return menuButton
end

-- The coins and the menu button next to the buttons of Roblox. The owner panel puts its own button beside it.
function Hud.corner(): Frame
	return right
end

-- The loading screen opens it when the world can be seen.
function Hud.open()
	open = true
	apply()
end

local function followHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local function show()
		local part = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		hurt = part < 0.995 and part > 0
		healthFill.Size = UDim2.fromScale(math.max(part, 0.13), 1)
		healthFill.BackgroundColor3 = if part < 0.35 then color.danger else color.success
		healthText.Text = `{math.ceil(humanoid.Health)}/{math.ceil(humanoid.MaxHealth)}`
		health.Visible = hurt or Settings.get("HudStyle") == "Detailed"
	end
	humanoid.HealthChanged:Connect(show)
	show()
	apply()
end

function Hud.start()
	for _, kind in { Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
	end
	local place = player:WaitForChild("PlayerGui")
	gui.Parent, bar.Parent = place, place
	Settings.changed:Connect(apply)
	Data.changed:Connect(apply)
	Controls.deviceChanged:Connect(apply)
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	touch:GetPropertyChangedSignal("AbsoluteSize"):Connect(Hud.placeTouchButtons)
	Ui.onScreen(apply)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(apply)
	local function watch(other: Player)
		other.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			apply()
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, other in Players:GetPlayers() do
		watch(other)
	end
	player.CharacterAdded:Connect(followHealth)
	if player.Character then
		task.spawn(followHealth, player.Character)
	end
	Audio.play("Ready")
end

return Hud
