--!strict
-- The window of the owner panel. The server puts this into the PlayerGui of the team only, and takes it away again. Nothing in
-- here decides anything: every press is a question to the server.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local gui = script.Parent :: any
local kit = ReplicatedStorage:WaitForChild("Client"):WaitForChild("Kit")
local Controls = (require :: any)(kit:WaitForChild("Controls"))
local Hud = (require :: any)(kit:WaitForChild("Hud"))
local Menu = (require :: any)(kit:WaitForChild("Menu"))
local Ui = (require :: any)(kit:WaitForChild("Ui"))
local Draw = (require :: any)(gui:WaitForChild("Draw"))
local Tools = (require :: any)(gui:WaitForChild("Tools"))
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Panel") :: RemoteEvent

local color, font = Ui.theme.color, Ui.theme.font
local PATIENCE = 25 -- seconds until a question counts as lost

---------------------------------------------------------------- the frame

local panel = Ui.new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color.panel, Visible = false, Active = true, SelectionGroup = true }, gui)
Ui.corner(panel, Ui.theme.corner.panel)
Ui.new("UIStroke", { Thickness = 3, Color = color.coin }, panel)
for _, side in { "Up", "Down", "Left", "Right" } do
	panel[`SelectionBehavior{side}`] = Enum.SelectionBehavior.Stop
end
local panelScale = Ui.new("UIScale", {}, panel)
local back = Ui.button({ text = "<", name = "Back", width = 48, kind = "quiet" }, panel)
back.Position, back.TextSize = UDim2.fromOffset(12, 10), 28
local title = Ui.new("TextLabel", { Name = "Title", Text = "", TextSize = 24, FontFace = font.title, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, panel)
local again = Ui.button({ text = "Refresh", name = "Refresh", width = 96, kind = "quiet" }, panel)
again.AnchorPoint, again.Position = Vector2.new(1, 0), UDim2.new(1, -68, 0, 10)
local close = Ui.button({ text = "×", name = "Close", width = 48, kind = "danger" }, panel)
close.AnchorPoint, close.Position, close.TextSize = Vector2.new(1, 0), UDim2.new(1, -12, 0, 10), 28

local function scroll(name: string): ScrollingFrame
	return Ui.new("ScrollingFrame", { Name = name, Selectable = false, BackgroundTransparency = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = color.textMuted, CanvasSize = UDim2.new() }, panel)
end
local tabs = scroll("Tabs")
Ui.pad(tabs, 3, 3)
local tabList = Ui.row(tabs, 6, true)
local body = scroll("Body")
body.AutomaticCanvasSize, body.ScrollingDirection = Enum.AutomaticSize.Y, Enum.ScrollingDirection.Y
Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }, body)
Ui.row(body, 10, true)
local status = Ui.new("TextLabel", { Name = "Status", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 0, TextWrapped = true, Visible = false, ZIndex = 5, FontFace = font.title, TextColor3 = color.buttonPrimaryText }, panel)
Ui.corner(status, Ui.theme.corner.button)
Ui.pad(status, 14, 8)
local statusWidth = Ui.new("UISizeConstraint", {}, status)

local shade = Ui.new("TextButton", { Name = "Dialog", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Visible = false, ZIndex = 10 }, panel)
Ui.corner(shade, Ui.theme.corner.panel)
local card = Ui.new("ScrollingFrame", {
	Name = "Card", Selectable = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color.panel, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	ScrollBarThickness = 6, ScrollBarImageColor3 = color.textMuted, SelectionGroup = true,
}, shade)
Ui.corner(card, Ui.theme.corner.panel)
Ui.new("UIStroke", { Thickness = 2, Color = color.textMuted }, card)
Ui.pad(card, 18, 16)
local cardList = Ui.row(card, 12, true)
for _, side in { "Up", "Down", "Left", "Right" } do
	card[`SelectionBehavior{side}`] = Enum.SelectionBehavior.Stop
end

local wide = true
local page: { name: string, arg: any }? = nil
local shown: any = nil -- what the server answered last
local tabNames: { string } = {}
local asked = 0 -- which page question is the newest

---------------------------------------------------------------- questions to the server

local pending: { [string]: (boolean, string, any, any) -> () } = {}
remote.OnClientEvent:Connect(function(once: string, ok: boolean, text: string, payload: any, names: any)
	if pending[once] then
		local answer = pending[once]
		pending[once] = nil
		answer(ok, text, payload, names)
	end
end)

