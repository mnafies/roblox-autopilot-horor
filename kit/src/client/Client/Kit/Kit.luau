--!strict
-- Starts the half of the kit that runs on the player's device. The game's own Main script calls Kit.start(), then starts its
-- own parts, and calls Kit.ready() when the world may be shown.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require("./Audio")
local Controls = require("./Controls")
local Data = require("./Data")
local Effects = require("./Effects")
local Gestures = require("./Gestures")
local Graphics = require("./Graphics")
local Hud = require("./Hud")
local Ids = require(ReplicatedStorage.Shared.Ids)
local Language = require("./Language")
local Menu = require("./Menu")
local Moves = require("./Moves")
local Net = require("./Net")
local Settings = require("./Settings")
local Show = require("./Show")
local Social = require("./Social")
local Transition = require("./Transition")

local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("LoadingScreen")) :: any

local PRELOAD_LIMIT = 8 -- seconds; one missing picture should not keep anybody out
local MORE_LIMIT = 30 -- seconds for what the game itself waits for
local LOOK_AROUND = 160 -- studs around the first place whose pictures and shapes are loaded first

local Kit = {}
local started = false

function Kit.start()
	assert(not started, "the kit is started already")
	started = true
	Data.start()
	Settings.start()
	Language.start()
	Controls.start()
	Graphics.start()
	Audio.start()
	Effects.start()
	Gestures.start()
	Hud.start()
	Menu.start()
	Social.start()
	Show.start()
	Transition.start()
	Graphics.slow:Connect(function()
		Hud.ask("Make it smoother?", "Yes", function(yes)
			Net.send("SmootherOffer", yes)
			if yes then
				Settings.set("Quality", if Graphics.quality() == "High" then "Medium" else "Low")
			end
		end)
	end)
end

local function waitFor(limit: number, check: () -> boolean): boolean
	local since = os.clock()
	while not check() do
		if os.clock() - since > limit then
			return false
		end
		task.wait(0.05)
	end
	return true
end

-- What can be seen from the first place, nearest first.
local function firstView(center: Vector3): { Instance }
	local params = OverlapParams.new()
	params.MaxParts = 400
	local list: { Instance } = {}
	for _, part in workspace:GetPartBoundsInRadius(center, LOOK_AROUND, params) do
		table.insert(list, part)
	end
	return list
end

-- Opens the game, in this order: the save, the ground, what can be seen, the body, the HUD, a steady picture. Each step has a
-- limit. more: extra things of this game to wait for.
function Kit.ready(more: (() -> ())?)
	local player = Players.LocalPlayer
	Loading.show() -- usually there already
	waitFor(60, function()
		return Settings.loaded
	end)
	Loading.step(0.2)
	local choosing = Settings.get("Quality") == "" or Language.open()
	if choosing then
		task.spawn(function()
			if Language.open() then -- before anything else, so the next question is in the right words already
				local language = Loading.chooseLanguage(Language.options, Language.likely())
				if language then
					Settings.set("Language", language)
				end
			end
			if Settings.get("Quality") == "" then
				Settings.set("Quality", Loading.chooseQuality(Graphics.recommended()))
			end
			choosing = false
		end)
	end
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	Loading.step(0.35)
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 20) :: BasePart?
	if root then
		if workspace.StreamingEnabled then
			pcall(player.RequestStreamAroundAsync, player, root.Position, 8)
		end
		Transition.waitForGround(root.Position, 15)
	end
	Loading.step(0.5)
	Loading.allowSkip() -- from here on the ground is there, so a slow phone may start early
	if more then
		local done = false
		task.spawn(function()
			local worked, problem = pcall(more)
			if not worked then
				warn(`Kit.ready: {problem}`) -- a mistake in one part of the game should not keep everybody out
			end
			done = true
		end)
		waitFor(MORE_LIMIT, function()
			return done
		end)
	end
	local pictures: { any } = {} -- objects, not bare ids: of an id alone only the file is fetched, and the first use shows nothing
	for _, id in Ids.images do
		local picture = Instance.new("ImageLabel")
		picture.Image = id
		table.insert(pictures, picture)
	end
	for _, item in Effects.list() do
		table.insert(pictures, item)
	end
	for _, item in Moves.list() do
		table.insert(pictures, item)
	end
	if root then
		for _, item in firstView(root.Position) do
			table.insert(pictures, item)
		end
	end
	local loaded = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(pictures)
		end)
		loaded = true
	end)
	waitFor(PRELOAD_LIMIT, function()
		return loaded or Loading.skipped()
	end)
	Loading.step(0.8)
	waitFor(6, function()
		return player:HasAppearanceLoaded() or Loading.skipped()
	end)
	Loading.step(0.9)
	waitFor(30, function()
		return not choosing
	end)
	local steady = 0
	waitFor(3, function()
		steady = if RunService.PreRender:Wait() < 1 / 25 then steady + 1 else 0
		return steady >= 10 or Loading.skipped()
	end)
	Loading.step(1)
	Hud.open()
	Audio.play("Open")
	Net.send("Ready", os.clock() - Loading.since)
	Loading.open(Settings.calm())
	Graphics.watch()
end

return Kit
