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
}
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

	-- Settings and Photo are part of the kit. Gestures is too: leave it out if the game has no use for it.
	actions = {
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
