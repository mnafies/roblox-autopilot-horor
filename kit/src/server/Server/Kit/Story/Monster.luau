--!strict
-- The body of a monster, on the server: its eyes and ears, its way through the world, and what happens to whoever it catches.
-- What it does next comes from MonsterRules, out of what it saw and heard here. Everything is written down in Monster.log, so
-- it can be shown that it never knew more than it should.
--
-- Monster.spawn(name, model): name is one of GameConfig.monsters. The model has a Humanoid and a HumanoidRootPart; its looks,
-- its movements and its story belong to the game. Devices read its attributes: Mood (Far, Search, Suspicious, Chase) and Tell,
-- the moment of workspace:GetServerTimeNow() from which on it can hurt somebody.
--
-- Parts in the world: KitMonsterSpot, places out of the way where it may begin and wait. KitMustVisit, places players have to
-- come to: it does not hang around them. KitSafe, where it never goes.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(script.Parent.Chapters)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Director = require(script.Parent.Director)
local Downed = require(script.Parent.Downed)
local Hiding = require(script.Parent.Hiding)
local Lamp = require(script.Parent.Lamp)
local MonsterRules = require(script.Parent.MonsterRules)
local Noise = require(script.Parent.Noise)
local Safe = require(script.Parent.Safe)
local SenseRules = require(script.Parent.SenseRules)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Stance = require(script.Parent.Stance)

local EVERY = 0.1 -- seconds between two thoughts
local FAR_AWAY, UNSEEN = 60, 45 -- studs from everybody: for a new start, and for coming from another side
local GRACE = 10 -- seconds after a new start in which it notices nothing
local KEEP_OFF = 14 -- studs from a KitMustVisit part
local LOOK_IN = 9 -- studs at which it looks into a hiding place it knows about

type Entry = { at: number, name: string, what: string, away: number?, angle: number?, clear: number?, waited: number? }
type Def = { walk: number, run: number, reach: number?, eyes: SenseRules.Eyes?, tune: MonsterRules.Tune?, radius: number?, height: number? }
export type Monster = {
	name: string, def: Def, model: Model, root: BasePart, humanoid: Humanoid, brain: MonsterRules.Brain, saw: { [Player]: number },
	heard: { at: Vector3, part: number, kind: string }?, way: { PathWaypoint }?, step: number, wayTo: Vector3?, wayAt: number, finding: boolean,
	retreat: Vector3?, tellAt: number, stillAt: Vector3, stillSince: number,
}

local Monster = {}
Monster.caught = Signal.new() -- (player, name, what became of them)
Monster.changed = Signal.new() -- (name, mood, why)
Monster.log = {} :: { Entry }
Monster.list = {} :: { Monster }

local ray = RaycastParams.new()
ray.RespectCanCollide = true
ray.IgnoreWater = true

local function note(monster: Monster, what: string, more: { [string]: number }?)
	local entry: any = { at = math.round(os.clock() * 10) / 10, name = monster.name, what = what }
	for key, value in more or {} do
		entry[key] = math.round(value * 100) / 100
	end
	table.insert(Monster.log, entry)
	if #Monster.log > 300 then
		table.remove(Monster.log, 1)
	end
end

local function refreshFilter()
	local skip: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	for _, monster in Monster.list do
		table.insert(skip, monster.model)
	end
	ray.FilterDescendantsInstances = skip
end

-- Glass does not hide anybody.
local function sight(from: Vector3, to: Vector3): boolean
	for _ = 1, 3 do
		local hit = workspace:Raycast(from, to - from, ray)
		if not hit then
			return true
		elseif hit.Instance.Transparency < 0.6 then
			return false
		end
		from = hit.Position + (to - from).Unit * 0.5
	end
	return false
end

local function wallsBetween(from: Vector3, to: Vector3): number
	local count = 0
	for _ = 1, 3 do
		local way = to - from
		local hit = if way.Magnitude > 1 then workspace:Raycast(from, way, ray) else nil
		if not hit then
			break
		end
		count += 1
		from = hit.Position + way.Unit * 2
		if (to - from):Dot(way) <= 0 then
			break
		end
	end
	return count
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function eyesOf(monster: Monster): Vector3
	local head = monster.model:FindFirstChild("Head") :: BasePart?
	return if head then head.Position else monster.root.Position + Vector3.new(0, 2, 0)
end

---------------------------------------------------------------- places

-- Whether anybody of the group could be looking at this place.
local function inView(at: Vector3): boolean
	for _, player in Players:GetPlayers() do
		local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
		if head and sight(head.Position, at) then
			return true
		end
	end
	return false
end

