--!strict
-- Music in layers, the sound of each area, and effects, each with its own volume. Sounds come from Ids.sounds. One that is
-- not there yet is left out without an error, so a game can be built before its music is.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Ids = require(ReplicatedStorage.Shared.Ids)
local Settings = require("./Settings")
local SettingsSpec = require(ReplicatedStorage.Shared.Kit.SettingsSpec)
local Ui = require("./Ui")

local VOICES = 4 -- of one sound at the same time
local FADE = 2 -- seconds between songs, layers and areas
local HOLD = 2 -- seconds a new mood has to last before the music follows
local REACH = 90 -- studs at which a sound in the world is gone

local Audio = {}
Audio.area = "" -- where the player is now
Audio.log = {} :: { string } -- the last sounds that were asked for; for tests

local folder = Instance.new("Folder")
folder.Name = "KitAudio"

local function make(class: string, props: { [string]: any }): any
	local item = Instance.new(class :: any) :: any
	for key, value in props do
		item[key] = value
	end
	item.Parent = folder
	return item
end

local function wire(from: Instance, to: Instance)
	local item = Instance.new("Wire")
	item.SourceInstance, item.TargetInstance = from, to
	item.Parent = to
end

-- Everything ends in a limiter: no sum of sounds is ever painfully loud.
local output, limiter = make("AudioDeviceOutput", {}), make("AudioLimiter", { MaxLevel = -1 })
wire(limiter, output)
local faders: { [string]: AudioFader } = {}
for _, name in { "Music", "Effects", "Ambience", "Scares", "Voice" } do
	faders[name] = make("AudioFader", { Name = name })
	wire(faders[name], limiter)
end
local reverb = make("AudioReverb", { WetLevel = -80 })
wire(faders.Effects, reverb)
wire(reverb, limiter)

local GROUP = "KitEffects"
local ears = make("AudioListener", { AudioInteractionGroup = GROUP })
wire(ears, faders.Effects)
local SPEECH = "KitSpeech" -- voices in the world, on their own volume
local speechEars = make("AudioListener", { AudioInteractionGroup = SPEECH })
wire(speechEars, faders.Voice)

local function fade(item: Instance, goal: { [string]: any }, seconds: number?)
	TweenService:Create(item, TweenInfo.new(seconds or FADE, Enum.EasingStyle.Linear), goal):Play()
end

---------------------------------------------------------------- effects

type Voice = { player: AudioPlayer, emitter: AudioEmitter?, spot: Attachment? }
local flat: { [string]: { Voice } }, spatial: { [string]: { Voice } } = {}, {}
local spots: Part? = nil
local lastChoice: { [string]: string } = {}

local function newVoice(sound: string, inWorld: boolean): Voice
	local player = make("AudioPlayer", { Name = sound, Asset = Ids.sounds[sound] })
	if not inWorld then
		wire(player, faders.Effects)
		return { player = player }
	end
	if not spots then
		spots = Ui.new("Part", { Name = "KitSounds", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.identity }, workspace)
	end
	local spot = Ui.new("Attachment", {}, spots)
	local emitter = Ui.new("AudioEmitter", { AudioInteractionGroup = GROUP }, spot)
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 1, [REACH] = 0 })
	wire(player, emitter)
	return { player = player, emitter = emitter, spot = spot }
end

local function take(sound: string, inWorld: boolean): Voice
	local pools = if inWorld then spatial else flat
	local pool = pools[sound] or {}
	pools[sound] = pool
	for _, voice in pool do
		if not voice.player.IsPlaying then
			return voice
		end
	end
	local voice = if #pool < VOICES then newVoice(sound, inWorld) else table.remove(pool, 1) :: Voice -- the oldest one stops
	table.insert(pool, voice)
	return voice
end

