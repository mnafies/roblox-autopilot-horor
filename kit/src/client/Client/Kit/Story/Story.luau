--!strict
-- Starts the horror half of the kit on the device, and shows what the story needs on the screen: where you are, how you are,
-- what you carry, and how your friends are. The middle stays free, and nothing here tells more than the character could know.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Audio = require("../Audio")
local Bodies = require("./Bodies")
local Captions = require("./Captions")
local Comfort = require("./Comfort")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Controls = require("../Controls")
local Hud = require("../Hud")
local Narrator = require("./Narrator")
local Net = require("../Net")
local Scares = require("./Scares")
local Show = require("../Show")
local Ui = require("../Ui")
local View = require("./View")
local Voices = require("./Voices")

local PING = 5 -- seconds a mark stays
local TITLE = 4 -- seconds the name of a chapter stays

local player = Players.LocalPlayer
local color = Ui.theme.color
local Story = {}
Story.last = { title = "", pings = 0 } -- for tests

local function lifeOf(who: Player): string
	return (who:GetAttribute("Life") :: string?) or "Up"
end

---------------------------------------------------------------- walking, running, staying low

local running, low = false, false
local told = "Walk"

local function tell()
	local want = if low then "Low" elseif running then "Run" else "Walk"
	if want ~= told then
		told = want
		Net.send("Stance", want)
	end
end

local function moves()
	Controls.on("Run", function()
		if lifeOf(player) == "Out" then
			View.next()
			return
		end
		-- A key is held. On a stick and on glass one press starts it, and standing still ends it.
		running = if Controls.device() == "Keyboard" then true else not running
		low = false
		tell()
	end)
	Controls.on("Crouch", function()
		if player:GetAttribute("Hidden") then
			Net.send("LeaveHiding")
			return
		end
		low, running = not low, false
		tell()
	end)
	if Controls.has("Run") then
		Controls.action("Run").Released:Connect(function()
			if Controls.device() == "Keyboard" then
				running = false
				tell()
			end
		end)
	end
	Controls.on("Lamp", function()
		if workspace:GetAttribute("KitLamp") then
			Net.send("Lamp")
			Audio.play("LampClick")
		end
	end)
	Controls.on("Throw", function()
		local camera = workspace.CurrentCamera
		if camera and ((player:GetAttribute("HasDecoy") :: number?) or 0) > 0 and lifeOf(player) ~= "Out" then
			Net.send("Decoy", camera.CFrame.LookVector)
		end
	end)
	Controls.on("Ping", function()
		local camera = workspace.CurrentCamera
		if camera then
			Net.send("Ping", camera.CFrame.LookVector, View.watching and View.watching.UserId or nil)
		end
	end)
	local still = 0
	RunService.Heartbeat:Connect(function(dt)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		still = if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then 0 else still + dt
		if running and still > 0.5 and Controls.device() ~= "Keyboard" then
			running = false
			tell()
		end
	end)
	player.CharacterAdded:Connect(function()
		running, low, told = false, false, "Walk"
	end)
end

---------------------------------------------------------------- how you are

local edge = Ui.screen("KitHurt", 5, Enum.ScreenInsets.None)
local sides: { Frame } = {}
for i, side in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.22), 90 }, { UDim2.fromScale(0, 0.78), UDim2.fromScale(1, 0.22), 270 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 } } :: { { any } } do
	local frame = Ui.new("Frame", { Name = `Side{i}`, Position = side[1], Size = side[2], BackgroundColor3 = Color3.fromRGB(70, 8, 10), BackgroundTransparency = 1 }, edge)
	Ui.new("UIGradient", { Rotation = side[3], Transparency = NumberSequence.new(0, 1) }, frame)
	sides[i] = frame
end

local tray = Ui.new("Frame", { Name = "Tray", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY })
local trayRows = Ui.row(tray, 8, true)
trayRows.HorizontalAlignment = Enum.HorizontalAlignment.Center

local note = Ui.button({ text = "", name = "Note", kind = "quiet", height = 44, order = 1 }, tray, function()
	if player:GetAttribute("Hidden") then
		Net.send("LeaveHiding")
	elseif lifeOf(player) == "Out" then
		View.next()
	end
end)
note.Visible = false

