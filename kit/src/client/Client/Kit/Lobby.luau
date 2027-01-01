--!strict
-- The lobby on the screen: one big button that starts the story, and everything about playing together next to it. The world
-- stays in view. All of it works with a tap, a mouse, or a gamepad, and nobody ever has to type.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Comfort = require("./Story/Comfort")
local Controls = require("./Controls")
local Hud = require("./Hud")
local Menu = require("./Menu")
local Net = require("./Net")
local Social = require("./Social")
local Ui = require("./Ui")

local WORDS = {
	Full = "This group is full",
	Gone = "This group is not there any more",
	NoOpen = "No open groups yet. Yours is open now, so others can find you",
	Found = "You are in a group now",
	Left = "Your group went ahead. Press Rejoin to follow",
	Failed = "Couldn't start the story. Your progress is safe",
}
local GOOD = { Found = true, NoOpen = true }

local Lobby = {}
Lobby.view = nil :: any -- what the server said last

local color = Ui.theme.color
local told = 0 -- number of the last notice that was shown
local notice = ""
local pressed = 0 -- when the big button was pressed, until the server answers

local gui = Ui.screen("KitLobby", 60, Enum.ScreenInsets.CoreUISafeInsets)
local panel = Ui.new("Frame", { Name = "Panel", BackgroundColor3 = color.panel, Visible = false, Active = true }, gui)
Ui.corner(panel, Ui.theme.corner.panel)
local scale = Ui.new("UIScale", {}, panel)
local title = Ui.new("TextLabel", {
	Name = "Title", Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -84, 0, 48), TextSize = 22, TextWrapped = true, FontFace = Ui.theme.font.title, TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local body = Ui.new("ScrollingFrame", {
	Name = "Body", Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 60), ScrollBarThickness = 6, ScrollBarImageColor3 = color.textMuted,
	ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
}, panel)
Ui.pad(body, 3, 3) -- the edge of a button and the ring of a gamepad need room
local bodyRows = Ui.row(body, 12, true)
local foot = Ui.new("Frame", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -14), Size = UDim2.new(1, -32, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
Ui.row(foot, 8, true)
local line = Ui.new("TextLabel", { Name = "Line", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Visible = false }, foot)
local big: TextButton

local away = Ui.new("Frame", { Name = "Away", Size = UDim2.new(1, 0, 1, 200), Position = UDim2.fromOffset(0, -100), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.12, Visible = false, Active = true, ZIndex = 5 }, gui)
local awayRows = Ui.new("Frame", { Name = "Rows", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, away)
Ui.row(awayRows, 14, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
local awayScale = Ui.new("UIScale", {}, awayRows)
local awayTitle = Ui.new("TextLabel", { Name = "Title", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 30, FontFace = Ui.theme.font.title, TextColor3 = Color3.new(1, 1, 1) }, awayRows)
local awayLine = Ui.new("TextLabel", { Name = "Line", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 28), TextSize = 18, TextColor3 = Color3.fromRGB(210, 210, 210) }, awayRows)
local stay: TextButton

local function send(wish: string, value: number?)
	Net.send("Lobby", wish, value)
end

local function clock(moment: number, now: number): string
	local left = math.max(0, math.ceil(moment - now))
	return string.format("%d:%02d", left // 60, left % 60)
end

---------------------------------------------------------------- the parts of the panel

-- A part is only built again when what it shows has changed, so that a button never goes away under a thumb.
local made: { [string]: { key: string, frame: Frame } } = {}
local function part(name: string, order: number, data: any, build: (Frame, any) -> ())
	local key = if data == nil then "" else HttpService:JSONEncode(data)
	local old = made[name]
	if old and old.key == key then
		return
	end
	local chosen = GuiService.SelectedObject
	local again = if old and chosen and chosen:IsDescendantOf(old.frame) then chosen.Name else nil
	if old then
		old.frame:Destroy()
		made[name] = nil
	end
	if data ~= nil then
		local frame = Ui.new("Frame", { Name = name, LayoutOrder = order, Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, body)
		Ui.row(frame, 8, true)
		made[name] = { key = key, frame = frame }
		build(frame, data)
		local same = if again then frame:FindFirstChild(again, true) else nil
		if same then -- the stick stays where it was
			GuiService.SelectedObject = same :: GuiObject
		end
	end
end

local function words(text: string, order: number, parent: Instance, muted: boolean?): TextLabel
	return Ui.new("TextLabel", {
		Name = "Words", LayoutOrder = order, Text = text, TextSize = if muted then 16 else 18, TextColor3 = if muted then color.textMuted else color.textMain, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, parent)
end

local function across(order: number, parent: Instance): Frame
	local frame = Ui.new("Frame", { Name = "Across", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
	Ui.row(frame, 10).Wraps = true
	return frame
end

local offerLine: TextLabel? = nil
local function offer(frame: Frame, data: any)
	offerLine = words("", 1, frame)
	local row = across(2, frame)
	Ui.button({ text = if data.kind == "Rejoin" then "Rejoin" else `Join {data.name}`, name = "Offer", order = 1, height = 52 }, row, function()
		send("Offer")
	end)
	Ui.button({ text = "Not now", name = "NoOffer", order = 2, kind = "quiet" }, row, function()
		send("Stay")
	end)
end

local function chapters(frame: Frame, data: any)
	local now = 1
	for i, chapter in data.list do
		if chapter.number == data.chapter then
			now = i
		end
	end
	local row = across(1, frame)
	local function go(step: number)
		return function()
			local other = data.list[(now - 1 + step) % #data.list + 1]
			send("Chapter", other.number)
		end
	end
	Ui.button({ text = "«", name = "Before", kind = "quiet", width = 52, order = 1 }, row, go(-1))
	Ui.new("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, -124, 0, 44), TextSize = 18, Text = `Chapter {data.chapter}`, TextWrapped = true }, row)
	Ui.button({ text = "»", name = "After", kind = "quiet", width = 52, order = 3 }, row, go(1))
end

local function people(frame: Frame, data: any)
	for i, person in data.people do
		local sign = if person.ready then "✓" else "–"
		local more = if person.you then ", you" elseif person.leads then ", leads" else ""
		local label = words(`{sign}  {person.name}{more}{if person.ready then ", ready" else ""}`, i, frame)
		label.Name = `Person{i}`
		if person.ready then
			label.FontFace = Ui.theme.font.title
		end
	end
end

local function together(frame: Frame, data: any)
	local row = across(1, frame)
	if data.free then
		Ui.button({ text = "Invite Friends", name = "Invite", order = 1, kind = "quiet" }, row, Social.invite)
	end
	if data.alone then
		Ui.button({ text = if data.again then "Find Another" else "Find Group", name = "Find", order = 2, kind = "quiet" }, row, function()
			send("Find")
		end)
	else
		Ui.button({ text = "Leave Group", name = "Leave", order = 3, kind = "quiet" }, row, function()
			send("Leave")
		end)
	end
end

local function switch(frame: Frame, order: number, label: string, note: string, value: boolean, wish: string)
	local row = Ui.new("Frame", { Name = wish, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, frame)
	local text = words(`{label}\n<font size="15">{note}</font>`, 1, row)
	text.RichText, text.Size = true, UDim2.new(1, -96, 0, 44)
	local button = Ui.switch(value, row, function(on)
		send(wish, if on then 1 else 0)
	end)
	button.AnchorPoint, button.Position = Vector2.new(1, 0), UDim2.new(1, -2, 0, 2)
end

local function choices(frame: Frame, data: any)
	if data.asked or not data.leads then
		if data.gentle then
			words("Story Mode is on: a gentler threat, same story", 1, frame)
		end
	else
		switch(frame, 1, "Story Mode", "A gentler threat. Same story, same endings", data.gentle, "Gentle")
	end
	if data.leads then
		switch(frame, 2, "Open group", "Anybody can find it and join", data.open, "Open")
	elseif data.open then
		words("Open group: anybody can join", 2, frame, true)
	end
end

local function others(frame: Frame, data: any)
	words("Groups you can join", 1, frame, true)
	for i, group in data.list do
		Ui.button({ text = `{group.name}, {group.people} of {data.most}`, name = `Join{group.id}`, kind = "quiet", order = i + 1 }, frame, function()
			send("Join", group.id)
		end)
	end
end

---------------------------------------------------------------- open, close, and what the server says

local covered, uncovered = false, 0 -- the settings are open on top of it

local function best(): GuiObject?
	local view = Lobby.view
	if view and view.offer then
		return body:FindFirstChild("Offer", true) :: GuiObject?
	elseif notice == WORDS.Full then
		return body:FindFirstChild("Find", true) :: GuiObject?
	end
	return big
end

-- On a gamepad something is always chosen, and after a new message it is the button that helps.
local function focus(again: boolean?)
	if Controls.device() ~= "Gamepad" or covered then
		return
	end
	if away.Visible then
		GuiService.SelectedObject = stay
	elseif panel.Visible then
		local chosen = GuiService.SelectedObject
		if again or not chosen or not chosen:IsDescendantOf(panel) then
			GuiService.SelectedObject = best()
		end
	end
end

local function lineNow()
	local view = Lobby.view
	if not view then
		return
	end
	local now = workspace:GetServerTimeNow()
	if view.moving then
		awayLine.Text = if view.ends then `Your progress is saved. {clock(view.ends, now)} at most` else "Your progress is saved"
	end
	local text = notice
	if view.ends and not view.moving and #view.people > 1 then
		local ready = 0
		for _, person in view.people do
			ready += if person.ready then 1 else 0
		end
		text = `{ready} of {#view.people} ready. Starts by itself in {clock(view.ends, now)}`
	end
	line.Text, line.Visible = text, text ~= ""
	local offered = view.offer
	if offerLine and offered then
		offerLine.Text = if offered.kind == "Follow"
			then (if offered.place == "Story" then `{offered.name} is in the story right now` else `{offered.name} is in another lobby`)
			else `Your group still plays. Your seat is kept for {clock(offered.ends or 0, os.time())}`
	end
end

local function counting() -- the same clock in the world, while the panel is closed
	local view = Lobby.view
	local ends = if view and view.ends and not view.moving and not panel.Visible then view.ends else nil
	Hud.goal(if ends then "Your group starts soon" else "")
	Hud.clock(ends)
end

local function controls()
	Controls.setMenuOpen(panel.Visible or away.Visible, "Group")
end

function Lobby.isOpen(): boolean
	return panel.Visible
end

function Lobby.open()
	if Lobby.view and not panel.Visible then
		panel.Visible = not away.Visible
		controls()
		focus(true)
		counting()
	end
end

function Lobby.close()
	if panel.Visible then
		panel.Visible = false
		GuiService.SelectedObject = nil
		controls()
		counting()
	end
end

local wasOpen = false
local opened = math.huge -- when the panel was opened first; before that the first screen is there
local function show(view: any)
	local offered = view.offer ~= nil and (Lobby.view == nil or Lobby.view.offer == nil)
	local ready = os.clock() >= opened
	Lobby.view = view
	pressed = 0
	local fresh = view.notice ~= nil and view.notice.count ~= told
	if fresh then
		told, notice = view.notice.count, (WORDS :: any)[view.notice.kind]
		if not panel.Visible and not view.failed and not view.offer then
			Hud.say(notice, if (GOOD :: any)[view.notice.kind] then "good" else "bad")
		end
	elseif view.moving or view.ends then
		notice = ""
	end
	local alone = #view.people == 1
	local name = ""
	for _, chapter in view.chapters do
		if chapter.number == view.chapter then
			name = chapter.name
		end
	end
	title.Text = `Chapter {view.chapter}: {name}`
	awayTitle.Text = name
	part("Offering", 1, if view.offer then { kind = view.offer.kind, name = view.offer.name } else nil, offer)
	part("Chapters", 2, if view.leads and #view.chapters > 1 then { list = view.chapters, chapter = view.chapter } else nil, chapters)
	part("People", 3, if alone then nil else { people = view.people }, people)
	part("Together", 4, { alone = alone, free = #view.people < view.most, again = alone and notice == WORDS.Full }, together)
	part("Choices", 5, { leads = view.leads, asked = view.asked, gentle = view.gentle, open = view.open }, choices)
	part("Others", 6, if #view.others > 0 then { list = view.others, most = view.most } else nil, others)
	big.Text = if view.failed then "Try Again" elseif alone then (if view.begun then "Continue" else "Start Story") elseif view.ready then "✓ Ready. Press to wait" else "Ready"
	Ui.paint(big, if view.offer or (view.ready and not alone and not view.failed) then "quiet" else "primary")
	if view.moving ~= away.Visible then
		if view.moving then
			wasOpen = panel.Visible
		end
		away.Visible = view.moving
		panel.Visible = not view.moving and (wasOpen or view.failed or view.offer ~= nil)
		controls()
		focus(true)
	else
		focus(fresh)
	end
	lineNow()
	counting()
	if offered and ready then
		Lobby.open() -- a friend, or a seat that is kept: worth one look
	end
end

local function fit()
	local s = Ui.scale()
	local area = gui.AbsoluteSize / s
	scale.Scale, awayScale.Scale = s, s
	local narrow = area.X < 620 -- a phone held upright: along the bottom, and the world above it
	local below = if area.Y > 560 then 70 else 8 -- room for the keys in the corner of a big screen
	local around = 60 + 10 + foot.AbsoluteSize.Y / s + 14
	local most = if narrow then area.Y * 0.66 else area.Y - below - 8
	panel.Size = UDim2.fromOffset(if narrow then area.X - 16 else 380, math.min(most, around + bodyRows.AbsoluteContentSize.Y / s + 8))
	panel.AnchorPoint = Vector2.new(if narrow then 0.5 else 1, 1) -- it grows upwards, so the big button stays under the thumb
	panel.Position = if narrow then UDim2.new(0.5, 0, 1, -8) else UDim2.new(1, -10, 1, -below * s)
	awayRows.Size = UDim2.fromOffset(math.min(460, area.X - 40), 0)
	body.Size = UDim2.new(1, -32, 1, -around)
end

function Lobby.start()
	local close = Ui.button({ text = "×", name = "Close", width = 48, kind = "quiet" }, panel, Lobby.close)
	close.AnchorPoint, close.Position, close.TextSize = Vector2.new(1, 0), UDim2.new(1, -10, 0, 8), 26
	big = Ui.button({ text = "Start Story", name = "Start", height = 58, order = 2 }, foot, function()
		local view = Lobby.view
		if view and os.clock() - pressed > 1 then
			pressed = os.clock()
			send("Ready", if view.ready and not view.failed and #view.people > 1 then 0 else 1)
		end
	end)
	big.AutomaticSize, big.Size, big.TextSize, big.Modal = Enum.AutomaticSize.None, UDim2.new(1, 0, 0, 58), 22, true
	stay = Ui.button({ text = "Stay Here", name = "Stay", kind = "quiet", order = 3, width = 180 }, awayRows, function()
		send("Stay")
	end)
	stay.Modal = true
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Ui.onScreen(fit)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	foot:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	bodyRows:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	Comfort.start()
	Controls.on("Group", function()
		if panel.Visible then
			Lobby.close()
		else
			Lobby.open()
		end
	end)
	Controls.back:Connect(function()
		if panel.Visible and not covered and os.clock() - uncovered > 0.1 then
			Lobby.close()
		end
	end)
	Controls.deviceChanged:Connect(function()
		focus(true)
	end)
	Controls.menuChanged:Connect(function(open: boolean)
		if open then
			covered = Menu.isOpen()
		elseif covered then -- the settings closed: the panel under them has the controls again
			covered, uncovered = false, os.clock()
			if panel.Visible or away.Visible then
				task.defer(function()
					controls()
					focus(true)
				end)
			end
		end
	end)
	local remote = ReplicatedStorage:WaitForChild("KitLobby") :: RemoteEvent
	remote.OnClientEvent:Connect(show)
	remote:FireServer()
	task.spawn(function()
		while true do
			task.wait(0.2)
			lineNow()
		end
	end)
end

-- After Kit.ready(): the first screen once, then the panel.
function Lobby.readyAsync()
	Comfort.showAsync()
	while not Lobby.view do
		task.wait(0.1)
	end
	opened = os.clock()
	Lobby.open()
end

return Lobby
