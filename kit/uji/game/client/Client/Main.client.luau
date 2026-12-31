--!strict
-- Starts the kit like a game would, and does what a cheater's device would do. Every attack uses only what a device can really
-- do: send messages, and move its own character. Ask with: game.ReplicatedStorage.KitTestClient:Invoke("flood")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local kit = script.Parent:WaitForChild("Kit")
local Kit = require(kit:WaitForChild("Kit"))
local Audio = require(kit.Audio)
local Controls = require(kit.Controls)
local Effects = require(kit.Effects)
local Gestures = require(kit.Gestures)
local Graphics = require(kit.Graphics)
local Hud = require(kit.Hud)
local Menu = require(kit.Menu)
local Moves = require(kit.Moves)
local RewardCard = require(script.Parent:WaitForChild("RewardCard"))
local Settings = require(kit.Settings)
local Show = require(kit.Show)
local Social = require(kit.Social)
local Stars = require(script.Parent:WaitForChild("Stars"))

local player = Players.LocalPlayer
local pressed: { [string]: number } = { Dash = 0, Lamp = 0 }
local dashed = { at = 0, far = 0 } -- the last dash, for tests

-- What was on the screen in each frame while loading: whether anything of the world could be seen too early.
local seen = { frames = 0, openAfter = 0, uncovered = 0 }
local watching: RBXScriptConnection
watching = RunService.PreRender:Connect(function()
	seen.frames += 1
	local gui = player:FindFirstChild("PlayerGui")
	local cover = gui and gui:FindFirstChild("KitLoading")
	if not cover and not player:GetAttribute("Ready") and seen.openAfter == 0 then
		seen.uncovered += 1
	end
end)

Kit.start()
Stars.start()
local function root(): BasePart
	return (player.Character :: Model):WaitForChild("HumanoidRootPart") :: BasePart
end
local function humanoid(): Humanoid
	return (player.Character :: Model):WaitForChild("Humanoid") :: Humanoid
end
local function send(name: string, ...: any)
	((ReplicatedStorage :: any).Remotes:FindFirstChild(name) :: RemoteEvent):FireServer(...)
end

---------------------------------------------------------------- what the keys do, and the missions

local DASH_SPEED, DASH_TIME, DASH_WAIT = 75, 0.2, 1

Controls.on("Dash", function()
	pressed.Dash += 1
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if not body or not human or human.Health <= 0 or human.Sit or os.clock() - dashed.at < DASH_WAIT then
		return
	end
	dashed.at = os.clock()
	send("Dash")
	local way = if human.MoveDirection.Magnitude > 0.1 then human.MoveDirection else body.CFrame.LookVector * Vector3.new(1, 0, 1)
	way = way.Unit
	local from = body.Position
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = body:FindFirstChild("RootAttachment") :: Attachment or body:FindFirstChildOfClass("Attachment")
	push.VelocityConstraintMode, push.PrimaryTangentAxis, push.SecondaryTangentAxis = Enum.VelocityConstraintMode.Plane, Vector3.xAxis, Vector3.zAxis
	push.PlaneVelocity, push.ForceLimitsEnabled = Vector2.new(way.X, way.Z) * DASH_SPEED, false
	push.Parent = body
	Effects.play("Dash", from)
	task.wait(DASH_TIME)
	push:Destroy()
	if body.Parent then
		body.AssemblyLinearVelocity = way * human.WalkSpeed + Vector3.yAxis * body.AssemblyLinearVelocity.Y
		dashed.far = ((body.Position - from) * Vector3.new(1, 0, 1)).Magnitude
	end
end)
Controls.on("Lamp", function()
	pressed.Lamp += 1
	send("Lamp")
end)

local function count(name: string): number
	return player:GetAttribute(name) :: number? or 0
end
local function missions()
	local coins, chest = math.min(count("MissionCoins"), 10), math.min(count("MissionChest"), 1)
	Hud.missions({ { text = "Collect coins", now = coins, goal = 10 }, { text = "Find the chest", now = chest, goal = 1 } })
	Hud.goal(if coins < 10 then "Collect coins" elseif chest < 1 then "Find the chest behind the wall" else "All done! Play around")
end
missions()
player:GetAttributeChangedSignal("MissionCoins"):Connect(function()
	missions()
	local world = workspace:FindFirstChild("KitTestWorld")
	local coin = world and world:FindFirstChild(tostring(player:GetAttribute("TookCoin"))) :: BasePart?
	if coin then
		Effects.play("Pickup", coin.Position)
		coin.Transparency = 1
		task.delay(5, function() -- as long as the server makes this player wait for it
			coin.Transparency = 0
		end)
	end
	if count("MissionCoins") == 10 then
		Effects.play("Win", root().Position)
		Hud.say("You found 10 coins!", "good")
	end
end)
player:GetAttributeChangedSignal("MissionChest"):Connect(function()
	missions()
	Effects.play("Win", root().Position)
	Hud.say("You found the chest! +100 coins", "good")
end)

