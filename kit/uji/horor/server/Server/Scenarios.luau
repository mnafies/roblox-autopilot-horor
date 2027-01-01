--!strict
-- Whole visits played by bots, for StudioTestService:ExecuteMultiplayerTestAsync(people, { scenario = "hide retry" }) from Studio.
-- The bots do what a device can do and nothing more. Each scenario answers a list of checks, and Studio gets them as text.
-- Every player is a whole Studio window: run one session at a time, and wait until the windows of the last one are gone.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")

local story = script.Parent.Kit.Story
local Chapters = require(story.Chapters)
local Director = require(story.Director)
local Downed = require(story.Downed)
local Hiding = require(story.Hiding)
local Monster = require(story.Monster)
local MoveCheck = require(script.Parent.Kit.MoveCheck)
local Noise = require(story.Noise)
local PlayerData = require(script.Parent.Kit.PlayerData)
local Safe = require(story.Safe)
local Supplies = require(story.Supplies)
local Suspicion = require(script.Parent.Kit.Suspicion)
local World = require(script.Parent.World)

local Scenarios = {}

local given = Instance.new("Folder")
given.Name = "KitTestArgs"
local remote = Instance.new("RemoteFunction")
remote.Name = "KitBot"

function Scenarios.args(): any
	local worked, args = pcall(function()
		return StudioTestService:GetTestArgs()
	end)
	local mine = if worked and type(args) == "table" then args else nil
	given:SetAttribute("Bots", mine ~= nil and mine.scenario ~= nil)
	given.Parent, remote.Parent = ReplicatedStorage, ReplicatedStorage
	return mine
end

-- Whether somebody has arrived. A lobby has another answer than the story.
Scenarios.isHere = function(player: Player): boolean
	return player:GetAttribute("Here") == true
end

local current = "start"
local checks: { { name: string, ok: boolean, detail: string } } = {}
local function check(name: string, ok: boolean?, detail: any?)
	table.insert(checks, { name = `{current}: {name}`, ok = ok == true, detail = if detail == nil then "" else tostring(detail) })
end
Scenarios.check = check

local function bot(player: Player, name: string, value: any?): any
	local worked, answer = pcall(function()
		return remote:InvokeClient(player, name, value)
	end)
	return if worked then answer else nil
end
Scenarios.bot = bot

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function at(player: Player): Vector3
	local root = rootOf(player)
	return if root then root.Position else Vector3.new(0, -999, 0)
end

local function waitFor(seconds: number, is: () -> boolean): boolean
	local since = os.clock()
	while not is() do
		if os.clock() - since > seconds then
			return false
		end
		task.wait(0.1)
	end
	return true
end
Scenarios.waitFor = waitFor

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

---------------------------------------------------------------- what happened with the monster

local caught: { { at: number, who: string, life: string } } = {}
local restarts: { number } = {}

local function watch()
	Monster.caught:Connect(function(player: Player, _, life: string)
		table.insert(caught, { at = os.clock(), who = player.Name, life = life })
	end)
	Chapters.restarted:Connect(function()
		table.insert(restarts, os.clock())
	end)
end

-- Every hit came after its sign, and every chase after something it really saw.
local function fairness()
	local shortest, hits, chases, blind = math.huge, 0, 0, 0
	for _, entry in Monster.log do
		if entry.what == "caught somebody" then
			hits += 1
			shortest = math.min(shortest, entry.waited or 0)
		elseif string.match(entry.what, "^Chase") then
			chases += 1
			if not entry.away or not entry.clear or entry.clear <= 0 then
				blind += 1
			end
		end
	end
	check("no hit sooner than 2.5 seconds after the sign", hits == 0 or shortest >= 2.5, `{hits} hits, soonest {if hits == 0 then "-" else string.format("%.1f", shortest)} s`)
	check("every chase began with something it saw", blind == 0, `{chases} chases`)
	local soonest = math.huge
	for _, start in restarts do
		for _, hit in caught do
			if hit.at > start then
				soonest = math.min(soonest, hit.at - start)
			end
		end
	end
	check("nobody is caught within 10 seconds of a new start", soonest >= 10, `{#restarts} new starts, soonest catch after {if soonest == math.huge then "-" else string.format("%.1f", soonest)} s`)
