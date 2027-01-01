--!strict
-- The test world and the questions that tests ask on the server. Everything is made when the game starts, so the place itself
-- stays empty. Ask with: game.ServerStorage.KitTest:Invoke("state")

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.Kit.Kit)
local Economy = require(script.Parent.Kit.Economy)
local Events = require(script.Parent.Kit.Panel.Events)
local Interact = require(script.Parent.Kit.Interact)
local Live = require(script.Parent.Kit.Live)
local LiveDoor = require(script.Parent.LiveDoor)
local Log = require(script.Parent.Kit.Panel.Log)
local MoveCheck = require(script.Parent.Kit.MoveCheck)
local Panel = require(script.Parent.Kit.Panel.Panel)
local People = require(script.Parent.Kit.Panel.People)
local PlayerData = require(script.Parent.Kit.PlayerData)
local Purchases = require(script.Parent.Kit.Purchases)
local Remotes = require(script.Parent.Kit.Remotes)
local Session = require(script.Parent.Kit.Session)
local Store = require(script.Parent.Kit.Panel.Store)
local Suspicion = require(script.Parent.Kit.Suspicion)
local Travel = require(script.Parent.Kit.Travel)

-- Everyone is R15 here, whatever the place says, because the kit is made for it.
Players.CharacterAutoLoads = false
local function spawnR15(player: Player)
	while player.Parent == Players do
		player:LoadCharacterWithAvatarRulesAsync({ AvatarRules = { AvatarBodyRules = { AvatarType = Enum.GameAvatarType.R15 } } })
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Died:Wait()
		end
		task.wait(Players.RespawnTime)
	end
end

local world = Instance.new("Folder")
world.Name = "KitTestWorld"

local function part(name: string, size: Vector3, at: Vector3, color: Color3, props: { [string]: any }?): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.Position, item.Color, item.Anchored = name, size, at, color, true
	item.TopSurface, item.Material = Enum.SurfaceType.Smooth, Enum.Material.SmoothPlastic
	for key, value in props or {} do
		(item :: any)[key] = value
	end
	item.Parent = world
	return item
end