local function ask(kind: string, name: string, args: { [string]: any }, answer: (boolean, string, any, any) -> ())
	local once = HttpService:GenerateGUID(false)
	pending[once] = answer
	remote:FireServer(kind, name, args, once)
	task.delay(PATIENCE, function()
		if pending[once] then
			pending[once] = nil
			answer(false, "No answer. Look at the page again before you repeat it", nil, nil)
		end
	end)
end

local sayCount = 0
local function say(text: string, good: boolean)
	if text == "" then
		return
	elseif not panel.Visible then
		Hud.say(text, if good then "good" else "bad")
		return
	end
	sayCount += 1
	local mine = sayCount
	status.Text = (if good then "✓ " else "! ") .. text
	status.BackgroundColor3 = if good then color.success else color.danger
	status.Visible = true
	task.delay(2.5 + #text * 0.05, function()
		if sayCount == mine then
			status.Visible = false
		end
	end)
end

---------------------------------------------------------------- dialogs

local function choose(item: GuiObject?)
	if Controls.device() == "Gamepad" and panel.Visible then
		GuiService.SelectedObject = item
	end
end

local function firstButton(where: Instance): GuiObject?
	local best: GuiObject? = nil
	for _, item in where:GetDescendants() do
		if (item:IsA("TextButton") or item:IsA("TextBox")) and item.Selectable then
			local higher = best == nil or item.AbsolutePosition.Y < best.AbsolutePosition.Y - 2 or (math.abs(item.AbsolutePosition.Y - best.AbsolutePosition.Y) <= 2 and item.AbsolutePosition.X < best.AbsolutePosition.X)
			best = if higher then item else best
		end
	end
	return best
end

local function clear(where: Instance)
	for _, item in where:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
end

local function fitCard()
	local area = panel.AbsoluteSize / panelScale.Scale
	card.Size = UDim2.fromOffset(math.min(480, area.X - 24), math.min(cardList.AbsoluteContentSize.Y / panelScale.Scale + 34, area.Y - 24))
end
cardList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitCard)

local hadChosen: GuiObject? = nil
local closeUnder: (() -> ())? = nil -- goes back to the dialog under this one
local function closeDialog()
	local under = closeUnder
	closeUnder = nil
	if under then
		under()
		return
	end
	shade.Visible = false
	clear(card)
	choose(if hadChosen and hadChosen:IsDescendantOf(panel) then hadChosen else firstButton(body))
end

local function openDialog(): ()
	if not shade.Visible then
		hadChosen = GuiService.SelectedObject
	end
	clear(card)
	card.CanvasPosition = Vector2.zero
	shade.Visible = true
end

