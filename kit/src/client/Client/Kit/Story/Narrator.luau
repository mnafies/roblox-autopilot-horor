--!strict
-- Everything that is spoken: the thoughts of the character, a radio, a voice behind a door. Each line has one recording per
-- language, and each player hears their own. The words are always on the screen too, as long as the voice speaks.
--
-- One line at a time. While a monster hunts somebody nobody talks: its steps matter more. The line comes afterwards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require("../Audio")
local Captions = require("./Captions")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Ids = require(ReplicatedStorage.Shared.Ids)
local Language = require("../Language")
local Voices = require("./Voices")

local LOAD = 4 -- seconds to fetch a voice; after that only the words come
local HOLD = 25 -- seconds a line waits for the end of a chase before it is let go
local GAP = 0.35 -- seconds of air between two lines

export type Line = {
	assets: { [string]: string }?,
	subtitles: { [string]: string }?,
	text: string, who: string?,
	sounds: { [string]: string }?, -- { English = "IntroEn", Indonesian = "IntroId" }, names in Ids.sounds
	seconds: number?, -- the longest of the recordings; the server waits this long
	draft: string?, -- the number of a Roblox voice that reads the English until there is a recording. Never in a finished game
	urgent: boolean?, -- also during a chase
}
type Job = { name: string, def: Line, at: Vector3?, since: number, again: boolean }

local lines = ((Config :: any).lines or {}) :: { [string]: Line }

local Narrator = {}
Narrator.log = {} :: { { name: string, voice: string, language: string, seconds: number, ended: string } } -- for tests

local queue: { Job } = {}
local busy = false
local stopped = 0 -- grows with every stop

local function hunted(): boolean
	for _, mood in Voices.mood do
		if mood == "Chase" then
			return true
		end
	end
	return false
end

-- How long it takes to read, for a line without a voice.
function Narrator.seconds(def: Line): number
	return def.seconds or 1.4 + (utf8.len(def.text) or #def.text) * 0.065
end

-- The voice for this player: their language, else the other one with their own words below it, else the draft.
local function voice(def: Line, at: Vector3?): (any, string)
	local now, sounds = Language.track("VoiceLanguage"), def.sounds or {}
	for _, language in { now, "English", "Indonesian" } do
		local asset = def.assets and def.assets[language]
		if asset then
			return Audio.voice(asset, nil, at), language
		end
		local sound = sounds[language]
		if sound and Ids.sounds[sound] then
			return Audio.voice(Ids.sounds[sound], nil, at), language
		end
	end
	if def.draft then
		return Audio.voice(def.text, def.draft, at), "draft"
	end
	return nil, "none"
end

local function speak(job: Job)
	local def, turn = job.def, stopped
	local player, from = voice(def, job.at)
	if player and not Audio.fetchAsync(player, LOAD) then
		player:Destroy()
		player, from = nil, "late"
	end
	if turn ~= stopped then
		if player then
			player:Destroy()
		end
		return
	end
	local seconds = if player then player.TimeLength else Narrator.seconds(def)
	local subtitle = Language.track("SubtitleLanguage")
	local caption = Captions.say(def.text, { who = def.who, at = job.at, seconds = seconds + 0.3, subtitles = def.subtitles })
	if player then
		Audio.duck(true)
		player:Play()
	end
	local since, ended = os.clock(), "whole"
	while os.clock() - since < seconds do
		task.wait(0.05)
		if turn ~= stopped then
			ended = "stopped"
			break
		elseif hunted() and not def.urgent then
			ended = "chase"
			break
		end
	end
	if player then
		player:Destroy()
	end
	if caption and ended ~= "whole" then
		Captions.dismiss(caption)
	end
	Audio.duck(false)
	table.insert(Narrator.log, { name = job.name, voice = from, language = subtitle, seconds = seconds, ended = ended })
	if ended == "chase" and not job.again then -- once more, from the start, when it is quiet
		job.again, job.since = true, os.clock()
		table.insert(queue, 1, job)
	end
end

-- The line that may be spoken now. In a chase only an urgent one, also when others came first.
local function pick(): number?
	if not hunted() then
		return if #queue > 0 then 1 else nil
	end
	for i, job in queue do
		if job.def.urgent then
			return i
		end
	end
	return nil
end

local function work()
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		if #Narrator.log >= 100 then
			table.remove(Narrator.log, 1)
		end
		local i = pick()
		if i then
			speak(table.remove(queue, i) :: Job)
			task.wait(GAP)
		else
			if os.clock() - queue[1].since > HOLD then
				local old = table.remove(queue, 1) :: Job
				table.insert(Narrator.log, { name = old.name, voice = "none", language = Language.now(), seconds = 0, ended = "let go" })
			end
			task.wait(0.2)
		end
	end
	busy = false
end
-- name: a line of GameConfig.lines. at: where it is heard from, or nil for a voice in the head.
function Narrator.say(name: string, at: Vector3?)
	local def = lines[name]
	if not def then
		warn(`GameConfig.lines has no {name}`)
		return
	end
	table.insert(queue, { name = name, def = def, at = at, since = os.clock(), again = false })
	task.spawn(work)
end

-- Silence, now. For a scene that is skipped.
function Narrator.stop()
	stopped += 1
	table.clear(queue)
end

return Narrator
