--!strict
-- How far a player can have moved. Numbers only, so it can be tested without a character.
-- Each player has a budget of studs that fills at their own speed. Someone on a slow connection stands still for a while
-- and then jumps ahead, and spends what they saved up. Someone who teleports or runs too fast runs out.

local MoveRules = {}

export type Budget = { studs: number, at: number, ahead: number }

local EXTRA = 1.25 -- slopes, pushes, and rounding
local SLACK = 6 -- studs: one step of a character that starts, lands, or is pushed
local LEAST, MOST = 1.2, 3 -- seconds of running that can be saved up

function MoveRules.new(now: number): Budget
	return { studs = SLACK, at = now, ahead = 0 }
end

-- The most a player can have saved up, in studs.
function MoveRules.most(speed: number, ping: number): number
	return speed * EXTRA * math.clamp(LEAST + ping * 3, LEAST, MOST) + SLACK
end

-- Whether this many studs since the last look are possible. If not, nothing is taken off.
function MoveRules.spend(budget: Budget, moved: number, now: number, speed: number, ping: number): boolean
	local earned = (now - budget.at) * speed * EXTRA
	budget.studs = math.min(budget.studs + earned, MoveRules.most(speed, ping))
	budget.ahead -= earned
	budget.at = now
	if moved ~= moved or moved > budget.studs then
		budget.ahead = math.max(0, budget.ahead)
		return false
	end
	budget.studs -= moved
	budget.ahead = math.max(0, budget.ahead + moved)
	return true
end

-- Seconds until a player is no longer ahead of their own speed. Someone who walks is never ahead. Someone who leaps is, for
-- about as long as walking there would have taken, also when the leap arrives in pieces.
function MoveRules.doubt(budget: Budget, now: number, speed: number): number
	return math.max(0, (budget.ahead - SLACK / 2) / (speed * EXTRA) - (now - budget.at))
end

-- Whether someone can have walked this far in this time.
function MoveRules.couldWalk(moved: number, seconds: number, speed: number): boolean
	return moved <= seconds * speed * EXTRA + SLACK
end

-- How far somebody can walk in this time.
function MoveRules.walks(seconds: number, speed: number): number
	return seconds * speed * EXTRA
end

-- How far a player may be from something they touch: its own reach, and what they walk before the server hears of it.
function MoveRules.reach(reach: number, speed: number, ping: number): number
	return reach + math.min(speed * (0.1 + ping * 2), 8)
end

return MoveRules