end

---------------------------------------------------------------- a person who plays

local function chased(player: Player): boolean
	for _, monster in Monster.list do
		if monster.brain.mood == "Chase" and monster.brain.who == player then
			return true
		end
	end
	return false
end

local function refuge(player: Player): Vector3
	local here, best, least = at(player), Vector3.new(-6, 3, 0), math.huge
	local places = { Vector3.new(-6, 3, 0) }
	if World.door.Parent == nil then
		table.insert(places, Vector3.new(67, 3, 0))
	end
	if World.gate.Parent == nil then
		table.insert(places, Vector3.new(138, 3, 0))
	end
	for _, place in places do
		if flat(here, place) < least then
			best, least = place, flat(here, place)
		end
	end
	return best
end

local function use(player: Player, prompt: ProximityPrompt?)
	if prompt and prompt.Parent then
		bot(player, "use", { prompt = prompt })
		task.wait(0.4)
	end
end

local function finished(): boolean
	return workspace:GetAttribute("Finished") == true
end

-- What a curious person looks at before they do what the story asks, on this side of the door and behind it.
local SIGHTS: { { Vector3 } } = {
	{ Vector3.new(20, 3, 0), Vector3.new(12, 3, -24), Vector3.new(24, 3, -40), Vector3.new(24, 3, -54), Vector3.new(24, 3, -20), Vector3.new(52, 3, 26) },
	{ Vector3.new(82, 3, 20), Vector3.new(96, 3, 22), Vector3.new(108, 3, 8), Vector3.new(84, 3, -22), Vector3.new(104, 3, -20), Vector3.new(120, 3, 20) },
}

-- One player plays until the room is done. leave: this one goes away as soon as they hold the key. curious: looks around first.
local function play(player: Player, index: number, leave: boolean?, curious: boolean?)
	local sights: { { Vector3 } } = if curious then { table.clone(SIGHTS[1]), table.clone(SIGHTS[2]) } else { {}, {} }
	if curious then
		bot(player, "send", { "Lamp" })
	end
	local aside = Vector3.new(0, 0, (index - 1) % 2 * 3 - 1.5)
	while player.Parent == Players and not finished() do
		if not Downed.isUp(player) then
			-- Whoever is down is helped by the others; whoever is out waits.
			task.wait(0.5)
			continue
		end
		if chased(player) then
			bot(player, "go", { at = refuge(player), stance = "Run", limit = 4 })
			continue
		end
		local fallen: Player? = nil
		for _, other in Players:GetPlayers() do
			if other ~= player and Downed.life(other) == "Down" then
				fallen = other
			end
		end
		if fallen then
			local root = rootOf(fallen)
			if root and bot(player, "go", { at = root.Position, stance = "Low", limit = 6, near = 4 }) == "there" then
				use(player, root:FindFirstChild("KitHelp") :: ProximityPrompt?)
			end
			continue
		end
		local key = World.folder:FindFirstChild("DoorKey") :: BasePart?
		local toSee = sights[if World.door.Parent then 1 else 2]
		if #toSee > 0 and (World.door.Parent or Chapters.place.point ~= "Start") then
			local sight = if index % 2 == 1 then 1 else #toSee
			if bot(player, "go", { at = toSee[sight] + aside, limit = 3 }) == "there" then
				table.remove(toSee, sight)
				bot(player, "look", at(player) + Vector3.new(math.random(-9, 9), 1, math.random(-9, 9)))
				task.wait(2)
			end
			continue
		end
		if World.door.Parent then
			if key then
				if bot(player, "go", { at = Vector3.new(37, 3, 28) + aside, limit = 3 }) == "there" then
					use(player, key:FindFirstChildOfClass("ProximityPrompt"))
				end
			else
				if leave and Supplies.has(player, "Door") then
					task.wait(1)
					bot(player, "leave")
					return
				end
				if bot(player, "go", { at = Vector3.new(55, 3, 0) + aside, limit = 3 }) == "there" then
					use(player, World.doorPrompt)
				end
			end
		elseif Chapters.place.chapter == 1 and Chapters.place.point == "Start" then
			bot(player, "go", { at = Vector3.new(67, 3, 0) + aside, limit = 3 })
		elseif World.gate.Parent then
			if bot(player, "go", { at = Vector3.new(120, 3, -22) + aside, limit = 3 }) == "there" then
				use(player, World.leverPrompt)
			end
		else
			bot(player, "go", { at = Vector3.new(138, 3, 0) + aside, stance = "Run", limit = 3 })
		end
		task.wait()
	end
