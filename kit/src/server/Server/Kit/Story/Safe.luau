--!strict
-- Rooms where nothing bad ever happens: parts with the tag KitSafe that fill the room, without collision. No monster gets in,
-- none looks in, and no scare plays there.

local CollectionService = game:GetService("CollectionService")

local Safe = {}
Safe.LABEL = "KitSafe"

function Safe.inside(part: BasePart, at: Vector3, more: number?): boolean
	local here, half, extra = part.CFrame:PointToObjectSpace(at), part.Size / 2, more or 0
	return math.abs(here.X) <= half.X + extra and math.abs(here.Y) <= half.Y + extra and math.abs(here.Z) <= half.Z + extra
end

-- The safe room at this place, or nil. more: studs around it that count too.
function Safe.at(at: Vector3, more: number?): BasePart?
	for _, part in CollectionService:GetTagged(Safe.LABEL) do
		if part:IsA("BasePart") and Safe.inside(part, at, more) then
			return part
		end
	end
	return nil
end

function Safe.start()
	local function follow(part: Instance)
		if part:IsA("BasePart") and not part:FindFirstChildOfClass("PathfindingModifier") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			local modifier = Instance.new("PathfindingModifier") -- walks around it, see Monster
			modifier.Label = Safe.LABEL
			modifier.Parent = part
		end
	end
	CollectionService:GetInstanceAddedSignal(Safe.LABEL):Connect(follow)
	for _, part in CollectionService:GetTagged(Safe.LABEL) do
		follow(part)
	end
end

return Safe
