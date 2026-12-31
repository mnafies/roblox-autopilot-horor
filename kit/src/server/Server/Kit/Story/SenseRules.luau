--!strict
-- What a monster can hear and see. Numbers only. It is the only way for a monster to learn where anybody is.

local SenseRules = {}

-- How far each thing is heard, in studs, without walls. Starting points: set them by playing.
SenseRules.LOUD = { Crouch = 4, Walk = 14, Run = 45, Door = 35, Fall = 40, Help = 30, Hiding = 10, Decoy = 75 } :: { [string]: number }

export type Eyes = { range: number, angle: number, seconds: number } -- seconds: to be sure of somebody in full view, close by
SenseRules.EYES = { range = 55, angle = 110, seconds = 1 } :: Eyes

local BEHIND = 7 -- studs at which it notices somebody from any side
local WALL = 0.5 -- the part of a sound that gets through one wall

-- 0 is nothing. 1 is right here.
function SenseRules.hears(range: number, distance: number, walls: number): number
	local reach = range * WALL ^ walls
	return if reach <= 0 or distance >= reach then 0 else 1 - distance / reach
end

-- How quickly it becomes sure of a player, per second. 0 is: it does not see them.
-- angle: degrees away from where it looks. clear: the part of the body that is not behind something.
function SenseRules.sees(eyes: Eyes, distance: number, angle: number, clear: number, lamp: boolean, low: boolean): number
	local range = eyes.range * (if lamp then 1.4 else 1) * (if low then 0.6 else 1)
	if clear <= 0 or distance >= range or (angle > eyes.angle / 2 and distance > BEHIND) then
		return 0
	end
	local near = 1 - distance / range
	return clear * (0.25 + 0.75 * near) / eyes.seconds
end

return SenseRules
