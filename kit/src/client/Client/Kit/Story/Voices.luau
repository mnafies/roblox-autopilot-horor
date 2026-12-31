--!strict
-- The voice of a monster: one sound for each of its four moods, always from the place where it really is. Who hears it knows what
-- it is up to, and who has the sound off reads it. Sounds and words come from GameConfig.monsters.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require("../Audio")
local Captions = require("./Captions")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Effects = require("../Effects")

local REACH = 95 -- studs
local NEXT = 0.8 -- seconds from one mood to the other
local MOODS = { "Far", "Search", "Suspicious", "Chase" }

local Voices = {}
Voices.mood = {} :: { [string]: string } -- for tests

local function follow(model: Instance)
	local root = model:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local name = model:GetAttribute("Monster") :: string?
	local def = name and Config.monsters[name]
	if not root or not name or not def then
		return
	end
	local sounds: { [string]: string }, words: { [string]: string } = def.sounds or {}, def.captions or {}
	local emitter = Audio.source(root, def.heard or REACH)
	local loops: { [string]: AudioFader? } = {}
	for _, mood in MOODS do
		loops[mood] = Audio.loop(sounds[mood], emitter)
	end
	local function near(): boolean
		local camera = workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude < (def.heard or REACH) * 0.8
	end
	local function show()
		local mood = (model:GetAttribute("Mood") :: string?) or "Far"
		if Voices.mood[name] == mood then
			return
		end
		Voices.mood[name] = mood
		for other, fader in loops do
			if fader then
				Audio.fade(fader, if other == mood then 1 else 0, NEXT)
			end
		end
		if words[mood] and near() then
			Captions.say(words[mood], { at = root.Position })
		end
	end
	model:GetAttributeChangedSignal("Mood"):Connect(show)
	show()
	-- The sign before a chase: one sound, one line of words, and a buzz. What the body does is up to the game.
	model:GetAttributeChangedSignal("Tell"):Connect(function()
		if model:GetAttribute("Tell") and near() then
			if sounds.Tell then
				Audio.from(sounds.Tell, emitter)
			end
			if words.Tell then
				Captions.say(words.Tell, { at = root.Position })
			end
			Effects.buzz(true)
		end
	end)
end

function Voices.start()
	CollectionService:GetInstanceAddedSignal("KitMonster"):Connect(follow)
	for _, model in CollectionService:GetTagged("KitMonster") do
		task.spawn(follow, model)
	end
end

return Voices
