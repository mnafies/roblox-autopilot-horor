--!strict
-- Looks at where characters are, and puts back the ones that ran too fast, teleported, flew, or went through a wall.
-- A device moves its own character, so the server can only judge the result. Being put back is not a punishment: it also
-- happens to an honest player now and then, and costs them a second.
-- A game with Workspace.AuthorityMode = Server does not need this, and it stays off there.
--
-- When the game itself moves a player, it has to say so: MoveCheck.teleport, or MoveCheck.boost for speed.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MoveRules = require(script.Parent.MoveRules)
local perPlayer = require(script.Parent.PerPlayer)
local Suspicion = require(script.Parent.Suspicion)

local EVERY = 0.2 -- seconds
local AIR_TIME = 3 -- seconds without ground, while not falling
local VEHICLE_SPEED = 120 -- studs per second, for players in a seat, unless the seat has an attribute MaxSpeed
local LEAP_TIME = 2.5 -- seconds a leap is remembered; the longest one allowed takes about this long to walk
local TRAIL_TIME = 1.5 -- seconds the way of a player is remembered, for touches that arrive after it
local STRIDE = 2 -- studs of each piece of that way
local FRESH = 12 -- seconds a device has to load a new character that the game moved to its place
local LATE = 4 -- seconds a busy device may still show the place the game moved its player away from
local NEAR = 12 -- studs around that old place, and what they can walk in the meantime
local FALL_FREE = 12 -- studs a player may go up without ground: a jump and a ledge

type State = {
	root: BasePart,
	humanoid: Humanoid,
	good: CFrame, -- the last place that was fine
	sure: CFrame, -- the last place before a leap
	sureAt: number,
	walked: Vector3, -- goes where the player goes, but never faster than walking: a leap leaves it behind
	walkedAt: number,
	from: Vector3, -- where the piece of its way begins that is still being walked
	trail: { { from: Vector3, to: Vector3, at: number } }, -- the pieces before it
	ground: CFrame, -- the last place with something under the feet
	flat: MoveRules.Budget,
	up: MoveRules.Budget,
	airSince: number?,
	airFrom: number,
	settling: number, -- until this moment, the device may not have heard yet that it was put back
	old: { { at: Vector3, since: number, ends: number } }, -- places the game moved them away from, which their device may still show
	boost: number,
	boostUntil: number,
	checking: boolean,
	leaped: boolean, -- ahead of their own speed; rewards wait until that is over
	offences: number,
	free: boolean?, -- the owner, with creator tools
}
local states: { [Player]: State } = {}
local births: { [Player]: { of: Model, at: Vector3 } } = perPlayer() -- characters that were moved before the first look at them

local MoveCheck = {}
MoveCheck.putBack = 0 -- how often, on this server; for tests

local around = OverlapParams.new()
around.RespectCanCollide = true
local ray = RaycastParams.new()
ray.RespectCanCollide = true
ray.IgnoreWater = true

local function refreshFilter()
	local characters = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	around.FilterDescendantsInstances, ray.FilterDescendantsInstances = characters :: any, characters :: any
end

-- Roblox puts a new character into the world and then on its spawn only after CharacterAdded. Whoever moves it before that is
-- undone. Answers whether it is still the character of this player by then.
local function entered(player: Player, character: Model): boolean
	while player.Character == character and not character:IsDescendantOf(workspace) do
		task.wait()
	end
	task.wait()
	task.wait()
	return player.Character == character and character:IsDescendantOf(workspace)
end