local function dialogButtons(words: string, kind: string, onYes: () -> ())
	local holder = Ui.new("Frame", { Name = "Answers", LayoutOrder = 9000, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, card)
	Ui.row(holder, 10).Wraps = true
	local no = Ui.button({ text = "Cancel", kind = "quiet", order = 1 }, holder, closeDialog)
	Ui.button({ text = words, name = "Yes", kind = kind, order = 2 }, holder, onYes)
	task.defer(function()
		fitCard()
		choose(firstButton(card) or no)
	end)
end

local press: (any, { [string]: any }?) -> ()
local closePanel: () -> ()

-- A question with fields, a warning, or both.
local function dialog(button: any, args: { [string]: any })
	openDialog()
	Draw.text(card, { Text = button.text, FontFace = font.title, TextSize = 22, LayoutOrder = 1 })
	local read = Draw.fields(card, button.fields or {}, 10)
	if button.confirm then
		Draw.text(card, { Text = button.confirm, LayoutOrder = 1000 })
	end
	dialogButtons(button.text, if button.kind == "danger" then "danger" else "primary", function()
		for key, value in read() do
			args[key] = value
		end
		closeDialog()
		press({ act = button.act }, args)
	end)
end

-- One of many. Opens on top of a form in a dialog too, without losing it.
Draw.list = function(label: string, options: { { any } }, onPick: (any) -> ())
	local inside = shade.Visible
	local kept: { GuiObject } = {}
	if inside then
		for _, item in card:GetChildren() do
			if item:IsA("GuiObject") and item.Visible then
				item.Visible = false
				table.insert(kept, item)
			end
		end
	else
		openDialog()
	end
	local holder = Ui.new("Frame", { Name = "List", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, card)
	Ui.row(holder, 6, true)
	local function finish()
		closeUnder = nil
		if inside then
			holder:Destroy()
			for _, item in kept do
				item.Visible = true
			end
			choose(firstButton(card))
		else
			closeDialog()
		end
	end
	closeUnder = if inside then finish else nil
	Draw.text(holder, { Text = label, FontFace = font.title, TextSize = 22, LayoutOrder = 0 })
	for i, option in options do
		local button = Ui.button({ text = option[2], name = `Option{option[1]}`, kind = "quiet", height = 44, order = i }, holder, function()
			onPick(option[1])
			finish()
		end)
		button.AutomaticSize, button.Size = Enum.AutomaticSize.None, UDim2.new(1, 0, 0, 44)
	end
	task.defer(function()
		choose(firstButton(holder))
	end)
end

---------------------------------------------------------------- pages

local open: (string, any, boolean?) -> ()

local function drawTabs()
	clear(tabs)
	local now = if page then page.name else ""
	for i, name in tabNames do
		local here = now == name or (shown and shown.back == name)
		local button = Ui.button({ text = name, name = name, kind = if here then "primary" else "quiet", height = 44, order = i }, tabs, function()
			open(name, nil)
		end)
		if wide then
			button.AutomaticSize, button.Size = Enum.AutomaticSize.None, UDim2.new(1, -4, 0, 44)
		end
	end
end

local function draw(keepPlace: boolean)
	local place = body.CanvasPosition
	clear(body)
	title.Text = shown.title
	back.Visible = shown.back ~= nil
	title.Position, title.Size = UDim2.fromOffset(if shown.back then 70 else 20, 10), UDim2.new(1, if shown.back then -248 else -198, 0, 48)
	Draw.page(body, shown, wide)
	drawTabs()
	body.CanvasPosition = if keepPlace then place else Vector2.zero
	if keepPlace then
		task.defer(function() -- the new height is known a moment later
			body.CanvasPosition = place
		end)
	end
end

-- quiet: the same page again, after something happened.
function open(name: string, arg: any, quiet: boolean?)
	asked += 1
	local mine = asked
	local before = GuiService.SelectedObject
	local inTabs = before ~= nil and before:IsDescendantOf(tabs)
	task.delay(0.35, function()
		if asked == mine and not quiet and pending then
			title.Text = "Loading…"
		end
	end)
	ask("Open", name, { arg = arg }, function(ok, text, drawn, names)
		if asked ~= mine then
			return
		end
		asked += 1 -- so "Loading" does not come any more
		if not ok then
			say(text, false)
			title.Text = if shown then shown.title else ""
			return
		end
		page = { name = name, arg = arg }
		shown, tabNames = drawn, names or tabNames
		draw(quiet == true)
		if not shade.Visible then
			task.defer(function()
				choose(if inTabs then tabs:FindFirstChild(name) :: GuiObject? else firstButton(body) or firstButton(tabs))
			end)
		end
	end)
end

local function reload()
	if page then
		open(page.name, page.arg, true)
	end
end

local waiting = false
function press(button: any, args: { [string]: any }?)
	local all: { [string]: any } = table.clone(button.args or {})
	for key, value in args or {} do
		all[key] = value
	end
	if button.tool then
		closePanel()
		Tools.run(button)
	elseif button.open then
		open(button.open, button.arg)
	elseif button.fields or button.confirm then
		dialog(button, all)
	elseif button.act and not waiting then
		waiting = true
		ask("Act", button.act, all, function(ok, text, extra)
			waiting = false
			say(text, ok)
			if not ok then
				return
			elseif extra and extra.confirm then
				dialog({ text = "Send", act = extra.confirm.act, confirm = extra.confirm.text }, extra.confirm.args)
			elseif extra and extra.open then
				open(extra.open, extra.arg)
			elseif extra and extra.tool then
				closePanel()
				Tools.run(extra)
			else
				reload()
			end
		end)
	end
end
Draw.press = press
Tools.act = function(name: string, args: { [string]: any })
	ask("Act", name, args, function() end)
end

---------------------------------------------------------------- open and close

local function fit()
	local scale = Ui.scale()
	local area = gui.AbsoluteSize / scale
	panelScale.Scale = scale
	local size = Vector2.new(math.min(960, area.X - 20), math.min(620, area.Y - 12))
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	statusWidth.MaxSize = Vector2.new(size.X - 24, math.huge)
	local now = size.X >= 620
	tabs.Position = if now then UDim2.fromOffset(12, 66) else UDim2.fromOffset(12, 64)
	tabs.Size = if now then UDim2.new(0, 156, 1, -78) else UDim2.new(1, -24, 0, 52)
	tabs.AutomaticCanvasSize = if now then Enum.AutomaticSize.Y else Enum.AutomaticSize.X
	tabs.ScrollingDirection = if now then Enum.ScrollingDirection.Y else Enum.ScrollingDirection.X
	tabs.ScrollBarThickness = if now then 4 else 0
	tabList.FillDirection = if now then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
	body.Position = if now then UDim2.fromOffset(180, 66) else UDim2.fromOffset(12, 122)
	body.Size = if now then UDim2.new(1, -190, 1, -78) else UDim2.new(1, -20, 1, -132)
	fitCard()
	if now ~= wide then
		wide = now
		if shown then
			draw(false)
		end
	end
end

function closePanel()
	closeUnder = nil
	shade.Visible = false
	panel.Visible = false
	Controls.setMenuOpen(false)
	GuiService.SelectedObject = nil
end

local function openPanel()
	Tools.stop()
	Menu.close()
	panel.Visible = true
	Controls.setMenuOpen(true, "")
	open(if page then page.name else "Dashboard", if page then page.arg else nil)
end

local function goBack()
	if shade.Visible then
		closeDialog()
	elseif shown and shown.back then
		open(shown.back, shown.backArg)
	else
		closePanel()
	end
end

remote.OnClientEvent:Connect(function(once: string, _: boolean, text: string)
	if once == "Push" then
		say(text, false)
		if panel.Visible and not shade.Visible and not UserInputService:GetFocusedTextBox() then
			reload()
		end
	end
end)
close.Activated:Connect(closePanel)
again.Activated:Connect(reload)
back.Activated:Connect(goBack)
Controls.back:Connect(function()
	if panel.Visible then
		goBack()
	end
end)
Controls.deviceChanged:Connect(function()
	if panel.Visible then
		GuiService.SelectedObject = nil
		choose(firstButton(if shade.Visible then card else body))
	end
end)
Menu.setExtra("Panel", openPanel)

---------------------------------------------------------------- the small button beside the coins

local star = Ui.button({ text = "★", name = "OpenPanel", width = 48, height = 44, kind = "quiet" }, gui, function()
	if panel.Visible then
		closePanel()
	else
		openPanel()
	end
end)
star.AnchorPoint, star.TextSize, star.TextColor3 = Vector2.new(1, 0.5), 24, color.coin
star.ZIndex, star.Selectable = 0, false
local corner: Frame = Hud.corner()
local menuOpen = false -- the star is in front of every menu, so it goes away while one is open
local function placeStar()
	local bar = corner:FindFirstAncestorWhichIsA("ScreenGui")
	local size, at = corner.AbsoluteSize, corner.AbsolutePosition - gui.AbsolutePosition
	star.Visible = bar ~= nil and bar.Enabled and size.X > 0 and not menuOpen
	local scale = math.clamp(size.Y / 44, 0.7, 1.4)
	-- On an upright phone the buttons of Roblox reach up to the coins and take every tap there. The star goes below then.
	local room = at.X + gui.AbsolutePosition.X - 8 - 48 * scale >= GuiService.TopbarInset.Min.X
	star.Position = if room then UDim2.fromOffset(at.X - 8, at.Y + size.Y / 2) else UDim2.fromOffset(at.X + size.X, at.Y + size.Y * 1.5 + 10)
	local face = star:FindFirstChild("Press") :: UIScale
	face.Scale = scale
end
corner:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeStar)
corner:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeStar)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeStar)
local cornerGui = corner:FindFirstAncestorWhichIsA("ScreenGui")
if cornerGui then
	cornerGui:GetPropertyChangedSignal("Enabled"):Connect(placeStar)
end

Controls.menuChanged:Connect(function(on: boolean)
	menuOpen = on
	placeStar()
end)

Ui.onScreen(fit)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
placeStar()
