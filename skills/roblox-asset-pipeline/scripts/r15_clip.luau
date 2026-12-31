--!strict
-- Turns a module written by r15_anim.py into a KeyframeSequence. Run it in Edit, through the Studio MCP.

local TREE = {
	HumanoidRootPart = { "LowerTorso" },
	LowerTorso = { "UpperTorso", "RightUpperLeg", "LeftUpperLeg" },
	UpperTorso = { "Head", "RightUpperArm", "LeftUpperArm" },
	RightUpperArm = { "RightLowerArm" },
	RightLowerArm = { "RightHand" },
	LeftUpperArm = { "LeftLowerArm" },
	LeftLowerArm = { "LeftHand" },
	RightUpperLeg = { "RightLowerLeg" },
	RightLowerLeg = { "RightFoot" },
	LeftUpperLeg = { "LeftLowerLeg" },
	LeftLowerLeg = { "LeftFoot" },
}

return function(data: any): KeyframeSequence
	local clip = Instance.new("KeyframeSequence")
	clip.Name, clip.Loop, clip.Priority = data.name, data.loop, (Enum.AnimationPriority :: any)[data.priority]
	for _, frame in data.frames do
		local key = Instance.new("Keyframe")
		key.Time = frame[1]
		local function add(name: string, to: Instance)
			local pose = Instance.new("Pose")
			local v = frame[2][name]
			pose.Name, pose.Weight = name, if v then 1 else 0
			pose.EasingStyle = Enum.PoseEasingStyle.Linear
			if v then
				pose.CFrame = CFrame.new(v[1], v[2], v[3], v[4], v[5], v[6], v[7])
			end
			pose.Parent = to
			for _, child in TREE[name] or {} do
				add(child, pose)
			end
		end
		add("HumanoidRootPart", key)
		for _, mark in data.marks do
			if math.abs(mark[1] - frame[1]) < 0.001 then
				local marker = Instance.new("KeyframeMarker")
				marker.Name, marker.Value = mark[2], mark[3]
				marker.Parent = key
			end
		end
		key.Parent = clip
	end
	return clip
end
