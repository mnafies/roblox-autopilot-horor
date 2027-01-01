--!strict
-- The test room: a safe room, a corridor, a room with the key and a closet, a back room, a locked door, a hall with a lever, and
-- a way out. Made when the game starts, so the place itself stays empty.
--
--            z  +35 +--- key room ---+
--                   |  key    closet |
--  +-- safe --+-----+----  ----------+-- safe --+--- hall (z -30..30) ----+-- safe --+
--  |  Start   |        corridor      D   Hall   |  boxes   closet   lever G   End    |
--  +----------+--  ------------------+----------+-------------------------+----------+
--              back room (z -60..-5)

local Lighting = game:GetService("Lighting")

local World = {}

local folder = Instance.new("Folder")
folder.Name = "KitTestWorld"
World.folder = folder

local HIGH = 12
local WALL, FLOOR, WAY = Color3.fromRGB(92, 94, 104), Color3.fromRGB(70, 66, 62), Color3.fromRGB(255, 205, 140)

local function part(name: string, size: Vector3, at: Vector3, color: Color3, props: { [string]: any }?): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.Position, item.Color, item.Anchored = name, size, at, color, true
	item.TopSurface, item.BottomSurface, item.Material = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, Enum.Material.Concrete
	for key, value in props or {} do
		(item :: any)[key] = value
	end
	item.Parent = folder
	return item
end
World.part = part

-- A wall along x or z, with openings given as pairs along it.
local function wall(x1: number, z1: number, x2: number, z2: number, openings: { { number } }?)
	local along = x1 ~= x2
	local from, to = if along then x1 else z1, if along then x2 else z2
	local list = table.clone(openings or {})
	table.insert(list, { to, to })
	for _, opening in list do
		if opening[1] - from > 0.1 then
			local middle, long = (from + opening[1]) / 2, opening[1] - from
			part("Wall", if along then Vector3.new(long, HIGH, 1) else Vector3.new(1, HIGH, long), if along then Vector3.new(middle, HIGH / 2, z1) else Vector3.new(x1, HIGH / 2, middle), WALL)
		end
		from = opening[2]
	end
end

