--!strict
-- What makes this game different from every other game with the same kit. This file belongs to the game: updates of the kit
-- never touch it.

export type Action = {
	name: string,
	label: string,
	icon: string, -- a name in Ids.images, or a character to show until the picture is there
	keyboard: string?, -- KeyCode names
	gamepad: string?,
	touch: boolean?, -- shows a button on touch screens
	main: boolean?, -- the big touch button, next to jump
	where: string?, -- "Lobby" or "Story"; without it in both
}
export type Supply = { icon: string, most: number, least: number } -- least: what everybody has again at a point of the story
export type Monster = {
	walk: number, run: number, -- studs per second. A player walks 10 and runs 17.
	reach: number?, heard: number?, -- studs of a catch; studs its voice carries
	radius: number?, height: number?, -- of its body, for finding a way
	eyes: { range: number, angle: number, seconds: number }?, -- see SenseRules
	tune: { tell: number, lose: number, search: number, chase: number, rest: number, near: number }?, -- see MonsterRules
	sounds: { [string]: string }?, -- Far, Search, Suspicious, Chase go on; Tell is the sign before a chase. Names in Ids.sounds
	captions: { [string]: string }?, -- the same names, in words
}
export type Scare = {
	sound: string?, image: string?, -- names in Ids
	caption: string?, warning: string?, -- the words with it, and the ones before it for whoever chose Reduced
	loud: number?, shake: number?, seconds: number?,
}
export type Line = {
	assets: { [string]: string }?,
	subtitles: { [string]: string }?,
	text: string, who: string?, -- English fallback and character. Dialogue carries its own subtitles.
	sounds: { [string]: string }?, -- { English = "IntroEn", Indonesian = "IntroId" }, names in Ids.sounds
	seconds: number?, -- of the longest recording
	draft: string?, -- number of a Roblox voice that reads the English until it is recorded; not in a finished game
	urgent: boolean?, -- also during a chase
}
export type Chapter = { name: string, points: { string }, goals: { [string]: string }? } -- points in the order of the story
export type Item = { label: string, price: number? }
export type Area = { ambience: string?, music: string?, reverb: number? }
export type Music = { calm: string, intense: string? }
export type Effect = {
	tier: "small" | "medium" | "big", -- big ones are kept whole on Low
	sound: string?,
	image: string?, -- a name in Ids.images; without one, sparkles that every device has
	colors: { Color3 },
	count: number,
	size: number,
	speed: number,
	life: number,
	-- A drawn burst from a picture with 4x4 or 8x8 frames, in white so that color can dye it. size in studs, life in seconds.
	sheet: { image: string, grid: number, size: number, life: number, color: Color3? }?,
	shake: number?, -- 0 to 1
	buzz: boolean?,
}

local rgb = Color3.fromRGB

local GameConfig = {
	title = "My Game",

	-- Extra things to remember about a player, with their first value. Never change what a name means: add a migration.
	data = {} :: { [string]: any },
	-- migrations[1] turns a save of version 1 into version 2, and so on.
	migrations = {} :: { (any) -> () },

	-- Off in the first release: look at the log first, to see whether honest players are in it.
	kickCheaters = false,

	-- The owner panel. Everything in here may be left out; kit/PANEL.md of the plugin says what each one does. For example:
	-- rules = { "Be kind to everybody." }, appeal = "Write to us on the page of this game.", adminCoins = 1000, hide = { "Moments" }
	panel = {} :: { [string]: any },

	items = {} :: { [string]: Item },

	-- The story, for the horror half of the kit: "Modul horor" in SPEK.md of the plugin. A game never renames a point that people
	-- may have saved at.
	story = { chapters = { { name = "Chapter one", points = { "Start" } } } } :: { chapters: { Chapter } },
	-- What everybody can carry a few of. The kit itself uses Battery and Decoy.
	supplies = { Battery = { icon = "🔋", most = 3, least = 1 }, Decoy = { icon = "🍾", most = 3, least = 0 } } :: { [string]: Supply },
	monsters = {} :: { [string]: Monster },
	scares = {} :: { [string]: Scare },
	-- Everything that is spoken. Narration.say("Intro") on the server lets each player hear it in their own language.
	lines = require("./Dialogue") :: { [string]: Line },
	-- What is in this game, for the first screen: "This game has darkness, chases and sudden scares."
	warnings = { "darkness", "chases", "sudden scares" } :: { string },

	-- Settings and Photo are part of the kit. Gestures is too: leave it out if the game has no use for it. Look at every icon once
	-- in Studio: a sign that the font of Roblox does not have turns into the Roblox logo.
	actions = {
		{ name = "Run", label = "Run", icon = "»", keyboard = "LeftShift", gamepad = "ButtonL3", touch = true, main = true, where = "Story" },
		{ name = "Crouch", label = "Crouch", icon = "⬇", keyboard = "C", gamepad = "ButtonB", touch = true, where = "Story" },
		{ name = "Lamp", label = "Lamp", icon = "🔦", keyboard = "F", gamepad = "ButtonY", touch = true, where = "Story" },
		{ name = "Throw", label = "Throw", icon = "🍾", keyboard = "Q", gamepad = "ButtonR1", touch = true, where = "Story" },
		{ name = "Ping", label = "Look here", icon = "◎", keyboard = "Z", gamepad = "DPadRight", touch = true, where = "Story" },
		{ name = "Group", label = "Group", icon = "👥", keyboard = "T", gamepad = "ButtonY", touch = true, main = true, where = "Lobby" },
		{ name = "Settings", label = "Settings", icon = "⚙", keyboard = "P", gamepad = "DPadUp" },
		{ name = "Photo", label = "Photo", icon = "📷", keyboard = "B", gamepad = "DPadDown" },
		{ name = "Gestures", label = "Gestures", icon = "👋", keyboard = "G", gamepad = "DPadLeft" },
	} :: { Action },

	-- Names in Ids.sounds. Parts with the tag KitArea and an attribute Area say where each one is.
	areas = {} :: { [string]: Area },
	music = {} :: { [string]: Music },
	firstMusic = "",

	-- A name in Ids.sounds, or a list of names to choose from, for sounds that are heard often.
	sounds = {
		Click = { "Click" },
	} :: { [string]: { string } },

	effects = {
		Pickup = { tier = "small", sound = "Pickup", colors = { rgb(255, 236, 130), rgb(255, 255, 255) }, count = 12, size = 0.7, speed = 9, life = 0.6 },
		Win = { tier = "big", sound = "Win", colors = { rgb(255, 214, 70), rgb(90, 200, 255), rgb(255, 110, 170) }, count = 60, size = 1.2, speed = 26, life = 1.4, shake = 0.5, buzz = true },
	} :: { [string]: Effect },
}

return GameConfig
