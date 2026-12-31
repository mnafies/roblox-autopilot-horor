--!strict
-- For making videos, looking around, and small shows. Using a tool that would be unfair takes this visit out of the
-- leaderboards, rewards and numbers of the game (Session.spoil), and the movement check learns about it here on the server.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Economy = require(script.Parent.Parent.Parent.Economy)
local Interact = require(script.Parent.Parent.Parent.Interact)
local Live = require(script.Parent.Parent.Parent.Live)
local MoveCheck = require(script.Parent.Parent.Parent.MoveCheck)
local Panel = require(script.Parent.Parent.Panel)
local perPlayer = require(script.Parent.Parent.Parent.PerPlayer)
local PlayerData = require(script.Parent.Parent.Parent.PlayerData)
local Session = require(script.Parent.Parent.Parent.Session)
local Show = require(script.Parent.Parent.Parent.Show)
local World = require(script.Parent.Parent.Parent.World)

local GOLD = Color3.fromRGB(255, 205, 60)
local RAIN, RAIN_COINS, RAIN_LASTS = 45, 1, 40 -- how many coins fall, what each is worth, and seconds until they are gone
local STAGE_LASTS, SPOT_LASTS = 300, 20

local flying: { [Player]: boolean } = perPlayer()

---------------------------------------------------------------- creator tools