-- Plays a sound of GameConfig.sounds. at: a place in the world, or nil for everywhere.
-- step raises it by that many half tones, for a row of pickups.
function Audio.play(name: string, at: Vector3?, step: number?)
	table.insert(Audio.log, name)
	if #Audio.log > 20 then
		table.remove(Audio.log, 1)
	end
	local options = {}
	for _, sound in Config.sounds[name] or { name } do
		if Ids.sounds[sound] and (sound ~= lastChoice[name] or #(Config.sounds[name] or {}) < 2) then
			table.insert(options, sound)
		end
	end
	if #options == 0 then
		return
	end
	local sound = options[math.random(#options)]
	lastChoice[name] = sound
	local voice = take(sound, at ~= nil)
	voice.player:Stop()
	if voice.spot and at then
		voice.spot.WorldPosition = at
	end
	voice.player.PlaybackSpeed = 2 ^ ((step or 0) / 12) * (0.975 + math.random() * 0.05)
	voice.player.Volume = 0.9 + math.random() * 0.1
	voice.player.TimePosition = 0
	voice.player:Play()
end

---------------------------------------------------------------- music

type Song = { calm: AudioPlayer?, intense: AudioPlayer?, calmFader: AudioFader, intenseFader: AudioFader }
local songs: { [string]: Song } = {}
local current = ""
local mood, wantedMood, moodSince = 0, 0, 0

local function layer(sound: string?, to: AudioFader): AudioPlayer?
	local id = sound and Ids.sounds[sound]
	if not id then
		return nil
	end
	local player = make("AudioPlayer", { Name = sound, Asset = id, Looping = true })
	wire(player, to)
	return player
end

local function showMood(song: Song, seconds: number?)
	local on = if current ~= "" and songs[current] == song then 1 else 0
	-- A song with one layer keeps playing it, whatever the mood.
	local calm = if song.intense then 1 - mood * 0.6 else 1
	fade(song.calmFader, { Volume = on * calm }, seconds)
	fade(song.intenseFader, { Volume = on * mood }, seconds)
end

-- Changes the song. "" is silence.
function Audio.music(name: string)
	if name == current then
		return
	end
	local old = songs[current]
	current = name
	if old then
		showMood(old)
	end
	local def = Config.music[name]
	if not def then
		return
	end
	local song = songs[name]
	if song then
		showMood(song)
		return
	end
	local calmFader, intenseFader = make("AudioFader", { Volume = 0 }), make("AudioFader", { Volume = 0 })
	wire(calmFader, faders.Music)
	wire(intenseFader, faders.Music)
	local made: Song = { calm = layer(def.calm, calmFader), intense = layer(def.intense, intenseFader), calmFader = calmFader, intenseFader = intenseFader }
	songs[name] = made
	task.spawn(function()
		-- Layers have to start at the very same moment, so first all of them have to be there.
		local since = os.clock()
		local layers: { AudioPlayer } = {}
		if made.calm then
			table.insert(layers, made.calm)
		end
		if made.intense then
			table.insert(layers, made.intense)
		end
		for _, player in layers do
			while not player.IsReady and os.clock() - since < 15 do
				task.wait(0.1)
			end
		end
		local at = SoundService:GetMixerTime() + 0.1
		for _, player in layers do
			player:Play(at)
		end
		showMood(made)
	end)
end

-- 0 is calm, 1 is exciting. The music waits a moment before it follows, so it does not flicker.
function Audio.mood(value: number)
	value = math.clamp(value, 0, 1)
	if value ~= wantedMood then
		wantedMood, moodSince = value, os.clock()
	end
end

function Audio.state(): { song: string, mood: number, area: string }
	return { song = current, mood = mood, area = Audio.area }
end

---------------------------------------------------------------- areas

local ambiences: { [string]: { player: AudioPlayer, fader: AudioFader } } = {}

local function areaAt(position: Vector3): string
	local best, smallest = "", math.huge
	for _, part in CollectionService:GetTagged("KitArea") do
		if part:IsA("BasePart") then
			local at, half = part.CFrame:PointToObjectSpace(position), part.Size / 2
			local volume = part.Size.X * part.Size.Y * part.Size.Z
			-- An area inside another one wins.
			if math.abs(at.X) <= half.X and math.abs(at.Y) <= half.Y and math.abs(at.Z) <= half.Z and volume < smallest then
				best, smallest = (part:GetAttribute("Area") :: string?) or "", volume
			end
		end
	end
	return best
end

local function enter(name: string)
	Audio.area = name
	local area = Config.areas[name]
	local sound = area and area.ambience
	if sound and Ids.sounds[sound] and not ambiences[sound] then
		local fader = make("AudioFader", { Volume = 0 })
		local player = make("AudioPlayer", { Name = sound, Asset = Ids.sounds[sound], Looping = true })
		wire(player, fader)
		wire(fader, faders.Ambience)
		ambiences[sound] = { player = player, fader = fader }
	end
	for other, item in ambiences do
		if other == sound and not item.player.IsPlaying then
			item.player:Play()
		end
		fade(item.fader, { Volume = if other == sound then 1 else 0 })
	end
	fade(reverb, { WetLevel = if area and area.reverb then -30 + 24 * area.reverb else -80 })
	Audio.music(if area and area.music then area.music else Config.firstMusic)
end

---------------------------------------------------------------- for the horror half of the kit

local hushed, ducked = false, false

local function volumes()
	for name, fader in faders do
		local quieter = if name ~= "Music" and name ~= "Ambience" then 1 elseif hushed then 0.3 elseif ducked then 0.45 else 1
		fade(fader, { Volume = (Settings.get(name) / SettingsSpec.VOLUME_STEPS) ^ 1.6 * quieter }, 0.4) -- ears hear steps, not amounts
	end
end

-- The world gets quiet, so that breath and footsteps stand out: in a hiding place.
function Audio.hush(on: boolean)
	if on ~= hushed then
		hushed = on
		volumes()
	end
end

-- Music and the world step back while somebody speaks.
function Audio.duck(on: boolean)
	if on ~= ducked then
		ducked = on
		volumes()
	end
end

-- One spoken line, ready to be fetched and played. what: a sound id, or with reader a text that Roblox voice reads aloud.
-- at: a place in the world, or nil for everywhere. Destroy it when it is over.
function Audio.voice(what: string, reader: string?, at: Vector3?): any
	local player: any
	if reader then
		player = make("AudioTextToSpeech", { Name = "KitLine", Text = string.sub(what, 1, 300), VoiceId = reader, AutoLocalize = false })
	else
		player = make("AudioPlayer", { Name = "KitLine", Asset = what })
	end
	if at then
		local spot = Ui.new("Attachment", { Name = "KitLine", WorldPosition = at }, workspace.Terrain)
		local emitter = Ui.new("AudioEmitter", { AudioInteractionGroup = SPEECH }, spot)
		emitter:SetDistanceAttenuation({ [0] = 1, [14] = 1, [45] = 0.35, [REACH] = 0 })
		wire(player, emitter)
		player.Destroying:Connect(function()
			spot:Destroy()
		end)
	else
		wire(player, faders.Voice)
	end
	return player
end

-- Waits until a line can be played. Answers false when it takes too long, or cannot be had at all.
function Audio.fetchAsync(player: any, limit: number): boolean
	local since = os.clock()
	if player:IsA("AudioTextToSpeech") then
		task.spawn(pcall, player.LoadAsync, player)
	end
	while os.clock() - since < limit do
		local there = if player:IsA("AudioTextToSpeech") then player.IsLoaded else player.IsReady
		if there and player.TimeLength > 0 then
			return true
		end
		task.wait(0.05)
	end
	return false
end

-- A place in the world that makes sound: something that moves, like a monster. It is always heard where it really is.
function Audio.source(parent: Instance, reach: number): AudioEmitter
	local emitter = Ui.new("AudioEmitter", { Name = "KitVoice", AudioInteractionGroup = GROUP }, parent)
	emitter:SetDistanceAttenuation({ [0] = 1, [reach * 0.12] = 1, [reach * 0.45] = 0.35, [reach] = 0 })
	return emitter
end

-- A sound that goes on, silent until its fader is opened. nil when it is not there yet.
function Audio.loop(name: string?, to: AudioEmitter): AudioFader?
	local id = name and Ids.sounds[name]
	if not id then
		return nil
	end
	local fader = Ui.new("AudioFader", { Name = name, Volume = 0 }, to)
	local player = Ui.new("AudioPlayer", { Name = name, Asset = id, Looping = true }, to)
	wire(player, fader)
	wire(fader, to)
	player:Play()
	return fader
end

function Audio.fade(item: Instance, volume: number, seconds: number)
	fade(item, { Volume = volume }, seconds)
end

-- One sound from a place that moves.
function Audio.from(name: string, at: AudioEmitter)
	table.insert(Audio.log, name)
	local id = Ids.sounds[name]
	if id then
		local player = Ui.new("AudioPlayer", { Name = name, Asset = id }, at)
		wire(player, at)
		player.Ended:Connect(function()
			player:Destroy()
		end)
		player:Play()
	end
end

-- The sound of a scare, on its own volume. part: how loud, 0 to 1. rise: seconds until it is that loud, 0 for all at once.
function Audio.scare(name: string, part: number, rise: number)
	table.insert(Audio.log, name)
	local id = Ids.sounds[name]
	if not id then
		return
	end
	local fader = make("AudioFader", { Volume = if rise > 0 then 0 else part })
	local player = make("AudioPlayer", { Name = name, Asset = id })
	wire(player, fader)
	wire(fader, faders.Scares)
	player.Ended:Connect(function()
		player:Destroy()
		fader:Destroy()
	end)
	player:Play()
	if rise > 0 then
		fade(fader, { Volume = part }, rise)
	end
end

function Audio.start()
	folder.Parent = SoundService
	ears.Parent, speechEars.Parent = workspace.CurrentCamera, workspace.CurrentCamera
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		ears.Parent, speechEars.Parent = workspace.CurrentCamera, workspace.CurrentCamera
	end)
	Settings.use({ "Music", "Effects", "Ambience", "Scares", "Voice" }, volumes)
	Ui.pressed:Connect(function()
		Audio.play("Click")
	end)
	-- The sounds of effects belong to one exact moment, so they are loaded before that moment comes.
	for _, def in Config.effects do
		for _, sound in def.sound and (Config.sounds[def.sound] or { def.sound }) or {} do
			if Ids.sounds[sound] and not spatial[sound] then
				take(sound, true)
			end
		end
	end
	enter("")
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.5 then
			return
		end
		since = 0
		local camera = workspace.CurrentCamera
		if camera then
			local now = areaAt(camera.Focus.Position)
			if now ~= Audio.area then
				enter(now)
			end
		end
		if mood ~= wantedMood and os.clock() - moodSince >= HOLD then
			mood = wantedMood
			if songs[current] then
				showMood(songs[current])
			end
		end
	end)
end

return Audio