local function begin(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not root or not humanoid or not entered(player, character) then
		return
	end
	refreshFilter()
	local now = os.clock()
	local birth = births[player]
	local born = if birth and birth.of == character then birth.at else root.Position
	states[player] = {
		root = root, humanoid = humanoid, good = root.CFrame, sure = root.CFrame, sureAt = now, ground = root.CFrame,
		walked = root.Position, walkedAt = now, from = root.Position, trail = {},
		flat = MoveRules.new(now), up = MoveRules.new(now), airFrom = root.Position.Y, old = { { at = born, since = now, ends = now + FRESH } },
		settling = now + 1.5, boost = 0, boostUntil = 0, checking = false, leaped = false, offences = 0, -- a new character still drops onto its spawn
	}
end

-- The way begins again here.
local function forgetWay(state: State, here: Vector3, now: number)
	state.walked, state.walkedAt, state.from, state.trail = here, now, here, {}
end

-- Lets the trace of a player come after them, at the speed they can walk.
local function follow(state: State, here: Vector3, now: number, speed: number)
	local way = here - state.walked
	local flat = Vector3.new(way.X, 0, way.Z).Magnitude
	state.walked += way * math.min(1, MoveRules.walks(now - state.walkedAt, speed) / math.max(flat, 0.01))
	state.walkedAt = now
	if (state.walked - state.from).Magnitude > STRIDE then
		table.insert(state.trail, { from = state.from, to = state.walked, at = now })
		state.from = state.walked
		while now - state.trail[1].at > TRAIL_TIME do
			table.remove(state.trail, 1)
		end
	end
end

local function speedOf(state: State, now: number): number
	local seat = state.humanoid.SeatPart
	if seat then
		return (seat:GetAttribute("MaxSpeed") :: number?) or VEHICLE_SPEED
	end
	local speed = math.max(state.humanoid.WalkSpeed, 8)
	return if now < state.boostUntil then math.max(speed, state.boost) else speed
end

-- Whether a device shows its player where they were before the game moved them: it has not heard of it yet, or it took a new
-- character over only now and shows it where it was made, or falling from there.
local function isOldPlace(state: State, here: Vector3, now: number, speed: number): boolean
	for i = #state.old, 1, -1 do
		local old = state.old[i]
		if now > old.ends then
			table.remove(state.old, i)
		elseif here.Y < old.at.Y + 8 and ((here - old.at) * Vector3.new(1, 0, 1)).Magnitude < NEAR + math.min(now - old.since, LATE) * speed then
			return true
		end
	end
	return false
end

-- Ground, a ladder, or anything else to hold on to. Moving ground adds its own speed.
local function support(state: State): (boolean, number)
	local position = state.root.Position
	local hit = workspace:Spherecast(position, 0.9, Vector3.new(0, -4.5, 0), ray)
	if hit then
		return true, hit.Instance.AssemblyLinearVelocity.Magnitude
	end
	if #workspace:GetPartBoundsInBox(CFrame.new(position), Vector3.new(5, 6, 5), around) > 0 then
		return true, 0
	end
	local kind = state.humanoid:GetState()
	return kind == Enum.HumanoidStateType.Swimming or state.humanoid.SeatPart ~= nil, 0
end

local function putBack(player: Player, state: State, target: CFrame, kind: string, detail: string)
	local character = state.root.Parent :: Model?
	if not character then
		return
	end
	if state.leaped then
		target = state.sure -- not to where a leap ended: that would be a free ride there
	end
	MoveCheck.putBack += 1
	state.offences += 1
	Suspicion.add(player, kind, 1, detail)
	state.root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(target * state.root.CFrame:ToObjectSpace(character:GetPivot()))
	state.good = target
	forgetWay(state, target.Position, os.clock())
	state.airSince, state.leaped, state.flat.ahead = nil, false, 0
	state.settling = os.clock() + 0.4 + player:GetNetworkPing() * 3
end

-- For the signs, so that whoever reads them can go and look.
local function way(from: Vector3, to: Vector3): string
	return `{math.round(from.X)} {math.round(from.Y)} {math.round(from.Z)} to {math.round(to.X)} {math.round(to.Y)} {math.round(to.Z)}`
end

-- For a step nobody can take. A device that still shows the old place is told again, and that is all.
local function refuse(player: Player, state: State, here: Vector3, kind: string, detail: string)
	local now = os.clock()
	local character = state.root.Parent :: Model?
	if character and isOldPlace(state, here, now, speedOf(state, now)) then
		state.root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(state.good * state.root.CFrame:ToObjectSpace(character:GetPivot()))
		state.settling = now + 0.4 + player:GetNetworkPing() * 3
	else
		putBack(player, state, state.good, kind, `{detail}, {way(state.good.Position, here)}`)
	end
end

-- Whether something solid is between two places. Both ways, because a ray that starts inside a wall does not see it.
local function blocked(from: Vector3, to: Vector3): boolean
	return workspace:Raycast(from, to - from, ray) ~= nil or workspace:Raycast(to, from - to, ray) ~= nil
end

-- A wall between two places. Someone who walked around its corner between two looks also crosses it on paper, so before
-- blaming anyone the paths beside it are tried, and then a real walking route.
local function throughWall(from: Vector3, to: Vector3, studs: number): boolean
	local way = to - from
	if not blocked(from, to) then
		return false
	end
	local side = way:Cross(Vector3.yAxis)
	side = if side.Magnitude > 0.01 then side.Unit * 3 else Vector3.xAxis * 3
	for _, shift in { side, -side, Vector3.new(0, 5, 0) } do
		local a, b = from + shift, to + shift
		if not workspace:Raycast(from, shift, ray) and not workspace:Raycast(a, b - a, ray) and not workspace:Raycast(b, -shift, ray) then
			return false
		end
	end
	local path = PathfindingService:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = true })
	local worked = pcall(path.ComputeAsync, path, from, to)
	if not worked or path.Status ~= Enum.PathStatus.Success then
		return true
	end
	local points, length = path:GetWaypoints(), 0
	for i = 2, #points do
		length += (points[i].Position - points[i - 1].Position).Magnitude
	end
	-- A route to a place inside a wall ends beside that wall. So the ends of the route have to be open to both places.
	local up = Vector3.new(0, 3, 0)
	return length > studs or #points == 0 or blocked(points[1].Position + up, from) or blocked(points[#points].Position + up, to)
