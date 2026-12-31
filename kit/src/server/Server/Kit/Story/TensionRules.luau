--!strict
-- The rhythm of fear: quiet, a build-up, a peak, relief. It follows the player who is under the most pressure, and decides only
-- when the monster may come and when it has to go. Never how strong or how fast it is.

export type Phase = "Quiet" | "Build" | "Peak" | "Relief"
export type State = { phase: Phase, since: number, wait: number }
export type Tune = { quiet: number, build: number, peak: number, relief: number }

local TensionRules = {}

-- vector is the same type as Vector3, and also exists outside Roblox, where these rules are tested.
local function point(x: number, y: number, z: number): Vector3
	return (vector.create(x, y, z) :: any) :: Vector3
end

-- Seconds. Starting points: a scare test with real people decides.
TensionRules.TUNE = { quiet = 20, build = 90, peak = 4, relief = 38 } :: Tune
TensionRules.FULL = 0.9 -- the pressure at which a peak begins

local FADE = 1 / 40 -- pressure that goes away each second when nothing happens

function TensionRules.new(now: number): State
	return { phase = "Quiet", since = now, wait = 0 }
end

function TensionRules.fade(pressure: number, dt: number): number
	return math.max(0, pressure - FADE * dt)
end

-- slow stretches the calm parts: for somebody alone, and for Story Mode.
function TensionRules.step(state: State, pressure: number, now: number, slow: number, tune: Tune): string?
	local time = now - state.since
	local function to(phase: Phase, why: string): string
		state.phase, state.since = phase, now
		return `{phase}: {why}`
	end
	if state.phase == "Quiet" then
		return if time >= tune.quiet * slow then to("Build", "it was quiet long enough") else nil
	elseif state.phase == "Build" then
		if pressure >= TensionRules.FULL then
			return to("Peak", "somebody is at the limit")
		end
		return if time >= tune.build then to("Relief", "nothing came of it") else nil
	elseif state.phase == "Peak" then
		return if time >= tune.peak then to("Relief", "the peak is over") else nil
	end
	return if time >= tune.relief * slow and pressure < 0.5 then to("Quiet", "everybody got their breath back") else nil
end

-- "Come" in the build-up, "Leave" in the relief. During the peak it goes on with what it does.
function TensionRules.wish(state: State): string
	return if state.phase == "Build" then "Come" elseif state.phase == "Relief" then "Leave" else "Free"
end

-- The middle of the area a monster is told about: on a coarse grid, so it is never the place of a player.
function TensionRules.area(at: Vector3, cell: number): Vector3
	return point((math.floor(at.X / cell) + 0.5) * cell, at.Y, (math.floor(at.Z / cell) + 0.5) * cell)
end

return TensionRules
