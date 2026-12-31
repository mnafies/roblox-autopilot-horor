--!strict
-- Gestures for R6, written as poses, so they need no uploaded animation. An R6 body has six parts: the life comes from
-- clear poses, a small wind-up, and turning the whole body.
-- Each step is: seconds, then turns in degrees (X, Y, Z) for a joint. Arms and legs turn around their own shoulder or hip.
--   Arms, X: 90 is straight ahead, 180 is up. Z: away from the body.  Body and Head: X nods, Y turns, Z leans.
--   Lift moves the whole body up, in studs.

export type Turn = { number }
export type Step = { at: number, RightArm: Turn?, LeftArm: Turn?, RightLeg: Turn?, LeftLeg: Turn?, Head: Turn?, Body: Turn?, Lift: number? }
export type Pose = { label: string, icon: string, loop: boolean?, hold: boolean?, steps: { Step } }

local REST = { 0, 0, 0 }

local Poses: { [string]: Pose } = {
	Wave = {
		label = "Wave", icon = "👋",
		steps = {
			{ at = 0 },
			{ at = 0.12, RightArm = { -15, 0, 5 }, Body = { 0, 0, 2 } },
			{ at = 0.34, RightArm = { 175, 0, 14 }, Body = { 0, 8, -5 }, Head = { 0, 0, -8 } },
			{ at = 0.54, RightArm = { 172, 0, 42 }, Body = { 0, 8, -5 }, Head = { 0, 0, -8 } },
			{ at = 0.74, RightArm = { 175, 0, 8 }, Body = { 0, 8, -5 }, Head = { 0, 0, -8 } },
			{ at = 0.94, RightArm = { 172, 0, 42 }, Body = { 0, 8, -5 }, Head = { 0, 0, -8 } },
			{ at = 1.14, RightArm = { 175, 0, 8 }, Body = { 0, 8, -5 }, Head = { 0, 0, -8 } },
			{ at = 1.5 },
		},
	},
	Cheer = {
		label = "Cheer", icon = "🎉",
		steps = {
			{ at = 0 },
			{ at = 0.16, RightArm = { -30, 0, 8 }, LeftArm = { -30, 0, 8 }, Body = { 12, 0, 0 }, Lift = -0.15 },
			{ at = 0.36, RightArm = { 178, 0, 26 }, LeftArm = { 178, 0, 26 }, Body = { -8, 0, 0 }, Head = { -14, 0, 0 }, RightLeg = { -14, 0, 8 }, LeftLeg = { -14, 0, 8 }, Lift = 1.1 },
			{ at = 0.58, RightArm = { 160, 0, 16 }, LeftArm = { 160, 0, 16 }, Lift = 0 },
			{ at = 0.78, RightArm = { 178, 0, 30 }, LeftArm = { 178, 0, 30 }, Body = { -8, 0, 0 }, Head = { -14, 0, 0 }, RightLeg = { -14, 0, 8 }, LeftLeg = { -14, 0, 8 }, Lift = 1.1 },
			{ at = 1, RightArm = { 160, 0, 16 }, LeftArm = { 160, 0, 16 }, Lift = 0 },
			{ at = 1.35 },
		},
	},
	Point = {
		label = "Point", icon = "👉",
		steps = {
			{ at = 0 },
			{ at = 0.14, RightArm = { -20, 0, 0 }, Body = { 0, -10, 0 } },
			{ at = 0.3, RightArm = { 94, 0, 0 }, Body = { 4, 16, 0 }, Head = { 0, -12, 0 }, LeftLeg = { 12, 0, 0 } },
			{ at = 1.3, RightArm = { 90, 0, 0 }, Body = { 4, 14, 0 }, Head = { 0, -10, 0 }, LeftLeg = { 12, 0, 0 } },
			{ at = 1.6 },
		},
	},
	HighFive = {
		label = "High five", icon = "🙏",
		steps = {
			{ at = 0 },
			{ at = 0.16, RightArm = { -35, 0, 10 }, Body = { 0, -14, 0 } },
			{ at = 0.34, RightArm = { 150, 0, 4 }, Body = { 6, 14, 0 }, Lift = 0.25 },
			{ at = 0.62, RightArm = { 142, 0, 4 }, Body = { 3, 10, 0 }, Lift = 0 },
			{ at = 0.95 },
		},
	},
	Dance = {
		label = "Dance", icon = "🕺", loop = true,
		steps = {
			{ at = 0, RightArm = { 100, 0, 20 }, LeftArm = { 20, 0, 24 }, Body = { 0, 18, 7 }, Head = { 0, -14, -6 }, RightLeg = { 14, 0, 6 }, LeftLeg = { -8, 0, 4 }, Lift = 0.05 },
			{ at = 0.25, RightArm = { 60, 0, 34 }, LeftArm = { 60, 0, 34 }, Body = { 6, 0, 0 }, Lift = -0.12 },
			{ at = 0.5, RightArm = { 20, 0, 24 }, LeftArm = { 100, 0, 20 }, Body = { 0, -18, -7 }, Head = { 0, 14, 6 }, RightLeg = { -8, 0, 4 }, LeftLeg = { 14, 0, 6 }, Lift = 0.05 },
			{ at = 0.75, RightArm = { 170, 0, 20 }, LeftArm = { 170, 0, 20 }, Body = { -5, 0, 0 }, Head = { -8, 0, 0 }, Lift = 0.3 },
			{ at = 1, RightArm = { 100, 0, 20 }, LeftArm = { 20, 0, 24 }, Body = { 0, 18, 7 }, Head = { 0, -14, -6 }, RightLeg = { 14, 0, 6 }, LeftLeg = { -8, 0, 4 }, Lift = 0.05 },
		},
	},
	Hero = { -- the last step stays, for photos
		label = "Hero", icon = "⭐", hold = true,
		steps = {
			{ at = 0 },
			{ at = 0.14, RightArm = { -20, 0, 6 }, LeftArm = { -20, 0, 6 }, Lift = -0.1 },
			{ at = 0.34, RightArm = { 172, 0, 18 }, LeftArm = { -14, 0, 36 }, Body = { -4, 14, 0 }, Head = { -6, -10, 0 }, RightLeg = { 0, 0, 14 }, LeftLeg = { 0, 0, 14 } },
		},
	},
}

