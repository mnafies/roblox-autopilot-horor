--!strict
-- The test game of the kit: enough of everything to try each part. Not a game to copy.
local rgb = Color3.fromRGB
local theme = require(game:GetService("ReplicatedFirst"):WaitForChild("First"):WaitForChild("Theme")) :: any

export type Effect = any

return {
	title = "Kit Test",
	data = { confetti = 0, level = 1 } :: { [string]: any },
	migrations = {} :: { (any) -> () },
	kickCheaters = false,
	panel = { level = "level", adminCoins = 100, adminItems = 3, switches = { { name = "Cave", label = "Cave" } }, together = { goal = 5, reward = 7 } },
	items = { Hat = { label = "Hat", price = 5 }, Castle = { label = "Castle", price = 1000000 }, Crown = { label = "Crown" } } :: { [string]: any },
	-- This game has no story. Its horror sister is kit/uji/horor.
	story = { chapters = { { name = "One", points = { "Start" } } } } :: { chapters: { { name: string, points: { string }, goals: { [string]: string }? } } },
	supplies = {} :: { [string]: any },
	monsters = {} :: { [string]: any },
	scares = {} :: { [string]: any },
	warnings = {} :: { string },
	actions = {
		{ name = "Dash", label = "Dash", icon = "»", keyboard = "Q", gamepad = "ButtonX", touch = true, main = true },
		{ name = "Lamp", label = "Lamp", icon = "☀", keyboard = "F", gamepad = "ButtonY", touch = true },
		{ name = "Settings", label = "Settings", icon = "⚙", keyboard = "P", gamepad = "DPadUp" },
		{ name = "Photo", label = "Photo", icon = "📷", keyboard = "B", gamepad = "DPadDown" },
		{ name = "Gestures", label = "Gestures", icon = "👋", keyboard = "G", gamepad = "DPadLeft" },
	} :: { any },
	areas = { Meadow = { ambience = "Birds", music = "Field" }, Cave = { ambience = "Drops", music = "Deep", reverb = 0.8 } } :: { [string]: any },
	music = { Field = { calm = "FieldCalm", intense = "FieldIntense" }, Deep = { calm = "DeepCalm" } } :: { [string]: any },
	firstMusic = "Field",
	sounds = { Click = { "Click" } } :: { [string]: { string } },
	effects = {
		Pickup = { tier = "small", sound = "Pickup", colors = { rgb(255, 236, 130), rgb(255, 255, 255) }, count = 12, size = 0.7, speed = 9, life = 0.6 },
		Star = { tier = "medium", sound = "StarGet", image = "Star", colors = { theme.color.reward, rgb(255, 255, 255) }, count = 12, size = 0.9, speed = 15, life = 0.9, sheet = { image = "StarBurst", grid = 4, size = 9, life = 0.75, color = theme.color.reward }, shake = 0.35, buzz = true },
		Dash = { tier = "small", colors = { rgb(255, 255, 255), rgb(150, 210, 255) }, count = 22, size = 1.3, speed = 8, life = 0.5 },
		Win = { tier = "big", sound = "Win", colors = { rgb(255, 214, 70), rgb(90, 200, 255), rgb(255, 110, 170) }, count = 60, size = 1.2, speed = 26, life = 1.4, shake = 0.5, buzz = true },
	} :: { [string]: any },
}
