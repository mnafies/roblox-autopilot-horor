--!strict
-- Starts the kit like a game would. Tests ask with game.ReplicatedStorage.KitTestClient:Invoke("state"), and the server moves
-- this player like a person with the remote function KitBot: only with what a device can do.

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local StudioTestService = game:GetService("StudioTestService")

local kit = script.Parent:WaitForChild("Kit")
local Kit = require(kit:WaitForChild("Kit"))
local Audio = require(kit.Audio)
local Controls = require(kit.Controls)
local Gestures = require(kit.Gestures)
local Hud = require(kit.Hud)
local Ids = require(ReplicatedStorage.Shared.Ids) :: any
local Language = require(kit.Language)
local Lobby = require(kit.Lobby)
local Menu = require(kit.Menu)
local Net = require(kit.Net)
local Place = require(ReplicatedStorage.Shared.Kit.Place)
local Settings = require(kit.Settings)
local story = kit.Story
local Between = require(story.Between)
local Bodies = require(story.Bodies)
local Captions = require(story.Captions)
local Narrator = require(story.Narrator)
local Scares = require(story.Scares)
local Story = require(story.Story)
local View = require(story.View)
local Voices = require(story.Voices)

local player = Players.LocalPlayer
local isBot = ReplicatedStorage:WaitForChild("KitTestArgs"):GetAttribute("Bots") == true

Kit.start()
if Place.role == "Lobby" then
	Lobby.start()
else
	Story.start()
	Between.start()
end

local ask: { [string]: (any) -> any } = {}

local function root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function canGo(): boolean
	local life = player:GetAttribute("Life")
	return (life == "Up" or life == "Hurt") and not player:GetAttribute("Hidden")
end

local stance = "Walk"
local function setStance(want: string)
	if stance ~= want then
		stance = want
		Net.send("Stance", want)
	end
end

-- Walks there like a person would. options: at, stance, limit. Answers "there", "stopped" or "late".
function ask.go(options)
	setStance(options.stance or "Walk")
	local since, spawned = os.clock(), player.Character
	while os.clock() - since < (options.limit or 40) do
		local body, humanoid = root(), player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not body or not humanoid or not canGo() or player.Character ~= spawned then
			return "stopped"
		end
		local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
		path:ComputeAsync(body.Position, options.at)
		local points = if path.Status == Enum.PathStatus.Success then path:GetWaypoints() else { { Position = options.at } :: any }
		for i = math.min(2, #points), #points do
			local at = points[i].Position
			local begun, last = os.clock(), body.Position
			while ((at - body.Position) * Vector3.new(1, 0, 1)).Magnitude > 1.6 do
				if not canGo() then
					return "stopped"
				end
				humanoid:MoveTo(at)
				task.wait(0.05)
				if os.clock() - begun > 2.5 then -- it was moved, or something is in the way: look for another way
					break
				end
				if (body.Position - last).Magnitude > 12 then
					break
				end
				last = body.Position
			end
		end
		if ((options.at - body.Position) * Vector3.new(1, 0, 1)).Magnitude < (options.near or 3) then
			return "there"
		end
		task.wait()
	end
	return "late"
end

-- Holds a prompt as long as it wants.
function ask.use(options)
	local thing = options.prompt :: ProximityPrompt?
	if not thing then
		return false
	end
	local shown = false
	local waiting = thing.PromptShown:Connect(function()
		shown = true
	end)
	local since = os.clock()
	while not shown and os.clock() - since < 1.5 do -- it only shows for somebody who looks at it
		local place = thing.Parent :: any
		ask.look(if place:IsA("Attachment") then place.WorldPosition else place:GetPivot().Position)
		task.wait()
	end
	waiting:Disconnect()
	thing:InputHoldBegin()
	task.wait(thing.HoldDuration + 0.15)
	thing:InputHoldEnd()
	return true
end

function ask.stance(want)
	setStance(want)
	return true
end

function ask.send(values)
	Net.send(table.unpack(values))
	return true
end

function ask.leave()
	task.delay(0.2, function()
		StudioTestService:LeaveTest()
	end)
	return true
end

function ask.look(at)
	local camera = workspace.CurrentCamera
	if camera then
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, at)
	end
	return true
end