end

local function room(people: { Player }, limit: number, leaver: number?, curious: boolean?)
	local since = os.clock()
	for i, player in people do
		task.spawn(play, player, i, i == leaver, curious and i ~= leaver)
	end
	local done = waitFor(limit, finished)
	check("the room was finished", done, `{math.round(os.clock() - since)} s, {Chapters.tries} tries since the last point, {#caught} catches, {#restarts} new starts`)
	task.wait(1)
	for _, player in Players:GetPlayers() do
		local data = PlayerData.get(player)
		check(`{player.Name} keeps the next chapter and the ending`, (data ~= nil and data.story.open["2"] and data.story.endings.Out and data.story.at.chapter == 2) == true)
	end
	local signs = {}
	for _, player in Players:GetPlayers() do
		for _, sign in Suspicion.signs(player) do
			table.insert(signs, `{sign.kind} {sign.detail}`)
		end
	end
	check("honest players were never put back", MoveCheck.putBack == 0, `{MoveCheck.putBack} {table.concat(signs, ", ")}`)
end

---------------------------------------------------------------- the scenarios

local list: { [string]: ({ Player }, any) -> () } = {}
Scenarios.list = list

function list.solo(people, args)
	room(people, args.limit or 420, nil, args.curious)
	fairness()
end

function list.group(people, args)
	local before = #people
	room(people, args.limit or 420, args.leaver, args.curious)
	if args.leaver then
		check("somebody left with the key, and the rest went on", #Players:GetPlayers() == before - 1, `{#Players:GetPlayers()} of {before} are still here`)
	end
	fairness()
end

-- Somebody sits still and low out of sight while the monster searches their area. It may stumble on them, but it may not know.
function list.fair(people)
	local player = people[1]
	MoveCheck.teleport(player, CFrame.new(57, 3, 9)) -- the corner of the room with the key, beside the opening
	task.wait(1)
	bot(player, "stance", "Low")
	local knew, samples, came = 0, 0, false
	local since = os.clock()
	while os.clock() - since < 75 do
		task.wait(0.1)
		local monster = Monster.list[1]
		local target, here = monster.brain.target, at(player)
		came = came or monster.brain.mood == "Search"
		local saw = os.clock() - (monster.saw[player] or -math.huge) < 6
		if not saw then
			samples += 1
			if target and flat(target, here) < 2.5 then
				knew += 1
			end
			local order = Director.order()
			if order.at and flat(order.at, here) < 2.5 then
				knew += 1
			end
		end
		if saw then
			break -- found honestly; what follows is a chase
		end
	end
	check("the director sent it to look", came, table.concat(Director.log, " | "))
	check("it never knew where a quiet, unseen player was", knew == 0 and samples > 100, `{samples} looks, {knew} times`)
	fairness()
end

-- A closet: safe when nobody saw you get in, and not when it did.
function list.hide(people)
	local player = people[1]
	local walker = Monster.list[1]
	Director.hold("the test begins")
	MoveCheck.teleport(player, CFrame.new(55, 3, 26))
	task.wait(1.2)
	local closet = World.folder:FindFirstChild("ClosetKey") :: Model
	use(player, closet:FindFirstChildWhichIsA("ProximityPrompt", true))
	check("the closet took the player in", Hiding.spotOf(player) == closet)
	check("the body is inside", flat(at(player), closet:GetPivot().Position) < 4, at(player))
	local state = bot(player, "state")
	check("the world is quieter inside", state and state.volumes.Ambience < 0.25, state and state.volumes.Ambience)
	Director.hold(nil)
	task.wait(1.2) -- the director thinks once a second
	walker.model:PivotTo(CFrame.new(44, 4, 10))
	walker.brain.blindUntil, walker.brain.awayUntil = 0, 0
	Noise.make(Vector3.new(50, 3, 22), "Fall")
	local near, found = math.huge, false
	local since = os.clock()
	while os.clock() - since < 24 do
		task.wait(0.1)
		near = math.min(near, flat(walker.root.Position, at(player)))
		found = found or walker.saw[player] ~= nil
	end
	check("the monster came close and did not find an unseen player", near < 16 and not found, `{math.round(near)} studs away at the nearest`)
	check("it was sent away before hiding got dull", waitFor(16, function()
		return walker.brain.mood == "Far"
	end), walker.brain.source)
	bot(player, "send", { "LeaveHiding" })
	check("the player can get out", waitFor(2, function()
		return Hiding.spotOf(player) == nil and (rootOf(player) :: BasePart).Anchored == false
	end))

	-- Now it sees everything.
	Director.hold(nil)
	task.wait(1.2)
	walker.brain.blindUntil, walker.brain.awayUntil = 0, 0
	walker.brain.mood, walker.brain.since, walker.brain.target = "Search", os.clock(), Vector3.new(50, 3, 22)
	MoveCheck.teleport(player, CFrame.new(55, 3, 26))
	task.wait(1.2)
	walker.model:PivotTo(CFrame.lookAt(Vector3.new(44, 4, 16), Vector3.new(55, 4, 26)))
	check("it chases somebody in full view", waitFor(8, function()
		return walker.brain.mood == "Chase"
	end))
	use(player, closet:FindFirstChildWhichIsA("ProximityPrompt", true))
	check("a closet does not help when it saw you get in", Hiding.isKnown(player))
	local hid = os.clock()
	check("it looks inside, and the player is hurt, not gone", waitFor(20, function()
		return Downed.life(player) == "Hurt"
	end), `after {math.round((os.clock() - hid) * 10) / 10} s`)
	check("the player stands outside again", Hiding.spotOf(player) == nil)

	-- A new start takes everybody out of their hiding place.
	task.wait(1)
	use(player, closet:FindFirstChildWhichIsA("ProximityPrompt", true))
	check("back in the closet", Hiding.spotOf(player) == closet)
	Chapters.retry("the test wants it")
	check("a new start takes them out of it", waitFor(6, function()
		return Hiding.spotOf(player) == nil and player:GetAttribute("Hidden") == nil and flat(at(player), Vector3.new(-18, 0, 0)) < 8 and not (rootOf(player) :: BasePart).Anchored
	end), at(player))
	fairness()
end

-- Being caught, a new start, and points that wait for a chase to end.
function list.retry(people)
	local player = people[1]
	local walker = Monster.list[1]
	Director.hold("the test begins")
	MoveCheck.teleport(player, CFrame.new(20, 3, 0))
	Supplies.use(player, "Battery")
	Supplies.use(player, "Decoy")
	task.wait(1)
	check("the first time somebody is hurt and goes on", Downed.hurt(player) == "Hurt" and #restarts == 0)
	for round = 1, 3 do
		if Downed.life(player) == "Up" then
			Downed.hurt(player)
		end
		local begun = os.clock()
		Downed.hurt(player)
		check(`round {round}: a new start at the last point`, waitFor(8, function()
			return Downed.life(player) == "Up" and flat(at(player), Vector3.new(-18, 0, 0)) < 8
		end), `{string.format("%.1f", os.clock() - begun)} s`)
		task.wait(1.6)
		check(`round {round}: the monster is far away and out of sight`, flat(walker.root.Position, at(player)) >= 55, `{math.round(flat(walker.root.Position, at(player)))} studs`)
	end
	check("batteries are back to the least", Supplies.count(player, "Battery") >= 1 and Supplies.count(player, "Decoy") >= 1)
	check("three tries are counted", Chapters.tries == 3, Chapters.tries)

	-- A point in the middle of a chase does not save. It does when the chase is over.
	World.door:Destroy()
	Supplies.spend("Door")
	walker.brain.mood, walker.brain.since, walker.brain.seenAt, walker.brain.who, walker.brain.strikeAt = "Chase", os.clock(), os.clock(), nil, math.huge
	walker.brain.target = Vector3.new(50, 3, 0)
	MoveCheck.teleport(player, CFrame.new(58, 3, 0))
	local pinned = os.clock()
	local pin = task.spawn(function()
		while os.clock() - pinned < 5 do -- keep the chase going for a moment
			walker.brain.seenAt = os.clock()
			task.wait()
		end
	end)
	task.wait(0.8)
	bot(player, "go", { at = Vector3.new(67, 3, 0), limit = 3 })
	task.wait(0.8)
	check("a point does not save during a chase", Chapters.place.point == "Start", Chapters.place.point)
	check("it saves when the chase is over", waitFor(15, function()
		return Chapters.place.point == "Hall"
	end), Chapters.place.point)
	task.cancel(pin)
	local data = PlayerData.get(player)
	check("the point is in the save", data ~= nil and data.story.at.point == "Hall")

	-- Standing still after a new start: a point is no place to be caught again and again.
	Director.hold(nil)
	Downed.hurt(player)
	Downed.hurt(player)
	waitFor(8, function()
		return Downed.life(player) == "Up"
	end)
	local before = #caught
	task.wait(45)
	check("45 seconds at the point: not caught once", #caught == before and Downed.life(player) == "Up", `{#caught - before} catches`)
	check("the point is a safe room", Safe.at(at(player)) ~= nil, at(player))
end

-- Falling, helping, and everybody down. Two people.
function list.down(people)
	local a, b = people[1], people[2]
	Director.hold("the test begins")
	MoveCheck.teleport(a, CFrame.new(20, 3, 0))
	MoveCheck.teleport(b, CFrame.new(32, 3, 0))
	task.wait(1)
	Downed.hurt(a)
	check("in a group the second time is a fall, not the end", Downed.hurt(a) == "Down" and #restarts == 0)
	task.wait(0.6)
	local humanoid = (a.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	check("somebody who is down can only crawl", humanoid.WalkSpeed <= 3, humanoid.WalkSpeed)
	local crawled = bot(a, "go", { at = Vector3.new(26, 3, 0), limit = 4 })
	check("a device cannot walk away from it", crawled == "stopped" or flat(at(a), Vector3.new(20, 3, 0)) < 16, at(a))
	bot(b, "go", { at = at(a), limit = 8, near = 4 })
	local cries = 0
	Noise.listen(function(sound)
		cries += if sound.kind == "Help" then 1 else 0
	end)
	use(b, (rootOf(a) :: BasePart):FindFirstChild("KitHelp") :: ProximityPrompt?)
	check("a friend helps them up", waitFor(2, function()
		return Downed.life(a) == "Hurt"
	end), Downed.life(a))
	check("helping makes noise", cries > 0, cries)
	Downed.hurt(a)
	for i = 2, #people do
		Downed.hurt(people[i])
		Downed.hurt(people[i])
	end
	check("when nobody is left, everybody starts again together", waitFor(9, function()
		return #restarts == 1 and Downed.life(a) == "Up" and Downed.life(b) == "Up" and flat(at(a), Vector3.new(-18, 0, 0)) < 8 and flat(at(b), Vector3.new(-18, 0, 0)) < 8
	end), `{Downed.life(a)} {Downed.life(b)} {#restarts}`)
	check("they do not stand in each other", flat(at(a), at(b)) > 2, flat(at(a), at(b)))
	local state = bot(b, "state")
	check("the friend's fall was in words too", state ~= nil and table.find(state.captions, `{a.DisplayName} needs help`) ~= nil)
end

-- Out until the next point, a small thing to do, and coming back. Two people, one of them moves on.
function list.out(people)
	local a, b = people[1], people[2]
	Director.hold("the test begins")
	MoveCheck.teleport(a, CFrame.new(20, 3, 0))
	MoveCheck.teleport(b, CFrame.new(40, 3, 0))
	task.wait(1)
	Downed.hurt(a)
	Downed.hurt(a)
	check("after a minute without help somebody is out", waitFor(66, function()
		return Downed.life(a) == "Out"
	end), Downed.life(a))
	check("the group goes on", #restarts == 0)
	task.wait(1.5)
	local state = bot(a, "state")
	check("whoever is out watches a friend", state and state.watching == b.Name, state and state.watching)
	bot(a, "send", { "Ping", Vector3.new(0, -0.6, -0.8).Unit, b.UserId })
	task.wait(0.6)
	state = bot(b, "state")
	check("and can still point at things for them", state and state.story.pings == 1, state and state.story.pings)
	World.door:Destroy()
	bot(b, "go", { at = Vector3.new(67, 3, 0), limit = 12 })
	check("the next point brings them back", waitFor(6, function()
		return Chapters.place.point == "Hall" and Downed.life(a) == "Up" and flat(at(a), Vector3.new(67, 0, 0)) < 8
	end), `{Downed.life(a)} at {at(a)}`)
	task.wait(1)
	state = bot(a, "state")
	check("with their own eyes again", state and state.camera.kind == "Custom" and state.watching == nil, state and state.camera.kind)
end

-- The way on opens for most of the group, and the last one is brought along. Three or four people.
function list.gate(people)
	Director.hold("the test begins")
	World.door:Destroy()
	World.gate:Destroy()
	local most, last = math.floor(#people / 2) + 1, people[#people]
	for i, player in people do
		MoveCheck.teleport(player, CFrame.new(16 + i * 4, 3, 0))
	end
	task.wait(1)
	local opened = false
	Chapters.gate(World.exit, 6, function()
		opened = true
	end)
	for i = 1, most - 1 do
		MoveCheck.teleport(people[i], CFrame.new(136 + i * 4, 3, 2))
	end
	task.wait(1.5)
	check(`{most - 1} of {#people} is not enough`, not opened and workspace:GetAttribute("KitGate") == nil)
	MoveCheck.teleport(people[most], CFrame.new(140, 3, -2))
	check(`{most} of {#people} start a countdown that everybody sees`, waitFor(2, function()
		return workspace:GetAttribute("KitGate") ~= nil
	end))
	check("it does not open at once", not opened)
	check("then it opens, and the last one is brought along", waitFor(12, function()
		return opened and flat(at(last), World.exit.Position) < 12
	end), at(last))
end

---------------------------------------------------------------- start and answer

function Scenarios.run(args: any)
	task.spawn(function()
		watch()
		local want = args.people or 1
		local all = waitFor(150, function() -- a busy computer needs a while for several windows
			local ready = 0
			for _, player in Players:GetPlayers() do
				if Scenarios.isHere(player) and rootOf(player) then
					ready += 1
				end
			end
			return ready >= want
		end)
		check("everybody is in the game", all, `{#Players:GetPlayers()} of {want}`)
		if all then
			task.wait(1)
			local people = Players:GetPlayers()
			table.sort(people, function(a: Player, b: Player)
				return a.Name < b.Name
			end)
			for index, name in string.split(args.scenario, " ") do
				if index > 1 then -- everybody well, and the monster somewhere else
					table.clear(caught)
					table.clear(restarts)
					table.clear(Monster.log)
					Chapters.tries = 0
					Chapters.reached:Fire(Chapters.place)
					Director.hold(nil)
					for _, monster in Monster.list do
						Monster.leave(monster, 0)
						table.clear(monster.saw)
					end
					task.wait(1)
					for i = #people, 1, -1 do
						if people[i].Parent ~= Players then
							table.remove(people, i)
						end
					end
				end
				current = name
				local worked, problem = (xpcall :: any)(list[name], debug.traceback, people, args)
				check("the scenario ran to its end", worked, if worked then "" else problem)
			end
		end
		local failed = 0
		for _, item in checks do
			failed += if item.ok then 0 else 1
		end
		StudioTestService:EndTest(HttpService:JSONEncode({
			scenario = args.scenario, people = want, failed = failed, checks = checks, log = if args.log or failed > 0 then { monster = Monster.log, director = Director.log, chapters = Chapters.log } else nil, graph = if args.graph then Director.graph else nil,
		}))
	end)
end

return Scenarios