local breath = Ui.new("Frame", { Name = "Breath", LayoutOrder = 3, Size = UDim2.fromOffset(180, 8), BackgroundColor3 = color.panel, Visible = false }, tray)
Ui.corner(breath, 4)
local breathFill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.textMain }, breath)
Ui.corner(breathFill, 4)

local things = Ui.new("Frame", { Name = "Things", LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, tray)
Ui.row(things, 8)
local counts: { [string]: TextLabel } = {}

local function hint(action: string, words: string): string
	if Controls.device() == "Touch" or not Controls.has(action) then
		return words
	end
	local binding = Controls.action(action).PreferredBinding :: InputBinding?
	return if binding then `{Ui.keyWords(binding.KeyCode)}: {words}` else words
end

local function showSelf()
	local life, hidden = lifeOf(player), player:GetAttribute("Hidden") ~= nil
	local dark = if life == "Up" then 1 elseif life == "Hurt" then 0.45 else 0.15
	for _, side in sides do
		TweenService:Create(side, TweenInfo.new(0.6), { BackgroundTransparency = dark }):Play()
	end
	local words = ""
	if life == "Down" then
		words = "You are down. Crawl to a friend, they can help you up"
	elseif life == "Out" then
		words = if #Players:GetPlayers() > 1 then hint("Run", "next friend. You are back at the next safe point") else "Caught. Back to the last safe point"
	elseif hidden then
		words = hint("Crouch", "get out")
	end
	note.Text, note.Visible = words, words ~= ""
	Audio.hush(hidden)
end

local function showBreath()
	local value = (player:GetAttribute("Breath") :: number?) or 1
	breath.Visible = value < 0.98
	breathFill.Size = UDim2.fromScale(value, 1)
	breathFill.BackgroundTransparency = if value < 0.3 then 0.4 else 0 -- shorter and paler: not only a colour
end

local function carry()
	local order = 0
	local names = {}
	for name in Config.supplies do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		order += 1
		local def = Config.supplies[name]
		local frame = Ui.new("Frame", { Name = name, LayoutOrder = order, BackgroundColor3 = color.panel, BackgroundTransparency = 0.35, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34) }, things)
		Ui.corner(frame, Ui.theme.corner.button)
		Ui.pad(frame, 10, 0)
		Ui.row(frame, 6)
		Ui.icon(name, def.icon, 22, color.textMain, frame)
		local count = Ui.new("TextLabel", { Name = "Count", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), FontFace = Ui.theme.font.title }, frame)
		counts[name] = count
		local function show()
			local now = (player:GetAttribute(`Has{name}`) :: number?) or 0
			count.Text = tostring(now)
			frame.Visible = now > 0
		end
		player:GetAttributeChangedSignal(`Has{name}`):Connect(show)
		show()
	end
end

---------------------------------------------------------------- how your friends are

local SIGNS = { Up = "●", Hurt = "◐", Down = "▼", Out = "✕" }
local WORDS = { Up = "", Hurt = "hurt", Down = "down", Out = "out" }
local group = Ui.new("Frame", { Name = "Group", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY })
Ui.row(group, 4, true)
local friends: { [Player]: TextLabel } = {}

local function friend(other: Player)
	if other == player or friends[other] then
		return
	end
	local label = Ui.new("TextLabel", {
		Name = other.Name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17, TextColor3 = Color3.new(1, 1, 1),
	}, group)
	Ui.new("UIStroke", { Thickness = 1.5, Transparency = 0.3 }, label)
	friends[other] = label
	local before = "Up"
	local function show()
		local life = lifeOf(other)
		local words = (WORDS :: any)[life]
		label.Text = `{(SIGNS :: any)[life]} {other.DisplayName}{if words == "" then "" else `, {words}`}`
		if life == "Down" and before ~= "Down" then
			local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			Captions.say(`{other.DisplayName} needs help`, { at = if root then root.Position else nil })
			Audio.play("FriendDown", if root then root.Position else nil)
		end
		before = life
	end
	other:GetAttributeChangedSignal("Life"):Connect(show)
	show()
end

---------------------------------------------------------------- where you are

local card = Ui.screen("KitChapter", 55, Enum.ScreenInsets.DeviceSafeInsets)
local small = Ui.new("TextLabel", { Name = "Number", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.06), TextSize = 22, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1 }, card)
local large = Ui.new("TextLabel", { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.43), Size = UDim2.fromScale(0.86, 0.12), TextScaled = true, FontFace = Ui.theme.font.title, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1 }, card)
Ui.new("UITextSizeConstraint", { MaxTextSize = 54 }, large)
for _, label in { small, large } do
	Ui.new("UIStroke", { Name = "Edge", Thickness = 2, Transparency = 1 }, label)