local function volume(name: string): number
	local folder = SoundService:FindFirstChild("KitAudio")
	local fader = folder and folder:FindFirstChild(name) :: AudioFader?
	return if fader then math.round(fader.Volume * 1000) / 1000 else -1
end

function ask.state()
	local camera, body = workspace.CurrentCamera, root()
	local character = player.Character
	local arm = character and character:FindFirstChild("RightHand") :: BasePart?
	local torso = character and character:FindFirstChild("UpperTorso") :: BasePart?
	return {
		at = body and body.Position, camera = camera and { fov = camera.FieldOfView, at = camera.CFrame.Position, look = camera.CFrame.LookVector, kind = camera.CameraType.Name },
		arm = arm and { hidden = arm.LocalTransparencyModifier, at = arm.Position }, torso = torso and torso.LocalTransparencyModifier,
		body = character and Bodies.state(character), captions = Captions.log, sounds = Audio.log, scare = Scares.last, moods = Voices.mood, story = Story.last,
		exposure = Lighting.ExposureCompensation, volumes = { Scares = volume("Scares"), Ambience = volume("Ambience"), Music = volume("Music"), Voice = volume("Voice") },
		watching = View.watching and View.watching.Name, device = Controls.device(), menu = Menu.isOpen(), hudHidden = Hud.isHidden(), ready = player:GetAttribute("Ready"),
	}
end

function ask.set(options)
	for name, value in options do
		Settings.set(name, value)
	end
	return true
end

function ask.menu(name)
	if name then
		Menu.open(name)
	else
		Menu.close()
	end
	return Menu.isOpen()
end

function ask.gesture(name)
	Gestures.play(name)
	return true
end

function ask.scare(name)
	task.spawn(Scares.play, name)
	return true
end

function ask.arrow(options)
	return Captions.arrow(options.at, options.camera)
end

-- The words that can be read on a screen right now, from top to bottom.
function ask.read(name)
	local gui = player.PlayerGui:FindFirstChild(name)
	local found: { { y: number, text: string } } = {}
	for _, item in (if gui then gui:GetDescendants() else {}) :: { Instance } do
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and item.Text ~= "" then
			local seen: Instance? = item
			while seen and seen:IsA("GuiObject") and seen.Visible do
				seen = seen.Parent
			end
			if seen and not seen:IsA("GuiObject") then
				table.insert(found, { y = item.AbsolutePosition.Y, text = item.Text })
			end
		end
	end
	table.sort(found, function(a: any, b: any)
		return a.y < b.y
	end)
	local words = {}
	for i, item in found do
		words[i] = item.text
	end
	return words
end

-- Lines that were shown without words in the chosen language.
function ask.missing()
	local list = {}
	for text in Language.missing do
		table.insert(list, text)
	end
	table.sort(list)
	return { now = Language.now(), list = list }
end

-- The test room has no recordings: a test brings its own, { WakeEn = "rbxasset://..." }.
function ask.sounds(list)
	for name, id in list do
		Ids.sounds[name] = id
	end
	return true
end

function ask.line(options)
	Narrator.say(options.name, options.at)
	return true
end

function ask.lines()
	return Narrator.log
end

function ask.lobby()
	return Lobby.view
end

function ask.captions()
	local gui = player.PlayerGui:FindFirstChild("KitCaptions")
	local lines = gui and gui:FindFirstChild("Lines")
	local words = {}
	for _, line in (if lines then lines:GetChildren() else {}) :: { Instance } do
		if line:IsA("Frame") then
			table.insert(words, `{(line :: any).Arrow.Text} {(line :: any).Words.Text}`)
		end
	end
	return words
end

local door = Instance.new("BindableFunction")
door.Name = "KitTestClient"
door.OnInvoke = function(name: string, value: any)
	return ask[name](value)
end
door.Parent = ReplicatedStorage
local bot = ReplicatedStorage:WaitForChild("KitBot") :: RemoteFunction
bot.OnClientInvoke = function(name: string, value: any)
	return ask[name](value)
end

if isBot then -- nobody is there to answer the first questions
	while not Settings.loaded do
		task.wait()
	end
	Settings.set("Language", "English")
	Settings.set("Quality", "Medium")
	Settings.set("WarningSeen", true)
end
Kit.ready()
if Place.role == "Lobby" then
	Lobby.readyAsync()
else
	Story.readyAsync()
end
