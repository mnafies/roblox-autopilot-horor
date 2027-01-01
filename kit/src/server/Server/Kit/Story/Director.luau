--!strict
-- The director. It alone knows where everybody is, and decides only when the monster may come and when it has to go. What a
-- monster gets from it is a rough area, never the place of a player. The rhythm itself is in TensionRules.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Chapters = require(script.Parent.Chapters)
local Downed = require(script.Parent.Downed)
local Hiding = require(script.Parent.Hiding)
local MonsterRules = require(script.Parent.MonsterRules)
local perPlayer = require(script.Parent.Parent.PerPlayer)
local Safe = require(script.Parent.Safe)
local Scares = require(script.Parent.Scares)
local TensionRules = require(script.Parent.TensionRules)

local CELL = 48 -- studs; the size of an area where the game has no KitZone parts
local ANOTHER = 8 -- seconds before it may name another area
local HIDING = 14 -- seconds in a hiding place after which the monster is sent away: waiting is not a game
local SCARE = 0.35 -- the pressure of one scare

local Director = {}
Director.log = {} :: { string } -- for tests, and for the owner while building
Director.graph = {} :: { { at: number, phase: string, pressure: number } } -- every few seconds, to lay next to the plan in LEVEL.md

local pressure: { [Player]: number } = perPlayer()
local state = TensionRules.new(0)
local held: string? = nil
local order: MonsterRules.Order = { kind = "Free" }
local named = -math.huge

local function note(text: string)
	table.insert(Director.log, `{math.round(os.clock())} {text}`)
	if #Director.log > 200 then
		table.remove(Director.log, 1)
	end
end

-- 0 is calm, 1 is as much as somebody should have to take.
function Director.pressure(player: Player): number
	return pressure[player] or 0
end

function Director.press(player: Player, amount: number)
	pressure[player] = math.min(1, (pressure[player] or 0) + amount)
end

function Director.phase(): string
	return state.phase
end

-- Keeps every monster away: for a quiet scene, a hard puzzle, a talk. nil lets it go on, beginning with a quiet time.
function Director.hold(why: string?)
	held = why
	if not why then
		state.phase, state.since = "Quiet", os.clock()
	end
	note(if why then `held: {why}` else "goes on")
end

function Director.order(): MonsterRules.Order
	return order
end

-- Somebody alone and Story Mode get more time between two visits.
function Director.slow(): number
	return (if #Players:GetPlayers() < 2 then 1.4 else 1) * (if workspace:GetAttribute("KitStoryMode") then 1.4 else 1)
end

local function placeOf(player: Player): Vector3?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root and Downed.inPlay(player) and not Safe.at(root.Position) then root.Position else nil
end

-- The area of whoever is furthest from the others. For somebody alone, simply theirs.
local function area(): (Vector3?, number)
	local places: { Vector3 }, middle = {}, Vector3.zero
	for _, player in Players:GetPlayers() do
		local at = placeOf(player)
		if at then
			table.insert(places, at)
			middle += at
		end
	end
	if #places == 0 then
		return nil, 0
	end
	middle /= #places
	table.sort(places, function(a: Vector3, b: Vector3)
		return (a - middle).Magnitude > (b - middle).Magnitude
	end)
	local at = places[1]
	for _, zone in CollectionService:GetTagged("KitZone") do
		if zone:IsA("BasePart") and Safe.inside(zone, at) then
			return zone.Position, math.max(zone.Size.X, zone.Size.Z) / 2
		end
	end
	return TensionRules.area(at, CELL), CELL / 2
end

local function step(dt: number)
	local now, most = os.clock(), 0
	for _, player in Players:GetPlayers() do
		local less = TensionRules.fade(pressure[player] or 0, dt)
		pressure[player] = less
		most = math.max(most, less)
	end
	local here = false
	for _, player in Players:GetPlayers() do
		here = here or player:GetAttribute("Here") == true
	end
	if held or not here then
		order = { kind = "Leave" }
		if not here then -- the first quiet time begins when somebody looks at the world
			state.since = now
		end
		return
	end
	for _, player in Players:GetPlayers() do
		if state.phase ~= "Relief" and Hiding.seconds(player) > HIDING and not Hiding.isKnown(player) then
			state.phase, state.since = "Relief", now
			note("Relief: somebody hid long enough")
		end
	end
	local change = TensionRules.step(state, most, now, Director.slow(), TensionRules.TUNE)
	if change then
		note(change)
		named = -math.huge
	end
	local wish = TensionRules.wish(state)
	if wish ~= "Come" then
		order = { kind = wish }
	elseif now - named > ANOTHER then
		local at, radius = area()
		named = now
		order = if at then { kind = "Come", at = at, radius = radius } else { kind = "Free" }
	end
end

function Director.start()
	state = TensionRules.new(os.clock())
	Scares.played:Connect(function(_, to: Player?)
		for _, player in if to then { to } else Players:GetPlayers() do
			Director.press(player, SCARE)
		end
	end)
	-- A new start begins quietly for everybody.
	Chapters.restarted:Connect(function()
		for _, player in Players:GetPlayers() do
			pressure[player] = 0
		end
		state.phase, state.since = "Quiet", os.clock()
		note("Quiet: a new start")
	end)
	task.spawn(function()
		local since = 0
		while true do
			local dt = task.wait(1)
			step(dt)
			since += dt
			if since > 5 then
				since = 0
				local most = 0
				for _, player in Players:GetPlayers() do
					most = math.max(most, pressure[player] or 0)
				end
				table.insert(Director.graph, { at = math.round(os.clock()), phase = if held then "Held" else state.phase, pressure = math.round(most * 100) / 100 })
				if #Director.graph > 720 then
					table.remove(Director.graph, 1)
				end
			end
		end
	end)
end

return Director