local module = {}
module.list = Poses
module.JOINTS = { "RightArm", "LeftArm", "RightLeg", "LeftLeg", "Head", "Body" }

local function ease(t: number): number
	return t * t * (3 - 2 * t)
end

-- The turn of one joint at a moment, and whether the gesture is over.
function module.length(pose: Pose): number
	return pose.steps[#pose.steps].at
end

function module.at(pose: Pose, joint: string, seconds: number): Turn
	local steps, length = pose.steps, module.length(pose)
	local t = if pose.loop then seconds % length else math.min(seconds, length)
	for i = 2, #steps do
		local a, b = steps[i - 1], steps[i]
		if t <= b.at then
			local from: Turn, to: Turn = (a :: any)[joint] or REST, (b :: any)[joint] or REST
			local part = ease((t - a.at) / (b.at - a.at))
			return { from[1] + (to[1] - from[1]) * part, from[2] + (to[2] - from[2]) * part, from[3] + (to[3] - from[3]) * part }
		end
	end
	return REST
end

function module.lift(pose: Pose, seconds: number): number
	local steps, length = pose.steps, module.length(pose)
	local t = if pose.loop then seconds % length else math.min(seconds, length)
	for i = 2, #steps do
		local a, b = steps[i - 1], steps[i]
		if t <= b.at then
			local from, to = a.Lift or 0, b.Lift or 0
			return from + (to - from) * ease((t - a.at) / (b.at - a.at))
		end
	end
	return 0
end

return module
