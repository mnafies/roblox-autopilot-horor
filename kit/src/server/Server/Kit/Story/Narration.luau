--!strict
-- Lets a line of GameConfig.lines be heard. Each device plays it in the language of its own player (Client/Kit/Story/Narrator).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Show = require(script.Parent.Parent.Show)

local GAP = 0.6 -- seconds more than the longest recording, for the device that started last

local Narration = {}
Narration.log = {} :: { string } -- for tests

local lines = ((Config :: any).lines or {}) :: { [string]: any }
local said: { [string]: boolean } = {}

-- to: one player, or nil for the whole group. at: a place in the world it comes from. again: also when it was said before.
-- Answers how long it takes: task.wait(Narration.say("Intro")). 0 when it was said already, so nobody hears it twice after a new start.
function Narration.say(name: string, options: { to: Player?, at: Vector3?, again: boolean? }?): number
	local def = lines[name]
	assert(def, `GameConfig.lines has no {name}`)
	local to, at = options and options.to, options and options.at
	local mark = `{name} {if to then to.UserId else "all"}`
	if said[mark] and not (options and options.again) then
		return 0
	end
	said[mark] = true
	table.insert(Narration.log, mark)
	Show.send(to, "Line", { name = name, at = at })
	return (def.seconds or 1.4 + (utf8.len(def.text) or #def.text) * 0.065) + GAP
end

-- Ends what is being said, for a scene the group skips.
function Narration.stop(to: Player?)
	Show.send(to, "LineStop", {})
end

return Narration