-- A KitMonsterSpot that is far enough from everybody and that nobody sees. near: the best one is close to this, or else the
-- furthest one from the group.
local function spot(least: number, near: Vector3?): CFrame?
	local best: CFrame?, bestScore = nil, -math.huge
	for _, part in CollectionService:GetTagged("KitMonsterSpot") do
		if part:IsA("BasePart") then
			local nearest = math.huge
			for _, player in Players:GetPlayers() do
				local root = rootOf(player)
				if root then
					nearest = math.min(nearest, (root.Position - part.Position).Magnitude)
				end
			end
			local score = if near then -(near - part.Position).Magnitude else math.min(nearest, 1000)
			if nearest >= least and score > bestScore and not inView(part.Position + Vector3.new(0, 3, 0)) then
				best, bestScore = part.CFrame, score
			end
		end
	end
	return best
end

local function put(monster: Monster, at: CFrame)
	local up = monster.humanoid.HipHeight + monster.root.Size.Y / 2
	monster.model:PivotTo(CFrame.new(at.Position + Vector3.new(0, up, 0)) * at.Rotation)
	monster.root.AssemblyLinearVelocity = Vector3.zero
	monster.way, monster.wayTo = nil, nil
end

---------------------------------------------------------------- walking

local function crossesSafe(from: Vector3, to: Vector3): boolean
	local way = to - from
	for part = 0, 1, math.max(0.08, 4 / math.max(way.Magnitude, 4)) do
		if Safe.at(from + way * part, 1) then
			return true
		end
	end
	return false
end

-- Nothing in between, and a floor half way.
local function isOpen(monster: Monster, to: Vector3): boolean
	local from = monster.root.Position
	local way = (to - from) * Vector3.new(1, 0, 1)
	if way.Magnitude > 45 or math.abs(to.Y - from.Y) > 3 or crossesSafe(from, to) then
		return false
	elseif way.Magnitude < 1 then
		return true
	end
	return workspace:Blockcast(CFrame.lookAlong(from, way), Vector3.new(2, 3, 1), way, ray) == nil and workspace:Raycast(from + way / 2, Vector3.new(0, -8, 0), ray) ~= nil
end

