--!strict
-- Gestures for R15, written as poses, so they need no uploaded animation. In a story without chat they are how friends talk, so
-- each one has to be read from its outline, in the dark, in one look.
-- Each step is: seconds, then turns in degrees (X, Y, Z) for a joint. Arms and legs turn around their own shoulder or hip.
--   Arms, X: 90 is straight ahead, 180 is up. Z: away from the body.  Elbow, X: bends the forearm up.  Knee, X: below 0 bends it.
--   Body, Chest and Head: X above 0 leans back or looks up, Y turns, Z leans.  Lift moves the whole body up, in studs.

export type Turn = { number }
export type Step = {
	at: number, RightArm: Turn?, LeftArm: Turn?, RightElbow: Turn?, LeftElbow: Turn?, RightHand: Turn?, LeftHand: Turn?,
	RightLeg: Turn?, LeftLeg: Turn?, RightKnee: Turn?, LeftKnee: Turn?, Head: Turn?, Chest: Turn?, Body: Turn?, Lift: number?,
}
export type Pose = { label: string, icon: string, loop: boolean?, hold: boolean?, steps: { Step } }

local REST = { 0, 0, 0 }

local Poses: { [string]: Pose } = {
	Wave = {
		label = "Wave", icon = "👋",
		steps = {
			{ at = 0 },
			{ at = 0.3, RightArm = { 140, 0, 24 }, RightElbow = { 40, 0, 0 }, Chest = { 0, 6, -4 }, Head = { 0, 0, -6 } },
			{ at = 0.5, RightArm = { 140, 0, 40 }, RightElbow = { 40, 0, 20 }, Chest = { 0, 6, -4 }, Head = { 0, 0, -6 } },
			{ at = 0.7, RightArm = { 140, 0, 20 }, RightElbow = { 40, 0, -14 }, Chest = { 0, 6, -4 }, Head = { 0, 0, -6 } },
			{ at = 0.9, RightArm = { 140, 0, 40 }, RightElbow = { 40, 0, 20 }, Chest = { 0, 6, -4 }, Head = { 0, 0, -6 } },
			{ at = 1.25 },
		},
	},
	Point = {
		label = "Look there", icon = "👉",
		steps = {
			{ at = 0 },
			{ at = 0.12, RightArm = { 30, 0, 0 }, RightElbow = { 80, 0, 0 }, Chest = { 0, -8, 0 } },
			{ at = 0.3, RightArm = { 92, 0, 0 }, Chest = { -4, 14, 0 }, Head = { 0, -10, 0 } },
			{ at = 1.8, RightArm = { 90, 0, 0 }, Chest = { -4, 14, 0 }, Head = { 0, -10, 0 } },
			{ at = 2.1 },
		},
	},
	Hush = {
		label = "Quiet", icon = "🤫",
		steps = {
			{ at = 0 },
			{ at = 0.3, RightArm = { 62, 0, -18 }, RightElbow = { 112, 0, 0 }, Chest = { -8, 0, 0 }, Head = { -4, 0, 0 }, LeftArm = { 24, 0, 12 }, LeftElbow = { 40, 0, 0 } },
			{ at = 1.9, RightArm = { 62, 0, -18 }, RightElbow = { 112, 0, 0 }, Chest = { -10, 0, 0 }, Head = { -4, 0, 0 }, LeftArm = { 20, 0, 14 }, LeftElbow = { 46, 0, 0 } },
			{ at = 2.2 },
		},
	},
	Come = {
		label = "Come", icon = "🫴",
		steps = {
			{ at = 0 },
			{ at = 0.3, RightArm = { 85, 0, 14 }, Chest = { -4, 10, 0 } },
			{ at = 0.55, RightArm = { 72, 0, 10 }, RightElbow = { 95, 0, 0 }, Chest = { 2, 4, 0 } },
			{ at = 0.8, RightArm = { 85, 0, 14 }, RightElbow = { 12, 0, 0 }, Chest = { -4, 10, 0 } },
			{ at = 1.05, RightArm = { 72, 0, 10 }, RightElbow = { 95, 0, 0 }, Chest = { 2, 4, 0 } },
			{ at = 1.4 },
		},
	},
	Stop = {
		label = "Wait", icon = "✋",
		steps = {
			{ at = 0 },
			{ at = 0.2, RightArm = { 88, 0, 4 }, RightHand = { 70, 0, 0 }, Chest = { 3, 8, 0 } },
			{ at = 1.7, RightArm = { 86, 0, 4 }, RightHand = { 72, 0, 0 }, Chest = { 3, 8, 0 } },
			{ at = 2 },
		},
	},
	Nod = {
		label = "Yes", icon = "👍",
		steps = {
			{ at = 0 },
			{ at = 0.2, Head = { -24, 0, 0 }, Chest = { -5, 0, 0 }, RightArm = { 52, 0, 4 }, RightElbow = { 58, 0, 0 } },
			{ at = 0.42, Head = { 6, 0, 0 }, RightArm = { 52, 0, 4 }, RightElbow = { 58, 0, 0 } },
			{ at = 0.64, Head = { -24, 0, 0 }, Chest = { -5, 0, 0 }, RightArm = { 52, 0, 4 }, RightElbow = { 58, 0, 0 } },
			{ at = 1 },
		},
	},
	Brave = { -- the last step stays, for photos
		label = "Brave", icon = "⭐", hold = true,
		steps = {
			{ at = 0 },
			{ at = 0.35, RightArm = { -18, 0, 42 }, RightElbow = { 84, 0, -40 }, LeftArm = { -18, 0, 42 }, LeftElbow = { 84, 0, -40 }, Chest = { 5, 10, 0 }, Head = { 3, -8, 0 }, RightLeg = { 0, 0, 9 }, LeftLeg = { 0, 0, 9 } },
		},
	},
}

local module = {}
module.list = Poses
-- Which part each joint moves.
module.PARTS = {
	RightArm = "RightUpperArm", LeftArm = "LeftUpperArm", RightElbow = "RightLowerArm", LeftElbow = "LeftLowerArm", RightHand = "RightHand", LeftHand = "LeftHand",
	RightLeg = "RightUpperLeg", LeftLeg = "LeftUpperLeg", RightKnee = "RightLowerLeg", LeftKnee = "LeftLowerLeg", Head = "Head", Chest = "UpperTorso", Body = "LowerTorso",
} :: { [string]: string }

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
