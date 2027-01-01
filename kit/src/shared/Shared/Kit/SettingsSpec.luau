--!strict
-- Every setting a player can change: its default and what the server accepts. Used on both sides.
-- Saved apart for each kind of device, because a good layout on a phone is a bad one on a TV.

local Check = require("./Check")

local SettingsSpec = {}

SettingsSpec.DEVICES = { "Phone", "PC", "Console" }
SettingsSpec.QUALITIES = { "Low", "Medium", "High" }
SettingsSpec.HUD_STYLES = { "Simple", "Normal", "Detailed" }
SettingsSpec.VOLUME_STEPS = 10
SettingsSpec.SCARES = { "Full", "Softer", "Reduced" }
SettingsSpec.LANGUAGES = { "English", "Indonesian" }

local volume = Check.integer(0, SettingsSpec.VOLUME_STEPS)
local MOST_ACTIONS = 40

local function short(value: unknown): boolean
	return type(value) == "string" and #value <= 24 and string.match(value, "^%w+$") ~= nil
end

-- { [action name]: entry }, with a limit, so nobody can fill their save with junk.
local function map(entry: Check.Check): Check.Check
	return function(value)
		if type(value) ~= "table" then
			return false
		end
		local count = 0
		for key, item in value :: { [any]: any } do
			count += 1
			if count > MOST_ACTIONS or not short(key) or not entry(item) then
				return false
			end
		end
		return true
	end
end

local place, size = Check.number(0, 1), Check.number(0.7, 1.8)

SettingsSpec.list = {
	Quality = { default = "", check = Check.oneOf({ "", "Low", "Medium", "High" }) }, -- "" is: not chosen yet
	VoiceLanguage = { default = "", check = Check.oneOf({ "", "English", "Indonesian" }) },
	SubtitleLanguage = { default = "", check = Check.oneOf({ "", "English", "Indonesian" }) },
	Language = { default = "", check = Check.oneOf({ "", "English", "Indonesian" }) }, -- "" is: not chosen yet
	Music = { default = 6, check = volume },
	Effects = { default = 8, check = volume },
	Ambience = { default = 6, check = volume },
	Scares = { default = 10, check = volume }, -- how loud a scare is, next to its kind in JumpScares
	Voice = { default = 9, check = volume }, -- spoken lines
	HudStyle = { default = "Normal", check = Check.oneOf(SettingsSpec.HUD_STYLES) },
	HudScale = { default = 1, check = Check.number(0.8, 1.3) },
	HudOpacity = { default = 0.8, check = Check.number(0.3, 1) },
	ShowKeys = { default = true, check = Check.boolean },
	ShowMissions = { default = true, check = Check.boolean },
	ShowMap = { default = true, check = Check.boolean },
	ShowNumbers = { default = true, check = Check.boolean },
	ShowNames = { default = true, check = Check.boolean },
	LeftHanded = { default = false, check = Check.boolean },
	Vibration = { default = true, check = Check.boolean },
	CameraShake = { default = 0.5, check = Check.number(0, 1) },
	CameraSpeed = { default = 1, check = Check.number(0.4, 2) },
	HeadBob = { default = true, check = Check.boolean },
	FieldOfView = { default = 75, check = Check.number(60, 90) },
	-- What makes a horror game bearable. Whoever picks the gentler one gets the same story and the same rewards.
	JumpScares = { default = "Full", check = Check.oneOf(SettingsSpec.SCARES) },
	LessFlashing = { default = false, check = Check.boolean },
	Brightness = { default = 5, check = Check.integer(0, 10) },
	Captions = { default = true, check = Check.boolean },
	StoryMode = { default = false, check = Check.boolean }, -- for the whole group as soon as one of them has it on
	WarningSeen = { default = false, check = Check.boolean },
	-- KeyCode names, like { Dash = "Q" }
	Keyboard = { default = {}, check = map(short) },
	Gamepad = { default = {}, check = map(short) },
	-- Touch buttons the player moved: parts of the screen, and a size
	Touch = {
		default = {},
		check = map(function(item)
			return type(item) == "table" and place((item :: any).x) and place((item :: any).y) and size((item :: any).s)
		end),
	},
} :: { [string]: { default: any, check: Check.Check } }

function SettingsSpec.accepts(name: unknown, value: unknown): boolean
	local spec = type(name) == "string" and SettingsSpec.list[name]
	return spec and spec.check(value) or false
end

-- What the player saved, on top of the defaults. Values that no longer fit are left out.
function SettingsSpec.fill(saved: { [string]: any }?): { [string]: any }
	local all = {}
	for name, spec in SettingsSpec.list do
		local value = saved and saved[name]
		all[name] = if value ~= nil and spec.check(value) then value elseif type(spec.default) == "table" then {} else spec.default
	end
	return all
end

return SettingsSpec