local function unseen(character: Model, on: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			local before = item:GetAttribute("KitSeen")
			if on and before == nil then
				item:SetAttribute("KitSeen", item.Transparency)
				item.Transparency = 1
			elseif not on and before ~= nil then
				item.Transparency = before :: number
				item:SetAttribute("KitSeen", nil)
			end
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = if on then Enum.HumanoidDisplayDistanceType.None else Enum.HumanoidDisplayDistanceType.Viewer
	end
end

local TOOLS: { [string]: { label: string, note: string, isOn: (Player) -> boolean, set: (Player, boolean) -> any } } = {
	Fly = {
		label = "Fly", note = "Move with the usual keys or stick, jump goes up",
		isOn = function(player)
			return flying[player] == true
		end,
		set = function(player, on)
			flying[player] = on or nil
			Session.spoil(player)
			MoveCheck.setFree(player, on)
			return { tool = "Fly", on = on }
		end,
	},
	Invisible = {
		label = "Invisible", note = "Nobody sees you, not even your name",
		isOn = function(player)
			return Panel.unseen[player] == true
		end,
		set = function(player, on)
			Panel.unseen[player] = on or nil
			Session.spoil(player)
			if player.Character then
				unseen(player.Character, on)
			end
			Panel.refresh(player)
			return nil
		end,
	},
	Everything = {
		label = "Try every item", note = "Only for this visit, nothing is saved",
		isOn = function(player)
			return Session.hasEverything(player)
		end,
		set = function(player, on)
			Session.giveEverything(player, on)
			PlayerData.publish(player)
			return nil
		end,
	},
}

Panel.page("Creator", { order = 10 }, function(actor)
	local items: { any } = {
		{ type = "text", text = if Session.counts(actor.player) then "After you use one of the first three, or play as a new player, this visit does not count: no coins from playing, no leaderboard, no numbers." else "This visit does not count any more, until you join again.", tone = if Session.counts(actor.player) then nil else "bad" },
	}
	for _, name in { "Fly", "Invisible", "Everything" } do
		local tool = TOOLS[name]
		local on = tool.isOn(actor.player)
		table.insert(items, { type = "row", text = tool.label, note = tool.note, tone = if on then "good" else nil, buttons = {
			{ text = if on then "Turn off" else "Turn on", kind = if on then "primary" else "quiet", act = "CreatorTool", args = { tool = name, on = not on } },
		} })
	end
	table.insert(items, { type = "row", text = "Camera for videos", note = "Flies alone, without anything on the screen. Your character stays here", buttons = { { text = "Start", kind = "quiet", tool = "Cinematic" } } })
	local trial = PlayerData.isTrial(actor.player)
	table.insert(items, { type = "row", text = "Play as a new player", note = "With an empty save that is thrown away. Yours stays safe", tone = if trial then "good" else nil, buttons = {
		{ text = if trial then "Back to my save" else "Start", kind = if trial then "primary" else "quiet", act = "NewPlayer", args = { on = not trial } },
	} })
	table.insert(items, { type = "head", text = "Time in this server" })
	local times = {}
	for _, item in { { 6, "Morning" }, { 13, "Noon" }, { 18, "Evening" }, { 23, "Night" }, { -1, "Normal" } } do
		table.insert(times, { text = item[2], kind = "quiet", act = "World", args = { clock = item[1] } })
	end
	table.insert(items, { type = "buttons", buttons = times })
	table.insert(items, { type = "head", text = "Weather in this server" })
	local weathers = {}
	for _, name in World.WEATHERS do
		table.insert(weathers, { text = name, kind = "quiet", act = "World", args = { weather = name } })
	end
	table.insert(items, { type = "buttons", buttons = weathers })
	return { title = "Creator tools", items = items }
end)

Panel.action("CreatorTool", {
	args = { tool = Check.oneOf({ "Fly", "Invisible", "Everything" }), on = Check.boolean },
	run = function(actor, args)
		local tool = TOOLS[args.tool]
		return true, `{tool.label}: {if args.on then "on" else "off"}`, tool.set(actor.player, args.on)
	end,
})

Panel.action("NewPlayer", {
	args = { on = Check.boolean },
	run = function(actor, args)
		if not PlayerData.get(actor.player) then
			return false, "Your save is still loading"
		end
		PlayerData.setTrial(actor.player, args.on)
		return true, if args.on then "You are a new player now" else "This is your own save again"
	end,
})

Panel.action("World", {
	args = { clock = Check.optional(Check.integer(-1, 24)), weather = Check.optional(Check.oneOf(World.WEATHERS)) },
	run = function(_, args)
		if args.clock then
			World.setClock(if args.clock < 0 then nil else args.clock)
		end
		if args.weather then
			World.setWeather("Owner", args.weather)
		end
		return true, if args.weather then `Weather in this server: {args.weather}` else `Time in this server: {if (args.clock or -1) < 0 then "normal" else `{args.clock}:00`}`
	end,
})

---------------------------------------------------------------- moments

local function rootOf(player: Player): BasePart?
	return (player.Character and player.Character.PrimaryPart) :: BasePart?
end

local function ground(at: Vector3, skip: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	local hit = workspace:Raycast(at + Vector3.new(0, 25, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position
end

local function part(name: string, size: Vector3, props: { [string]: any }): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.Anchored, item.CanCollide = name, size, true, false
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for key, value in props do
		(item :: any)[key] = value
	end
	return item
end

-- A soft glow around somebody, seen by everybody, for a while.
local function glow(player: Player, color: Color3, seconds: number)
	local character, root = player.Character, rootOf(player)
	if not character or not root then
		return
	end
	local outline = Instance.new("Highlight")
	outline.Name, outline.FillTransparency, outline.FillColor, outline.OutlineColor = "KitGlow", 0.85, color, color
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = character
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = color, 2, 16
	light.Parent = root
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color, sparks.Rate, sparks.Lifetime, sparks.Speed = ColorSequence.new(color), 14, NumberRange.new(1, 1.6), NumberRange.new(2, 4)
	sparks.Size, sparks.SpreadAngle, sparks.LightEmission = NumberSequence.new(0.35, 0), Vector2.new(180, 180), 0.6
	sparks.Parent = root
	for _, item in { outline, light, sparks } :: { Instance } do
		Debris:AddItem(item, seconds)
	end
end

local function coinRain(player: Player): string?
	local root = rootOf(player)
	if not root then
		return "You have no character now"
	elseif workspace:FindFirstChild("KitCoinRain") then
		return "Coins are falling already"
	elseif not Live.isOn("Gifts") then
		return "Gifts are closed now"
	end
	local folder = Instance.new("Folder")
	folder.Name = "KitCoinRain"
	folder.Parent = workspace
	Debris:AddItem(folder, RAIN_LASTS)
	local skip: { Instance } = { folder }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	task.spawn(function()
		for i = 1, RAIN do
			local angle, far = math.random() * math.pi * 2, 6 + math.random() * 26
			local spot = ground(root.Position + Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far), skip)
			if spot and folder.Parent then
				local coin = part("Coin", Vector3.new(0.4, 2, 2), { Shape = Enum.PartType.Cylinder, Color = GOLD, Material = Enum.Material.Metal, CFrame = CFrame.new(spot + Vector3.new(0, 45, 0)) * CFrame.Angles(0, angle, 0) })
				local free = true
				Interact.touch(coin, { wait = 5 }, function(taker)
					if free and Economy.earn(taker, RAIN_COINS, "CoinRain") then
						free = false
						coin:Destroy()
					end
				end)
				coin.Parent = folder
				TweenService:Create(coin, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, angle, 0) }):Play()
			end
			if i % 3 == 0 then
				task.wait(0.15)
			end
		end
	end)
	return nil
end

local function stage(player: Player): string?
	local root = rootOf(player)
	if not root then
		return "You have no character now"
	end
	local old = workspace:FindFirstChild("KitStage")
	if old then
		old:Destroy()
		return nil
	end
	local ahead = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	ahead = if ahead.Magnitude > 0.1 then ahead.Unit else Vector3.zAxis
	local spot = ground(root.Position + ahead * 18, { player.Character :: Instance })
	if not spot then
		return "There is no ground in front of you"
	end
	local model = Instance.new("Model")
	model.Name = "KitStage"
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	part("Rim", Vector3.new(0.8, 21, 21), { Shape = Enum.PartType.Cylinder, Color = GOLD, Material = Enum.Material.Neon, CFrame = CFrame.new(spot + Vector3.new(0, 0.4, 0)) * flat, CanCollide = true }).Parent = model
	part("Floor", Vector3.new(1.2, 20, 20), { Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(70, 60, 110), CFrame = CFrame.new(spot + Vector3.new(0, 0.6, 0)) * flat, CanCollide = true }).Parent = model
	for i = 0, 3 do
		local angle = i * math.pi / 2 + math.pi / 4
		local at = spot + Vector3.new(math.cos(angle) * 9, 9, math.sin(angle) * 9)
		local lamp = part("Lamp", Vector3.new(1, 1, 1), { Shape = Enum.PartType.Ball, Color = Color3.fromHSV(i / 4, 0.4, 1), Material = Enum.Material.Neon, CFrame = CFrame.lookAt(at, spot) })
		local light = Instance.new("SpotLight")
		light.Color, light.Brightness, light.Range, light.Angle, light.Face = lamp.Color, 3, 24, 60, Enum.NormalId.Front
		light.Parent = lamp
		lamp.Parent = model
	end
	model.Parent = workspace
	Debris:AddItem(model, STAGE_LASTS)
	return nil
end

local MOMENTS: { { name: string, label: string, note: string, run: (Player) -> string? } } = {
	{
		name = "Entrance", label = "My entrance", note = "Everybody hears that you are here, and you glow",
		run = function(player)
			glow(player, GOLD, SPOT_LASTS)
			Show.send(nil, "News", { text = "★ The owner is here!" })
			Show.send(nil, "Fireworks", { seconds = 5 })
			return nil
		end,
	},
	{ name = "CoinRain", label = "Coin rain", note = `{RAIN} coins fall around you, {RAIN_COINS} each`, run = coinRain },
	{
		name = "Fireworks", label = "Fireworks", note = "For 15 seconds",
		run = function()
			Show.send(nil, "Fireworks", { seconds = 15 })
			return nil
		end,
	},
	{ name = "Stage", label = "Stage", note = "Comes in front of you and goes after 5 minutes. Press again to take it away", run = stage },
}

for _, moment in MOMENTS do
	Panel.pins[moment.name] = { text = moment.label, act = "Moment", args = { name = moment.name } }
end

Panel.page("Moments", { order = 11 }, function()
	local items: { any } = {}
	for _, moment in MOMENTS do
		table.insert(items, { type = "row", text = moment.label, note = moment.note, buttons = { { text = "Go", act = "Moment", args = { name = moment.name } } } })
	end
	table.insert(items, { type = "head", text = "A light on somebody" })
	for _, player in Players:GetPlayers() do
		table.insert(items, { type = "row", text = player.DisplayName, buttons = { { text = "Spotlight", kind = "quiet", act = "Spotlight", args = { who = player.UserId } } } })
	end
	return { title = "Moments", items = items }
end)

Panel.action("Moment", {
	args = { name = Check.oneOf({ "Entrance", "CoinRain", "Fireworks", "Stage" }) },
	run = function(actor, args)
		for _, moment in MOMENTS do
			if moment.name == args.name then
				local problem = moment.run(actor.player)
				return problem == nil, problem or moment.label
			end
		end
		return false, "There is no such moment"
	end,
})

Panel.action("Spotlight", {
	args = { who = Check.integer(-1e15, 1e15) }, -- not a target: the owner may choose themselves
	run = function(_, args)
		local player = Players:GetPlayerByUserId(args.who)
		if not player or not rootOf(player) then
			return false, "This player is not here now"
		end
		glow(player, Color3.fromRGB(255, 245, 200), SPOT_LASTS)
		Show.send(nil, "News", { text = `★ Everybody, look at {player.DisplayName}!` })
		return true, `A light on {player.Name}`, { about = args.who }
	end,
})

local Creator = {}

function Creator.start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			flying[player] = nil -- the new body has to follow the rules again
			character.DescendantAdded:Connect(function(item)
				if Panel.unseen[player] and (item:IsA("BasePart") or item:IsA("Decal")) then
					task.defer(unseen, character, true)
				end
			end)
			if Panel.unseen[player] then
				unseen(character, true)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Creator