end

local function fadeTitle(shown: boolean, seconds: number)
	for _, label in { small, large } do
		TweenService:Create(label, TweenInfo.new(seconds), { TextTransparency = if shown then 0 else 1 }):Play()
		TweenService:Create(label:FindFirstChild("Edge") :: UIStroke, TweenInfo.new(seconds), { Transparency = if shown then 0.4 else 1 }):Play()
	end
end

local function messages()
	Show.on("Chapter", function(data)
		Hud.goal(data.goal or "")
		if data.name then
			small.Text, large.Text = `Chapter {data.number}`, data.name
			Story.last.title = data.name
			fadeTitle(true, 0.8)
			task.delay(TITLE, fadeTitle, false, 1.2)
		end
		if data.late and data.goal then
			Captions.say(`Your group is here now: {data.goal}`)
		end
	end)
	Show.on("Saved", function(data)
		if data.goal then
			Hud.goal(data.goal)
		end
		Hud.say("Saved", "good")
		Audio.play("Saved")
	end)
	Show.on("Caption", function(data)
		Captions.say(data.text, { who = data.who, at = data.at, seconds = data.seconds })
	end)
	Show.on("Line", function(data)
		Narrator.say(data.name, data.at)
	end)
	Show.on("LineStop", function()
		Narrator.stop()
	end)
	Show.on("Ping", function(data)
		Story.last.pings += 1
		local spot = Ui.new("Attachment", { WorldPosition = data.at }, workspace.Terrain)
		local board = Ui.new("BillboardGui", { Name = "KitPing", Adornee = spot, AlwaysOnTop = true, Size = UDim2.fromOffset(160, 58), StudsOffsetWorldSpace = Vector3.new(0, 1, 0), LightInfluence = 0 }, spot)
		Ui.new("TextLabel", { Size = UDim2.new(1, 0, 0, 26), Text = data.name, TextSize = 16, TextColor3 = Color3.new(1, 1, 1) }, board)
		Ui.new("TextLabel", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 32), Text = "▼", TextSize = 28, TextColor3 = Color3.new(1, 1, 1) }, board)
		for _, label in board:GetChildren() do
			Ui.new("UIStroke", { Thickness = 2, Transparency = 0.3 }, label)
		end
		Captions.say("look here", { who = data.name, at = data.at, seconds = 2 })
		Audio.play("Ping", data.at)
		task.delay(PING, function()
			spot:Destroy()
		end)
	end)
	workspace:GetAttributeChangedSignal("KitGate"):Connect(function()
		local ends = workspace:GetAttribute("KitGate") :: number?
		Hud.clock(ends)
		if ends then
			Captions.say("The others have a moment to catch up")
		end
	end)
	workspace:GetAttributeChangedSignal("KitStoryMode"):Connect(function()
		Hud.say(if workspace:GetAttribute("KitStoryMode") then "Story Mode is on for this group" else "Story Mode is off")
	end)
	if workspace:GetAttribute("KitStoryMode") then
		Hud.say("Story Mode is on for this group")
	end
end

function Story.start()
	local place = player:WaitForChild("PlayerGui")
	edge.Parent, card.Parent = place, place
	Comfort.start()
	Captions.start()
	View.start()
	Bodies.start()
	Voices.start()
	Scares.start()
	moves()
	carry()
	Hud.add("Story", "BottomMiddle", tray)
	Hud.add("Group", "TopLeft", group)
	messages()
	player:GetAttributeChangedSignal("Life"):Connect(showSelf)
	player:GetAttributeChangedSignal("Hidden"):Connect(showSelf)
	player:GetAttributeChangedSignal("Breath"):Connect(showBreath)
	Controls.deviceChanged:Connect(showSelf)
	showSelf()
	showBreath()
	Players.PlayerAdded:Connect(friend)
	for _, other in Players:GetPlayers() do
		friend(other)
	end
	Players.PlayerRemoving:Connect(function(other)
		if friends[other] then
			friends[other]:Destroy()
			friends[other] = nil
		end
	end)
end

-- After Kit.ready(): the first screen, once.
function Story.readyAsync()
	Comfort.showAsync()
	Net.send("Here")
end

return Story