local function zone(name: string, x1: number, x2: number, z1: number, z2: number): Part
	return part(name, Vector3.new(x2 - x1, HIGH, z2 - z1), Vector3.new((x1 + x2) / 2, HIGH / 2, (z1 + z2) / 2), Color3.new(1, 1, 1), { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
end

local function lamp(x: number, z: number, bright: number)
	local bulb = part("Bulb", Vector3.new(2, 0.4, 2), Vector3.new(x, HIGH - 0.4, z), WAY, { Material = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 24, bright, WAY
	light.Parent = bulb
end

local function point(name: string, at: Vector3, look: Vector3)
	local spot = part("Point", Vector3.new(8, 1, 8), at, Color3.new(1, 1, 1), { Transparency = 1, CanQuery = false })
	spot.CFrame = CFrame.lookAlong(at, look)
	spot:SetAttribute("Point", name)
	spot:AddTag("KitPoint")
end

local function closet(name: string, at: Vector3, look: Vector3)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.lookAlong(at, look)
	for i, piece in { { Vector3.new(4.4, 8, 0.4), CFrame.new(0, 4, 2) }, { Vector3.new(0.4, 8, 4), CFrame.new(-2, 4, 0) }, { Vector3.new(0.4, 8, 4), CFrame.new(2, 4, 0) }, { Vector3.new(4.4, 0.4, 4.4), CFrame.new(0, 8, 0) } } :: { { any } } do
		local side = part(`Side{i}`, piece[1], Vector3.zero, Color3.fromRGB(96, 74, 52), { Material = Enum.Material.Wood })
		side.CFrame = base * piece[2]
		side.Parent = model
	end
	local door = part("Door", Vector3.new(4, 7.8, 0.3), Vector3.zero, Color3.fromRGB(112, 86, 60), { Material = Enum.Material.Wood, Transparency = 0.25 })
	door.CFrame = base * CFrame.new(0, 4, -2)
	door.Parent = model
	model.PrimaryPart = door
	local inside = Instance.new("Attachment")
	inside.Name = "Inside"
	inside.Parent = door
	inside.WorldCFrame = base * CFrame.new(0, 3.2, 0.3)
	model.Parent = folder
	model:AddTag("KitHide")
end

local function prompt(at: BasePart, action: string, thing: string, hold: number?): ProximityPrompt
	local item = Instance.new("ProximityPrompt")
	item.ActionText, item.ObjectText, item.HoldDuration, item.MaxActivationDistance, item.RequiresLineOfSight = action, thing, hold or 0, 8, false
	item.Parent = at
	return item
end

function World.spot(x: number, z: number)
	part("MonsterSpot", Vector3.new(4, 1, 4), Vector3.new(x, 0.5, z), Color3.new(), { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }):AddTag("KitMonsterSpot")
end

-- A lobby: one warm room.
function World.buildLobby()
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 0, 0, Color3.fromRGB(40, 40, 48), Color3.fromRGB(10, 10, 14)
	part("Floor", Vector3.new(60, 2, 60), Vector3.new(0, -1, 0), FLOOR)
	part("Ceiling", Vector3.new(60, 1, 60), Vector3.new(0, HIGH + 0.5, 0), WALL)
	wall(-30, -30, -30, 30)
	wall(30, -30, 30, 30)
	wall(-30, -30, 30, -30)
	wall(-30, 30, 30, 30)
	lamp(-12, -12, 1.6)
	lamp(12, -12, 1.6)
	local spawn = Instance.new("SpawnLocation")
	spawn.Size, spawn.Position, spawn.Anchored, spawn.Transparency, spawn.CanCollide = Vector3.new(12, 1, 12), Vector3.new(0, 0.5, 14), true, 1, false
	spawn.Parent = folder
	folder.Parent = workspace
end

function World.build()
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 0, 0, Color3.fromRGB(26, 28, 36), Color3.fromRGB(10, 10, 14)
	Lighting.FogColor, Lighting.FogEnd = Color3.fromRGB(8, 9, 12), 130
	part("Floor", Vector3.new(200, 2, 110), Vector3.new(60, -1, -12), FLOOR)
	part("Ceiling", Vector3.new(200, 1, 110), Vector3.new(60, HIGH + 0.5, -12), WALL)

	wall(-32, -10, -32, 10) -- the first safe room
	wall(-32, -10, 0, -10)
	wall(-32, 10, 0, 10)
	wall(0, -10, 0, 10, { { -3, 3 } })
	wall(0, 5, 60, 5, { { 40, 46 } }) -- the corridor
	wall(0, -5, 60, -5, { { 14, 20 } })
	wall(60, -30, 60, 35, { { -3, 3 } })
	wall(28, 5, 28, 35) -- the room with the key
	wall(28, 35, 60, 35)
	wall(4, -60, 4, -5) -- the back room
	wall(30, -60, 30, -5)
	wall(4, -60, 30, -60)
	wall(4, -30, 20, -30)
	wall(60, -8, 74, -8) -- the second safe room
	wall(60, 8, 74, 8)
	wall(74, -30, 74, 30, { { -3, 3 } })
	wall(74, -30, 130, -30) -- the hall
	wall(74, 30, 130, 30)
	wall(130, -30, 130, 30, { { -3, 3 } })
	wall(130, -10, 150, -10) -- the way out
	wall(130, 10, 150, 10)
	wall(150, -10, 150, 10)
	for i, at in { { 88, -12 }, { 88, 12 }, { 102, 0 }, { 114, -12 }, { 114, 14 } } do
		part(`Box{i}`, Vector3.new(6, if i % 2 == 0 then 8 else 4, 6), Vector3.new(at[1], if i % 2 == 0 then 4 else 2, at[2]), Color3.fromRGB(80, 72, 60), { Material = Enum.Material.Wood })
	end

	for _, safe in { zone("SafeA", -32, 0, -10, 10), zone("SafeB", 60, 74, -8, 8), zone("SafeC", 130, 150, -10, 10) } do
		safe:AddTag("KitSafe")
	end
	for _, area in { zone("Corridor", 0, 60, -5, 5), zone("KeyRoom", 28, 60, 5, 35), zone("BackRoom", 4, 30, -60, -5), zone("Hall", 74, 130, -30, 30) } do
		area:AddTag("KitZone")
	end
	lamp(-16, 0, 1.6)
	lamp(67, 0, 1.6)
	lamp(140, 0, 1.8)
	lamp(43, 9, 0.5) -- shows the way to the key
	lamp(124, 0, 0.5)

	point("Start", Vector3.new(-18, 0.5, 0), Vector3.xAxis)
	point("Hall", Vector3.new(67, 0.5, 0), Vector3.xAxis)
	point("End", Vector3.new(142, 0.5, 0), Vector3.xAxis)
	World.spot(8, -56)
	World.spot(26, -56)
	closet("ClosetKey", Vector3.new(55, 0, 31), -Vector3.zAxis)
	closet("ClosetHall", Vector3.new(96, 0, 27), -Vector3.zAxis)

	local table1 = part("Table", Vector3.new(5, 3, 3), Vector3.new(33, 1.5, 31), Color3.fromRGB(96, 74, 52), { Material = Enum.Material.Wood })
	table1:AddTag("KitMustVisit")
	local key = part("DoorKey", Vector3.new(1.2, 0.3, 0.5), Vector3.new(33, 3.2, 31), Color3.fromRGB(230, 200, 90), { Material = Enum.Material.Metal, CanCollide = false })
	prompt(key, "Take", "Key")
	key:SetAttribute("Key", "Door")
	key:AddTag("KitKey")

	local door = part("LockedDoor", Vector3.new(0.8, HIGH, 6), Vector3.new(60, HIGH / 2, 0), Color3.fromRGB(120, 60, 50), { Material = Enum.Material.Metal })
	local lever = part("Lever", Vector3.new(1, 3, 1), Vector3.new(122, 3, -25), Color3.fromRGB(200, 170, 80), { Material = Enum.Material.Metal })
	lever:AddTag("KitMustVisit")
	local gate = part("ExitGate", Vector3.new(0.8, HIGH, 6), Vector3.new(130, HIGH / 2, 0), Color3.fromRGB(120, 60, 50), { Material = Enum.Material.Metal })
	local bottle = part("Bottle", Vector3.new(0.6, 1.4, 0.6), Vector3.new(8, 0.7, -24), Color3.fromRGB(110, 160, 120), { Material = Enum.Material.Glass, CanCollide = false })
	World.doorPrompt, World.leverPrompt, World.bottlePrompt = prompt(door, "Open", "Door"), prompt(lever, "Pull", "Lever", 1), prompt(bottle, "Take", "Bottle")
	World.door, World.gate, World.bottle = door, gate, bottle
	World.exit = zone("ExitZone", 132, 150, -10, 10)
	folder.Parent = workspace
end

World.doorPrompt, World.leverPrompt, World.bottlePrompt = nil :: any, nil :: any, nil :: any
World.door, World.gate, World.bottle, World.exit = nil :: any, nil :: any, nil :: any, nil :: any

-- A tall figure in three pieces. Only its outline matters here.
function World.monster(): Model
	local model = Instance.new("Model")
	model.Name = "Walker"
	local dark = Color3.fromRGB(24, 22, 26)
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 4, 0), dark, { Transparency = 1, Anchored = false, CanCollide = false })
	local body = part("Body", Vector3.new(2, 4.4, 1), Vector3.new(0, 4.4, 0), dark, { Anchored = false, CanCollide = false, Material = Enum.Material.SmoothPlastic })
	local head = part("Head", Vector3.new(1.1, 1.6, 1.1), Vector3.new(0, 7.4, 0), Color3.fromRGB(190, 180, 170), { Anchored = false, CanCollide = false, Material = Enum.Material.SmoothPlastic })
	for _, piece in { body, head } do
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = root, piece, piece
		piece.Massless, piece.Parent = true, model
	end
	root.Parent = model
	model.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight, humanoid.RequiresNeck, humanoid.BreakJointsOnDeath = 2.2, false, false
	humanoid.Parent = model
	return model
end

return World