end

-- One look at one player. Returns whether they are where they can be.
local function look(player: Player, state: State): boolean
	local now = os.clock()
	local root = state.root
	if state.checking or root.Parent == nil or state.humanoid.Health <= 0 then
		return not state.checking
	end
	if state.free then
		state.good, state.ground, state.airSince = root.CFrame, root.CFrame, nil
		forgetWay(state, root.Position, now)
		return true
	end
	local here = root.Position
	if here ~= here then
		putBack(player, state, state.good, "BadPlace", "not a number")
		return false
	end
	local ping = player:GetNetworkPing()
	local last = state.good.Position
	local step = here - last
	local held, carry = support(state)
	local speed = speedOf(state, now) + carry
	if now < state.settling then
		-- The device may still be showing the old place. That is not a second offence, but it is not trusted either.
		-- Walls count here too, or being put back would be the way through them.
		if step.Magnitude < 8 and not blocked(last, here) then
			state.good = root.CFrame
			forgetWay(state, here, now)
			return true
		end
		return false
	end

	local flat = Vector3.new(step.X, 0, step.Z).Magnitude
	if not MoveRules.spend(state.flat, flat, now, speed, ping) then
		refuse(player, state, here, "TooFar", `{math.round(flat)} studs`)
		return false
	end
	if not MoveRules.spend(state.up, math.max(step.Y, 0), now, math.max(speed, 16), ping) then
		refuse(player, state, here, "TooHigh", `{math.round(step.Y)} studs`)
		return false
	end
	local leaped = MoveRules.doubt(state.flat, now, speed) > 0
	-- On a shaky connection somebody can be a little ahead all the time, so the place may not get old.
	if leaped and (not state.leaped or now - state.sureAt > LEAP_TIME) then
		state.sure, state.sureAt = state.good, now
	end
	state.leaped = leaped
	if step.Magnitude > 0.05 then
		state.checking = true -- finding a route takes a moment
		local wall = throughWall(last, here, MoveRules.most(speed, ping))
		state.checking = false
		if states[player] ~= state then
			return false
		elseif wall then
			refuse(player, state, here, "Wall", "went through")
			return false
		end
	end

	if held then
		state.ground, state.airSince = root.CFrame, nil
	elseif not state.airSince then
		state.airSince, state.airFrom = now, here.Y
	elseif step.Magnitude < 0.05 or now < state.boostUntil then
		state.airSince += EVERY -- frozen in the air is a lost connection, not flying
	elseif now - state.airSince > AIR_TIME and here.Y > state.airFrom - 4 or here.Y > state.airFrom + FALL_FREE + speed * 0.5 then
		putBack(player, state, state.ground, "Flying", `{math.round(now - state.airSince)} seconds`)
		return false
	end
	state.good = root.CFrame
	follow(state, here, now, speed)
	return true
end

-- Whether this player is where the server thinks they can be, checked right now.
function MoveCheck.isTrusted(player: Player): boolean
	if not MoveCheck.isOn() then
		return true
	end
	local state = states[player]
	return state ~= nil and look(player, state)