local ask: { [string]: (any) -> any } = {}

function ask.state()
	return {
		loading = seen, device = Controls.device(), kind = Settings.device, quality = Graphics.quality(), fps = Graphics.fps, pressed = pressed, dashed = dashed, menu = Menu.isOpen(),
		audio = Audio.state(), sounds = Audio.log, effect = Effects.last, hudHidden = Hud.isHidden(), at = root().Position,
		keyboard = Settings.get("Keyboard"), gamepad = Settings.get("Gamepad"), style = Settings.get("HudStyle"),
	}
end

function ask.fakeValues()
	local loop: any = {}
	loop.a = { b = { c = string.rep("x", 5000) } }
	for _, values in {
		{ "SaveSetting", "PC", "Music", 0 / 0 }, { "SaveSetting", "PC", "Music", math.huge }, { "SaveSetting", "PC", "Music", -1 }, { "SaveSetting", "PC", "coins", 999999 },
		{ "SaveSetting", "Fridge", "Music", 1 }, { "SaveSetting", "PC", "Keyboard", loop }, { "SaveSetting", "PC", "HudStyle", Instance.new("Part") }, { "SaveSetting" },
		{ "BuyItem", "Castle" }, { "BuyItem", 1 }, { "BuyItem", "Sword" }, { "BuyItem", "Hat", -5 }, { "Gesture", "../Dance" }, { "Ready", 0 / 0 },
	} :: { { any } } do
		send(table.unpack(values, 1, #values))
	end
	return true
end

function ask.flood(count)
	for _ = 1, count or 500 do
		send("BuyItem", "Hat")
	end
	return true
end

-- Jumps to a place and stays there, or jumps back after a moment.
function ask.teleport(options)
	local home = root().CFrame
	root().CFrame = CFrame.new(options.to)
	for _ = 1, options.steps or 0 do -- many small leaps instead of one big one
		task.wait(0.1)
		root().CFrame += options.step
	end
	if options.back then
		task.wait(options.back)
		root().CFrame = home
	end
	task.wait(1.5)
	return root().Position
end

function ask.speed(options)
	humanoid().WalkSpeed = options.speed
	local from = root().Position
	local since, farthest = os.clock(), 0
	while os.clock() - since < options.seconds do
		humanoid():MoveTo(root().Position + options.way * 50)
		farthest = math.max(farthest, (root().Position - from).Magnitude)
		RunService.PreSimulation:Wait()
	end
	humanoid().WalkSpeed = 16
	humanoid():MoveTo(root().Position)
	return farthest
end

function ask.fly(seconds)
	local since, highest = os.clock(), 0
	while os.clock() - since < seconds do
		root().AssemblyLinearVelocity = Vector3.new(0, 12, 0)
		highest = math.max(highest, root().Position.Y)
		RunService.PreSimulation:Wait()
	end
	task.wait(1)
	return highest
end

function ask.promptFromAfar()
	local prompt = (workspace :: any).KitTestWorld.Chest.ProximityPrompt
	prompt.MaxActivationDistance, prompt.HoldDuration = 10000, 0
	prompt:InputHoldBegin()
	task.wait(0.3)
	prompt:InputHoldEnd()
	return true
end

-- An honest walk: past the coins, around the wall, up the steps, with jumps.
function ask.walk(points)
	for _, point in points do
		humanoid():MoveTo(point)
		local since = os.clock()
		while ((root().Position - point) * Vector3.new(1, 0, 1)).Magnitude > 2 and os.clock() - since < 12 do
			if math.random() < 0.02 then
				humanoid().Jump = true
			end
			task.wait(0.05)
		end
	end
	return root().Position
end

function ask.set(options)
	Settings.set(options.name, options.value)
	return Settings.get(options.name)
end
function ask.rebind(options)
	local problem = Controls.problem(options.device, options.name, options.key)
	if not problem or options.force then
		Controls.rebind(options.device, options.name, options.key)
	end
	return problem and problem.kind
end
function ask.menu(name)
	if name then
		Menu.open(name)
	else
		Menu.close()
	end
	return Menu.isOpen()
end
function ask.effect(name)
	Effects.play(name, root().Position)
	return Effects.last
end
function ask.gesture(name)
	Gestures.play(name)
	task.wait(0.6)
	return Gestures.isPlaying(player.Character :: Model)
end
function ask.move(name)
	local track = Moves.play(name, { Jump = function() end, Hit = function() end, Land = function() end })
	task.wait(if track then track.Length + 0.4 else 0.1)
	return { length = track and track.Length, marks = Moves.log, cards = RewardCard.shown }
end
function ask.photo(on)
	Social.setPhotoMode(on)
	return Hud.isHidden()
end
function ask.say(text)
	Hud.say(text, "good")
	return true
end

-- Sends exactly this to the owner panel, whatever the role of this player, and waits for the answer.
function ask.panel(options)
	local remote = (ReplicatedStorage :: any).Remotes.Panel :: RemoteEvent
	local once = options.once or game:GetService("HttpService"):GenerateGUID(false)
	local answer: any = nil
	local connection = remote.OnClientEvent:Connect(function(name, ok, text, payload, tabs)
		if name == once then
			answer = { ok = ok, text = text, payload = payload, tabs = tabs }
		end
	end)
	for _ = 1, options.times or 1 do
		remote:FireServer(options.kind or "Act", options.name, options.args or {}, once)
	end
	local since = os.clock()
	while not answer and os.clock() - since < 25 do
		task.wait(0.05)
	end
	connection:Disconnect()
	return answer or { ok = false, text = "NO ANSWER" }
end

function ask.view()
	local gui = player.PlayerGui:FindFirstChild("KitPanel")
	local panel = gui and gui:FindFirstChild("Panel") :: any
	return {
		has = gui ~= nil, open = panel ~= nil and panel.Visible, title = panel and panel.Title.Text, extra = (player.PlayerGui :: any).KitMenu.Settings:FindFirstChild("Extra") ~= nil,
		show = Show.last, fps = Graphics.fps, muted = player:GetAttribute("MutedUntil"), decision = player:GetAttribute("TeamDecision"),
	}
end

-- How big a message gets, and everything that takes a share of a parent that grows with its content. The second list stays empty.
function ask.layout(text)
	local toast = (player.PlayerGui :: any).KitHud.Top.Message
	local since = os.clock()
	while toast.Visible and os.clock() - since < 20 do
		task.wait(0.1)
	end
	Hud.say(text or "Welcome! Have fun and be kind.", "news", true)
	task.wait(0.4)
	local sizes = { words = toast.Words.Text, message = toast.AbsoluteSize.Y, icon = toast.Icon.AbsoluteSize.Y, text = toast.Words.AbsoluteSize.Y, visible = toast.Visible, screen = toast.Parent.Parent.AbsoluteSize.Y }
	local circles = {}
	for _, item in player.PlayerGui:GetDescendants() do
		local parent = item.Parent
		if item:IsA("GuiObject") and parent and parent:IsA("GuiObject") then
			local grows = parent.AutomaticSize
			local tall = grows == Enum.AutomaticSize.XY or grows == Enum.AutomaticSize.Y
			local wide = grows == Enum.AutomaticSize.XY or grows == Enum.AutomaticSize.X
			if tall and item.Size.Y.Scale > 0 or wide and item.Size.X.Scale > 0 then
				table.insert(circles, item:GetFullName())
			end
		end
	end
	return { sizes = sizes, circles = circles }
end

-- Who wrote in the chat and whether it was delivered, without the words.
local heard: { { from: number, status: string } } = {}
game:GetService("TextChatService").MessageReceived:Connect(function(message)
	if message.TextSource then
		table.insert(heard, { from = message.TextSource.UserId, status = message.Status.Name })
	end
end)
function ask.heard()
	return heard
end

-- Several questions in a row, so that they do not each need a message of their own.
function ask.list(questions)
	local answers = {}
	for i, question in questions do
		local worked, answer = pcall(ask[question[1]], question[2])
		answers[i] = if worked then answer else { problem = tostring(answer) }
	end
	return answers
end

function ask.send(values)
	send(table.unpack(values, 1, #values))
	return true
end

local relay = ReplicatedStorage:WaitForChild("KitTestRelay") :: RemoteFunction
relay.OnClientInvoke = function(name: string, value: any)
	return ask[name](value)
end

local door = Instance.new("BindableFunction")
door.Name = "KitTestClient"
door.OnInvoke = function(name: string, value: any)
	return ask[name](value)
end
door.Parent = ReplicatedStorage

-- With this attribute on Workspace one step of the game never ends, or breaks. The screen has to open all the same.
Kit.ready(function()
	local problem = workspace:GetAttribute("KitTestProblem")
	if problem == "Stuck" then
		task.wait(100000)
	elseif problem == "Error" then
		error("broken on purpose")
	end
end)
seen.openAfter = os.clock() - require(game:GetService("ReplicatedFirst").First.LoadingScreen).since
watching:Disconnect()