local GREEN, GREY, GOLD = Color3.fromRGB(104, 180, 96), Color3.fromRGB(130, 134, 150), Color3.fromRGB(255, 205, 60)
part("Ground", Vector3.new(400, 2, 400), Vector3.new(0, 0, 0), GREEN)
part("Wall", Vector3.new(60, 16, 2), Vector3.new(0, 9, -30), GREY)
part("Step", Vector3.new(14, 3, 14), Vector3.new(40, 2.5, 0), GREY)
part("HighStep", Vector3.new(14, 7, 14), Vector3.new(54, 4.5, 0), GREY)
for i, name in { "Meadow", "Cave" } do
	local size = if i == 1 then Vector3.new(390, 80, 390) else Vector3.new(50, 30, 50)
	local at = if i == 1 then Vector3.new(0, 40, 0) else Vector3.new(-90, 16, 0)
	local area = part(name, size, at, GREY, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	area:SetAttribute("Area", name)
	CollectionService:AddTag(area, "KitArea")
end
local spot = part("PhotoSpot", Vector3.new(8, 0.4, 8), Vector3.new(0, 1.2, 40), GOLD)
CollectionService:AddTag(spot, "KitPhotoSpot")
for i = 0, if workspace:GetAttribute("KitTestLight") then 60 else 2999 do -- a full map, so that loading has something to do
	local angle, far = i * 2.399, 60 + (i / 3000) * 135
	local bush = part("Bush", Vector3.new(2, 2 + i % 3, 2), Vector3.new(math.cos(angle) * far, 2, math.sin(angle) * far), Color3.fromHSV(0.25 + (i % 9) / 60, 0.55, 0.65), { CanCollide = false })
	bush:SetAttribute("Detail", i % 3 + 1)
	CollectionService:AddTag(bush, "KitDecor")
end
local lamp = Instance.new("PointLight")
lamp.Brightness, lamp.Range = 2, 20
CollectionService:AddTag(lamp, "KitGlow")
lamp.Parent = spot

Panel.round(function(player)
	return player:GetAttribute("Round")
end)
Panel.evidence(function(player)
	return { `Has {player:GetAttribute("Points") or 0} points in this round` }
end)
Events.add("Boss", {
	label = "Boss",
	start = function()
		part("Boss", Vector3.new(6, 12, 6), Vector3.new(30, 7, 30), Color3.fromRGB(160, 40, 60))
	end,
	stop = function()
		local boss = world:FindFirstChild("Boss")
		if boss then
			boss:Destroy()
		end
	end,
})
Kit.start()

-- What the two keys of this game do. The device moves the character itself; here the higher speed is allowed, once a second.
Remotes.on("Dash", { rate = 2, burst = 4, args = {} }, function(player)
	if Interact.notTooSoon(player, "Dash", 0.9) then
		MoveCheck.boost(player, 75, 0.25)
	end
end)
Remotes.on("Lamp", { rate = 3, burst = 6, args = {} }, function(player)
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local old = (player.Character :: Model):FindFirstChild("KitTestLamp")
	if old then
		old:Destroy()
		return
	end
	local ball = part("KitTestLamp", Vector3.one * 1.3, head.Position, Color3.fromRGB(255, 226, 120), { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Anchored = false, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true, CFrame = head.CFrame * CFrame.new(2.2, 1.6, 0) })
	local light = Instance.new("PointLight")
	light.Brightness, light.Range, light.Color = 1.5, 22, ball.Color
	light.Parent = ball
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = head, ball, ball
	ball.Parent = player.Character
end)

-- "reached" counts what the rules about movement let through. The rest is what was paid: a held player gets nothing, and that
-- would hide a hole in the first.
local taken = { coins = 0, chest = 0, log = {} :: { string }, reached = { coins = 0, chest = 0, log = {} :: { string } } }
for i = 1, 10 do
	local coin = part(`Coin{i}`, Vector3.new(2, 2, 0.4), Vector3.new(-20 + i * 4, 3, -12), GOLD, { CanCollide = false })
	Interact.touch(coin, { wait = 5 }, function(player)
		taken.reached.coins += 1
		local middle = (player.Character :: any).HumanoidRootPart.Position
		table.insert(taken.reached.log, `{coin.Name} {math.round((coin:GetClosestPointOnSurface(middle) - middle).Magnitude * 10) / 10}`)
		if Economy.earn(player, 1, "Coin") then
			taken.coins += 1
			player:SetAttribute("TookCoin", coin.Name)
			player:SetAttribute("MissionCoins", ((player:GetAttribute("MissionCoins") :: number?) or 0) + 1)
			local root = (player.Character :: any).HumanoidRootPart
			table.insert(taken.log, `{coin.Name} at {math.floor(os.clock() * 100) / 100}, {math.round((root.Position - coin.Position).Magnitude)} studs away`)
		end
	end)
end
local chest = part("Chest", Vector3.new(4, 3, 3), Vector3.new(0, 2.5, -44), GOLD) -- behind the wall
local prompt = Instance.new("ProximityPrompt")
prompt.ActionText, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = "Open", 10, false
prompt.Parent = chest
Interact.prompt(prompt, { inSight = true }, function(player)
	taken.reached.chest += 1
	if Economy.earn(player, 100, "Chest") then
		taken.chest += 1
		player:SetAttribute("MissionChest", 1)
	end
end)

-- Five stars on their stands. The shapes come from Blender and wait in ServerStorage.StarPrize; the colours come from the theme.
-- Without the model there are plain parts, so the test game also starts in an empty place.
local themeColor = (require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Theme")) :: any).color
local LOOK: { [string]: { any } } = {
	StarBody = { themeColor.reward, Enum.Material.SmoothPlastic, 0 }, StarEdge = { (themeColor.reward :: Color3):Lerp(Color3.fromRGB(120, 50, 0), 0.5), Enum.Material.SmoothPlastic, 0 },
	StandBase = { Color3.fromRGB(43, 35, 80), Enum.Material.SmoothPlastic, 0 }, StandBody = { Color3.fromRGB(123, 97, 217), Enum.Material.SmoothPlastic, 0 },
	StandTop = { Color3.fromRGB(255, 241, 224), Enum.Material.SmoothPlastic, 0 }, StandGlow = { Color3.fromRGB(95, 227, 255), Enum.Material.Neon, 0 },
}
local prize = ServerStorage:FindFirstChild("StarPrize")
for i, at in { Vector3.new(0, 1, 18), Vector3.new(20, 1, 14), Vector3.new(-20, 1, 14), Vector3.new(29, 1, -17), Vector3.new(-29, 1, -17) } do
	local star = Instance.new("Model")
	star.Name = `Star{i}`
	if prize then
		for _, shape in prize:GetChildren() do
			local item, look = shape:Clone() :: any, LOOK[shape.Name]
			item.Color, item.Material, item.Reflectance = look[1], look[2], look[3]
			item.Anchored, item.CanTouch, item.CanCollide = true, false, string.match(shape.Name, "^Stand") ~= nil
			item.CastShadow = shape.Name ~= "StandGlow"
			item.CFrame += at
			item.Parent = if item.CanCollide then world else star
		end
		local light = Instance.new("PointLight") -- without it the shaded side of the star looks green in the blue light of the sky
		light.Color, light.Brightness, light.Range = themeColor.reward, 1.5, 9
		light.Parent = star:FindFirstChild("StarBody")
	else
		part("StarStand", Vector3.new(4, 1.5, 4), at + Vector3.new(0, 0.75, 0), LOOK.StandBody[1])
		part("StarBody", Vector3.new(2, 2, 1), at + Vector3.new(0, 3.55, 0), themeColor.reward, { CanCollide = false }).Parent = star
	end
	star.WorldPivot = CFrame.new(at + Vector3.new(0, 3.55, 0))
	star.Parent = world
	local middle = part(`Star{i}Spot`, Vector3.one, at + Vector3.new(0, 2.6, 0), GOLD, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local take = Instance.new("ProximityPrompt")
	take.ActionText, take.ObjectText, take.MaxActivationDistance, take.RequiresLineOfSight = "Take", "Star", 8, false
	take.Parent = middle
	Interact.prompt(take, {}, function(player)
		if not player:GetAttribute(star.Name) and Economy.earn(player, 25, "Star") then
			player:SetAttribute(star.Name, true)
			player:SetAttribute("TookStar", star.Name)
			player:SetAttribute("Stars", ((player:GetAttribute("Stars") :: number?) or 0) + 1)
		end
	end)
end
world.Parent = workspace

Players.PlayerAdded:Connect(spawnR15)
for _, player in Players:GetPlayers() do
	task.spawn(spawnR15, player)
end

local ask: { [string]: (Player, any) -> any } = {}

function ask.state(player)
	local data = PlayerData.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return {
		coins = data and data.coins, confetti = data and data.confetti, visits = data and data.visits, owned = data and data.owned, purchases = data and #data.purchases,
		settings = data and data.settings, putBack = MoveCheck.putBack, score = Suspicion.score(player), held = Suspicion.isHeld(player), signs = Suspicion.signs(player),
		at = root and root.Position, taken = taken, ready = player:GetAttribute("Ready"), ping = player:GetNetworkPing(), now = math.floor(os.clock() * 100) / 100,
	}
end

function ask.logic()
	local kits = { shared = ReplicatedStorage.Shared.Kit, server = script.Parent.Kit }
	local tests = require(script.Parent.PureTests)(function(name: string)
		local at: any = kits
		for step in string.gmatch(name, "%w+") do
			at = at[step]
		end
		return (require :: any)(at)
	end)
	local failed = {}
	for _, item in tests do
		local worked, problem = pcall(item.run)
		if not worked then
			table.insert(failed, `{item.name}: {problem}`)
		end
	end
	return { count = #tests, failed = failed }
end

-- Hands in the same receipt several times, some of them at the same moment.
function ask.purchase(player, options)
	local receipt = { PlayerId = player.UserId, ProductId = options.product or 1, PurchaseId = options.id, CurrencySpent = 1, PlaceIdWherePurchased = game.PlaceId }
	local answers, waiting = {}, options.times or 3
	for _ = 1, waiting do
		task.spawn(function()
			table.insert(answers, Purchases.process(receipt).Name)
		end)
	end
	local since = os.clock()
	while #answers < waiting and os.clock() - since < 60 do
		task.wait(0.1)
	end
	return { answers = answers, state = ask.state(player, nil) }
end

function ask.reach(player, name)
	local thing = world:FindFirstChild(name) :: any
	return Interact.canReach(player, thing, { inSight = name == "Chest", reach = 10 })
end

-- A device can claim that it touches every coin all the time. Answers which coins that would give, and how often.
function ask.fakeTouches(player, seconds)
	local given: { [string]: string }, since = {}, os.clock()
	while os.clock() - since < seconds do
		for i = 1, 10 do
			local coin = world:FindFirstChild(`Coin{i}`) :: BasePart
			if Interact.canReach(player, coin, { exact = true }) and Interact.notTooSoon(player, `Fake{i}`, 5) then
				MoveCheck.whenSure(player, function()
					local root = (player.Character :: any).HumanoidRootPart
					local far = (coin:GetClosestPointOnSurface(root.Position) - root.Position).Magnitude
					given[coin.Name] = `{given[coin.Name] or "studs away:"} {math.round(far * 10) / 10}`
				end)
			end
		end
		task.wait(0.05)
	end
	return given
end

function ask.move(player, at)
	MoveCheck.teleport(player, CFrame.new(at))
	return true
end

function ask.travel(player, at)
	return Travel.goAsync(player, CFrame.new(at))
end

function ask.hurt(player, amount)
	(player.Character :: any).Humanoid:TakeDamage(amount)
	return true
end

function ask.coins(player, amount)
	return Economy.earn(player, amount, "Test")
end

function ask.save(player)
	PlayerData.save(player)
	return true
end

function ask.erase(player)
	return { PlayerData.eraseAsync(player.UserId) }
end

---------------------------------------------------------------- the owner panel

-- Asks a device something, like its own script would. options: { who, name, value }
local relay = Instance.new("RemoteFunction")
relay.Name = "KitTestRelay"
relay.Parent = ReplicatedStorage
function ask.device(_, options)
	return relay:InvokeClient(Players:FindFirstChild(options.who) :: Player, options.name, options.value)
end

function ask.panel()
	return { state = Store.state, team = Store.team, emergency = Live.isEmergency(), shop = Live.isOn("Shop"), events = Events.list(), alerts = Store.alertsAsync(), boss = world:FindFirstChild("Boss") ~= nil }
end

function ask.member(_, userId)
	return Store.memberAsync(userId)
end

function ask.person(_, userId)
	return People.readAsync(userId)
end

function ask.log()
	return Log.readAsync(0)
end

function ask.set(player, values)
	for name, value in values do
		player:SetAttribute(name, value)
	end
	return true
end

function ask.give(player, values)
	PlayerData.change(player, function(data)
		for name, value in values do
			data[name] = value
		end
	end)
	return true
end

function ask.counts(player)
	return { counts = Session.counts(player), trial = PlayerData.isTrial(player), data = PlayerData.get(player) }
end

function ask.eraseId(_, userId)
	return { PlayerData.eraseAsync(userId) }
end

function ask.look(_, userId)
	return PlayerData.lookAsync(userId)
end

function ask.reread()
	Store.rereadAsync()
	return true
end

if game.GameId ~= 0 then -- only a published place has the services it needs
	LiveDoor.start(ask)
end
local door = Instance.new("BindableFunction")
door.Name = "KitTest"
door.OnInvoke = function(name: string, value: any, who: string?)
	local player = if who then Players:FindFirstChild(who) :: Player else Players:GetPlayers()[1]
	return ask[name](player, value)
end
door.Parent = ServerStorage