end

-- Whether a player just walked past this part. After a hole in the connection several touches arrive together, when the character
-- is already past the first things it touched. What counts is the way of the last moment, straight between places without a wall
-- in between. It is the way of a trace that comes after the player at walking speed: leaping somewhere and back hardly moves it.
function MoveCheck.passed(player: Player, part: BasePart, reach: number): boolean
	local state = states[player]
	if not state then
		return false
	end
	local function along(from: Vector3, to: Vector3): boolean
		local way = to - from
		if way.Magnitude < 1 then
			return false
		end
		local beside = from + way * math.clamp((part.Position - from):Dot(way) / way:Dot(way), 0, 1)
		return (part:GetClosestPointOnSurface(beside) - beside).Magnitude <= reach and not blocked(from, to)
	end
	if along(state.walked, state.good.Position) or along(state.from, state.walked) then
		return true
	end
	local now = os.clock()
	for _, piece in state.trail do
		if now - piece.at <= TRAIL_TIME and along(piece.from, piece.to) then
			return true
		end
	end
	return false
end

-- Runs give now, or, after a leap, when the player is no longer ahead of their own speed. A player on a slow connection gets
-- what they picked up a moment later. One who leaps there and away again gets nothing.
function MoveCheck.whenSure(player: Player, give: () -> ())
	local state = states[player]
	if not state or MoveRules.doubt(state.flat, os.clock(), speedOf(state, os.clock())) <= 0 then
		give()
		return
	end
	local offences, from, since = state.offences, state.root.Position, os.clock()
	task.spawn(function()
		repeat
			task.wait(EVERY / 2)
			local now = os.clock()
			local speed, moved = speedOf(state, now), (state.root.Position - from) * Vector3.new(1, 0, 1)
			if states[player] ~= state or state.offences ~= offences or state.humanoid.Health <= 0
				or not MoveRules.couldWalk(moved.Magnitude, now - since, speed) then
				return
			end
		until now - since > LEAP_TIME or (now - since > EVERY * 1.5 and MoveRules.doubt(state.flat, now, speed) <= 0)
		give()
	end)
end

-- Moves a character for the game: to a map, a checkpoint, back from a hole.
function MoveCheck.teleport(player: Player, target: CFrame)
	local character = player.Character
	local state = states[player]
	if not character then
		return
	elseif not character:IsDescendantOf(workspace) then
		task.spawn(function()
			if entered(player, character) then
				MoveCheck.teleport(player, target)
			end
		end)
		return
	end
	local before = character:GetPivot().Position
	local birth = births[player]
	if not state and (not birth or birth.of ~= character) then
		births[player] = { of = character, at = before }
	end
	character:PivotTo(target)
	if state then
		local now = os.clock()
		table.insert(state.old, { at = before, since = now, ends = now + LATE })
		state.good, state.ground, state.airSince, state.leaped = state.root.CFrame, state.root.CFrame, nil, false
		forgetWay(state, target.Position, now)
		state.flat, state.up = MoveRules.new(now), MoveRules.new(now)
		state.settling = now + 0.4 + player:GetNetworkPing() * 3
	end
end

-- No limits at all, until it is switched off or the character is a new one. Only for creator tools, and only the server decides.
function MoveCheck.setFree(player: Player, on: boolean)
	local state = states[player]
	if state then
		state.free = on
		if not on then
			MoveCheck.teleport(player, (player.Character :: Model):GetPivot())
		end
	end
end

-- Allows a higher speed for a while: a dash, a jump pad, a slide.
function MoveCheck.boost(player: Player, speed: number, seconds: number)
	local state = states[player]
	if state then
		state.boost = speed
		state.boostUntil = os.clock() + seconds + player:GetNetworkPing() * 3
	end
end

function MoveCheck.isOn(): boolean
	return workspace.AuthorityMode ~= Enum.AuthorityMode.Server
end

function MoveCheck.start()
	if not MoveCheck.isOn() then
		return
	end
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			states[player] = nil
			begin(player, character)
		end)
		player.CharacterRemoving:Connect(function()
			states[player] = nil
		end)
		if player.Character then
			begin(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < EVERY then
			return
		end
		since = 0
		for player, state in table.clone(states) do
			task.spawn(look, player, state)
		end
	end)
end

return MoveCheck
