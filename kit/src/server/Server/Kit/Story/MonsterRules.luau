--!strict
-- How a monster decides. It is given what it saw and heard, and what the director wants, and nothing else: there is no way in
-- here to ask where a player is. Numbers and tables only, so every decision can be tested without a world.

export type Mood = "Far" | "Search" | "Suspicious" | "Chase"
export type Senses = {
	seen: { who: any, at: Vector3, sure: number }?, -- sure: how much surer it gets, per second
	heard: { at: Vector3, part: number, kind: string }?, -- part: 0 to 1, how clearly
}
export type Order = { kind: string, at: Vector3?, radius: number? } -- "Come" with an area, "Leave", or "Free"
export type Tune = {
	tell: number, -- seconds between the first sign of a chase and the first moment it can hurt
	lose: number, -- seconds without sight until it only knows the last place
	search: number, -- seconds it looks around there
	chase: number, -- the longest chase
	rest: number, -- seconds it stays away after it caught somebody or gave up
	near: number, -- studs that count as "there"
}
export type Brain = {
	mood: Mood, since: number, sure: number, target: Vector3?, who: any, seenAt: number, strikeAt: number, awayUntil: number, blindUntil: number,
	goal: Vector3?, goalAt: number, circle: number, source: string,
}
export type Decision = { goal: Vector3?, fast: boolean, strike: any, change: string? }

local MonsterRules = {}

-- vector is the same type as Vector3, and also exists outside Roblox, where these rules are tested.
local function point(x: number, y: number, z: number): Vector3
	return (vector.create(x, y, z) :: any) :: Vector3
end

local function apart(a: Vector3, b: Vector3): number
	return vector.magnitude(((a - b) :: any) :: vector)
end

MonsterRules.TUNE = { tell = 2.5, lose = 3, search = 22, chase = 30, rest = 25, near = 5 } :: Tune

-- The same monster, for these players. Somebody alone, Story Mode, and a group that failed three times get longer signs and
-- longer rests. Nobody is told, and it never gets harder than the game made it.
function MonsterRules.tune(tune: Tune, alone: boolean, story: boolean, tries: number): Tune
	local kind = (if alone then 1.25 else 1) * (if story then 1.5 else 1) * (if tries >= 3 then 1.3 else 1)
	return {
		tell = tune.tell * kind, rest = tune.rest * kind, lose = tune.lose / (if story then 1.5 else 1), search = tune.search / (if story then 1.5 else 1),
		chase = tune.chase / (if story then 1.8 else 1), near = tune.near,
	}
end

-- A place like this one, but not right at a place where players have to come.
function MonsterRules.keepOff(at: Vector3, places: { Vector3 }, radius: number): Vector3
	for _, place in places do
		local far = apart(at, place)
		if far < radius then
			local way = if far < 0.1 then point(1, 0, 0) else (at - place) / far
			at = place + way * radius
		end
	end
	return at
end

function MonsterRules.new(): Brain
	return {
		mood = "Far", since = 0, sure = 0, target = nil, who = nil, seenAt = -math.huge, strikeAt = math.huge, awayUntil = 0, blindUntil = 0,
		goal = nil, goalAt = -math.huge, circle = 0, source = "",
	}
end

local function become(brain: Brain, mood: Mood, now: number, why: string): string
	brain.mood, brain.since, brain.goal, brain.goalAt = mood, now, nil, -math.huge
	brain.source = why
	return `{mood}: {why}`
end

-- The next spot around a place. It walks around it, and does not stand on it.
local function around(brain: Brain, at: Vector3, radius: number): Vector3
	brain.circle += 2.4
	local far = radius * (0.45 + 0.5 * math.abs(math.sin(brain.circle * 1.7)))
	return at + point(math.cos(brain.circle) * far, 0, math.sin(brain.circle) * far)
end

-- For somebody who was caught or who gets a new start: it goes away, and notices nothing for a while.
function MonsterRules.sendAway(brain: Brain, now: number, seconds: number, why: string): string
	brain.sure, brain.target, brain.who, brain.strikeAt = 0, nil, nil, math.huge
	brain.awayUntil, brain.blindUntil = now + seconds, now + seconds
	return become(brain, "Far", now, why)
end

function MonsterRules.step(brain: Brain, senses: Senses, order: Order, here: Vector3, now: number, dt: number, tune: Tune): Decision
	local change: string? = nil
	local blind = now < brain.blindUntil
	-- On its way out it does not turn around for every sound. Only somebody right in front of it still counts.
	local going = order.kind == "Leave"
	local seen, heard = if blind then nil else senses.seen, if blind or going then nil else senses.heard

	if seen then
		brain.sure = math.min(1.2, brain.sure + seen.sure * dt)
		brain.seenAt = now
	else
		brain.sure = math.max(0, brain.sure - dt / 6)
	end

	if brain.mood == "Chase" then
		if seen then
			brain.target, brain.who = seen.at, seen.who
		end
		if now - brain.since > tune.chase or (order.kind == "Leave" and now - brain.seenAt > 1) then
			change = MonsterRules.sendAway(brain, now, tune.rest, "lets go")
		elseif now - brain.seenAt > tune.lose then
			change = become(brain, "Search", now, "lost sight")
		end
	elseif seen and brain.sure >= 1 then
		brain.target, brain.who, brain.strikeAt = seen.at, seen.who, now + tune.tell
		change = become(brain, "Chase", now, "sure of what it sees")
	elseif seen and brain.sure >= 0.3 and brain.mood ~= "Suspicious" and not going then
		brain.target = seen.at
		change = become(brain, "Suspicious", now, "saw something")
	elseif seen and brain.mood == "Suspicious" then
		brain.target, brain.since = seen.at, now
	elseif heard and (brain.mood ~= "Suspicious" or heard.part > 0.5) then
		brain.target = heard.at
		if brain.mood == "Suspicious" then
			brain.since, brain.goal = now, nil
		else
			change = become(brain, "Suspicious", now, `heard {heard.kind}`)
		end
	elseif brain.mood == "Suspicious" and brain.target and (apart(here, brain.target) < tune.near or now - brain.since > 9) then
		change = become(brain, "Search", now, "found nothing there")
	elseif brain.mood == "Search" and (order.kind == "Leave" or now - brain.since > tune.search) then
		brain.target = nil
		brain.awayUntil = now + (if order.kind == "Leave" then tune.rest else 0)
		change = become(brain, "Far", now, if order.kind == "Leave" then "the director sends it away" else "gives up")
	elseif brain.mood == "Suspicious" and order.kind == "Leave" then
		brain.awayUntil = now + tune.rest
		change = become(brain, "Far", now, "the director sends it away")
	elseif brain.mood == "Far" and order.kind == "Come" and order.at and now >= brain.awayUntil then
		brain.target = nil
		change = become(brain, "Search", now, "the director names an area")
	end

	local decision: Decision = { goal = nil, fast = brain.mood == "Chase", strike = nil, change = change }
	if brain.mood == "Chase" then
		decision.goal = brain.target
		if seen and now >= brain.strikeAt then
			decision.strike = seen.who
		end
	elseif brain.mood == "Suspicious" then
		decision.goal = brain.target
	elseif brain.mood == "Search" then
		local middle, radius = brain.target or order.at, if brain.target then 18 else (order.radius or 40)
		if middle and (not brain.goal or apart(here, brain.goal) < tune.near or now - brain.goalAt > 7) then
			brain.goal, brain.goalAt = around(brain, middle, radius), now
		end
		decision.goal = brain.goal
	end
	return decision
end

return MonsterRules