local function walk(monster: Monster, goal: Vector3?, speed: number)
	local root, humanoid = monster.root, monster.humanoid
	humanoid.WalkSpeed = speed
	if not goal then
		monster.way = nil
		humanoid:MoveTo(root.Position)
		return
	end
	if isOpen(monster, goal) then
		monster.way, monster.wayTo = nil, nil
		humanoid:MoveTo(goal)
		return
	end
	local now = os.clock()
	if not monster.finding and now - monster.wayAt > 0.5 and (not monster.way or not monster.wayTo or (monster.wayTo - goal).Magnitude > 4) then
		monster.finding, monster.wayAt = true, now
		task.spawn(function()
			local path = PathfindingService:CreatePath({
				AgentRadius = monster.def.radius or 2, AgentHeight = monster.def.height or 6, AgentCanJump = false, WaypointSpacing = 5,
				Costs = { [Safe.LABEL] = math.huge },
			})
			local worked = pcall(path.ComputeAsync, path, root.Position, goal)
			monster.finding = false
			if worked and path.Status == Enum.PathStatus.Success then
				monster.way, monster.step, monster.wayTo = path:GetWaypoints(), 2, goal
			else
				monster.way, monster.wayTo = nil, nil
				monster.brain.goal = nil -- another place, then
			end
		end)
	end
	local way = monster.way
	if way then
		while way[monster.step] and ((way[monster.step].Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude < 2.5 do
			monster.step += 1
		end
		local next = way[monster.step]
		if next then
			humanoid:MoveTo(next.Position)
		end
	end
end

---------------------------------------------------------------- senses

local function look(monster: Monster, now: number): (MonsterRules.Senses, { [string]: number }?)
	local from, ahead = eyesOf(monster), monster.root.CFrame.LookVector
	local eyes = monster.def.eyes or SenseRules.EYES
	if workspace:GetAttribute("KitStoryMode") then
		eyes = { range = eyes.range * 0.75, angle = eyes.angle, seconds = eyes.seconds * 1.5 }
	end
	local best: any, proof: { [string]: number }?, sure = nil, nil, 0
	for _, player in Players:GetPlayers() do
		local root, character = rootOf(player), player.Character
		if not root or not character or not Downed.inPlay(player) or Safe.at(root.Position) then
			continue
		end
		local away, at = (root.Position - from).Magnitude, root.Position
		local found, angle, clear = 0, 0, 0
		if player:GetAttribute("Hidden") then
			-- It looks into a hiding place only when it has a reason to, and it takes a moment: time to get out.
			if Hiding.isKnown(player) and away < LOOK_IN and monster.brain.mood ~= "Far" then
				found, clear, at = 0.5, 1, Hiding.front(player) or at
			end
		elseif away < eyes.range * 1.4 then
			local flat = (root.Position - from) * Vector3.new(1, 0, 1)
			angle = if flat.Magnitude < 0.5 then 0 else math.deg(ahead:Angle(flat))
			local head = character:FindFirstChild("Head") :: BasePart?
			for _, part in { if head then head.Position else root.Position, root.Position, root.Position - Vector3.new(0, 1.8, 0) } do
				if sight(from, part) then
					clear += 1 / 3
				end
			end
			found = SenseRules.sees(eyes, away, angle, clear, Lamp.isOn(player), Stance.of(player) == "Low")
		end
		if found > 0 then
			monster.saw[player] = now
		end
		if found > sure then
			best, sure, proof = { who = player, at = at, sure = found }, found, { away = away, angle = angle, clear = clear }
		end
	end
	local heard = monster.heard
	monster.heard = nil
	return { seen = best, heard = heard }, proof
end

local function hear(monster: Monster, sound: Noise.Sound)
	if sound.who and (not Downed.inPlay(sound.who) and sound.kind ~= "Help") then
		return
	end
	local ears = eyesOf(monster)
	local away = (sound.at - ears).Magnitude
	if away >= sound.range or Safe.at(sound.at) then
		return
	end
	local part = SenseRules.hears(sound.range, away, wallsBetween(ears, sound.at))
	if part > 0 and (not monster.heard or part > monster.heard.part) then
		monster.heard = { at = sound.at, part = part, kind = sound.kind }
	end
end

---------------------------------------------------------------- one thought

local function show(monster: Monster, change: string, proof: { [string]: number }?)
	monster.model:SetAttribute("Mood", monster.brain.mood)
	note(monster, change, proof)
	Monster.changed:Fire(monster.name, monster.brain.mood, monster.brain.source)
end

local function sendAway(monster: Monster, seconds: number, why: string)
	show(monster, MonsterRules.sendAway(monster.brain, os.clock(), seconds, why))
	monster.model:SetAttribute("Tell", nil)
	monster.retreat = nil
end

local function think(monster: Monster, dt: number)
	local now, brain, root = os.clock(), monster.brain, monster.root
	local tune = MonsterRules.tune(monster.def.tune or MonsterRules.TUNE, #Players:GetPlayers() < 2, workspace:GetAttribute("KitStoryMode") == true, Chapters.tries)
	local senses, proof = look(monster, now)
	local before = brain.mood

	-- Whoever reaches a safe room is safe. It turns away at once, and does not stand at the door.
	local prey = if before == "Chase" then brain.who and rootOf(brain.who) else nil
	if prey and Safe.at(prey.Position) then
		sendAway(monster, tune.rest, "they are in a safe room")
	end

	local order = Director.order()
	local decision = MonsterRules.step(brain, senses, order, root.Position, now, dt, tune)
	if decision.change then
		if brain.mood == "Chase" then
			monster.tellAt = now
			monster.model:SetAttribute("Tell", workspace:GetServerTimeNow() + tune.tell)
		elseif before == "Chase" then
			monster.model:SetAttribute("Tell", nil)
		end
		if brain.mood == "Far" then
			monster.retreat = nil
		elseif before == "Far" and brain.source == "the director names an area" and not inView(root.Position) then
			-- It comes from another side, but never from nowhere: unseen, and not close to anybody.
			local from = spot(UNSEEN, order.at)
			if from and (from.Position - root.Position).Magnitude > 20 then
				put(monster, from)
				note(monster, "comes from another side")
			end
		end
		show(monster, decision.change, proof)
	end

	for _, player in Players:GetPlayers() do
		local body = rootOf(player)
		local away = if body then (body.Position - root.Position).Magnitude else math.huge
		if brain.mood == "Chase" and brain.who == player then
			Director.press(player, 0.22 * dt)
		elseif brain.mood ~= "Far" and away < 30 then
			Director.press(player, 0.06 * (1 - away / 30) * dt)
		end
	end

	local strike = decision.strike :: Player?
	local body = strike and rootOf(strike)
	local front = strike and Hiding.front(strike) -- it opens the door, so what is in between does not count
	if strike and body and ((front or body.Position) - root.Position).Magnitude <= (monster.def.reach or 5) and (front or sight(eyesOf(monster), body.Position)) then
		note(monster, `caught somebody`, { away = (body.Position - root.Position).Magnitude, waited = now - monster.tellAt })
		if strike:GetAttribute("Hidden") then
			Hiding.leave(strike)
		end
		Director.press(strike, 1)
		local life = Downed.hurt(strike)
		Monster.caught:Fire(strike, monster.name, life)
		sendAway(monster, tune.rest, "caught somebody")
		return
	end

	local goal, speed = decision.goal, monster.def.walk
	if brain.mood == "Chase" then
		-- The first moment is the sign: it stands and turns to you. Then it comes.
		speed = if now - monster.tellAt < tune.tell * 0.4 then 1.5 else monster.def.run * (if workspace:GetAttribute("KitStoryMode") then 0.88 else 1)
	elseif brain.mood == "Far" then
		if not monster.retreat then
			local away = spot(FAR_AWAY)
			monster.retreat = if away then away.Position else root.Position
		end
		goal = monster.retreat
	elseif brain.mood == "Search" and goal then
		local places = {}
		for _, part in CollectionService:GetTagged("KitMustVisit") do
			if part:IsA("BasePart") then
				table.insert(places, part.Position)
			end
		end
		goal = MonsterRules.keepOff(goal, places, KEEP_OFF)
	end
	if goal and (goal - root.Position).Magnitude < 3 and brain.mood ~= "Chase" then
		goal = nil
	end
	walk(monster, goal, speed)

	if (root.Position - monster.stillAt).Magnitude > 1.5 or not goal then
		monster.stillAt, monster.stillSince = root.Position, now
	elseif now - monster.stillSince > 3 then -- something is in its way
		monster.stillSince, monster.way, monster.wayTo, brain.goal = now, nil, nil, nil
		if brain.mood == "Far" then
			monster.retreat = root.Position
		end
	end
end

---------------------------------------------------------------- for the game

function Monster.spawn(name: string, model: Model, at: CFrame?): Monster
	local def = Config.monsters[name]
	assert(def, `GameConfig.monsters has no {name}`)
	local root, humanoid = model:FindFirstChild("HumanoidRootPart") :: BasePart?, model:FindFirstChildOfClass("Humanoid")
	assert(root and humanoid, `{model.Name} needs a Humanoid and a HumanoidRootPart`)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid.DisplayDistanceType, humanoid.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	model:SetAttribute("Mood", "Far")
	model:SetAttribute("Monster", name)
	model:AddTag("KitMonster")
	local monster: Monster = {
		name = name, def = def, model = model, root = root, humanoid = humanoid, brain = MonsterRules.new(), saw = {}, heard = nil, way = nil, step = 1, wayTo = nil,
		wayAt = 0, finding = false, retreat = nil, tellAt = 0, stillAt = root.Position, stillSince = os.clock(),
	}
	table.insert(Monster.list, monster)
	refreshFilter()
	local start = at or spot(FAR_AWAY)
	if start then
		put(monster, start)
	end
	model.Parent = workspace
	root:SetNetworkOwner(nil)
	task.spawn(function()
		while table.find(Monster.list, monster) do
			local dt = task.wait(EVERY)
			if model.Parent == nil then
				Monster.remove(monster)
			elseif table.find(Monster.list, monster) then
				think(monster, math.min(dt, 0.5))
			end
		end
	end)
	return monster
end

function Monster.remove(monster: Monster)
	local index = table.find(Monster.list, monster)
	if index then
		table.remove(Monster.list, index)
	end
	monster.model:Destroy()
end

-- For a scene: it goes away and notices nothing for a while.
function Monster.leave(monster: Monster, seconds: number)
	sendAway(monster, seconds, "a scene")
end

function Monster.isChasing(): boolean
	for _, monster in Monster.list do
		if monster.brain.mood == "Chase" then
			return true
		end
	end
	return false
end

function Monster.start()
	Noise.listen(function(sound)
		for _, monster in Monster.list do
			hear(monster, sound)
		end
	end)
	Hiding.watch(function(player)
		for _, monster in Monster.list do
			local mood = monster.brain.mood
			if (mood == "Chase" or mood == "Suspicious") and os.clock() - (monster.saw[player] or -math.huge) < 1.5 then
				return true
			end
		end
		return false
	end)
	Chapters.notWhile(Monster.isChasing)
	-- A new start: it is somewhere else, out of sight, and gives everybody a moment.
	Chapters.restarted:Connect(function()
		for _, monster in Monster.list do
			sendAway(monster, GRACE + MonsterRules.TUNE.rest / 2, "a new start")
			monster.saw, monster.heard = {}, nil
			task.delay(1.2, function() -- the group is back at its point by then
				local away = spot(FAR_AWAY)
				if away and monster.model.Parent then
					put(monster, away)
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, monster in Monster.list do
			monster.saw[player] = nil
			if monster.brain.who == player then
				sendAway(monster, 5, "they left the game")
			end
		end
	end)
	task.spawn(function()
		while true do
			refreshFilter()
			task.wait(1)
		end
	end)
end

return Monster
