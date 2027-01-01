--!strict
-- The test room as a game, and the questions tests ask on the server: game.ServerStorage.KitTest:Invoke("state")

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local server = script.Parent
local Kit = require(server.Kit.Kit)
local Chapters = require(server.Kit.Story.Chapters)
local Director = require(server.Kit.Story.Director)
local Downed = require(server.Kit.Story.Downed)
local Hiding = require(server.Kit.Story.Hiding)
local Interact = require(server.Kit.Interact)
local Monster = require(server.Kit.Story.Monster)
local MoveCheck = require(server.Kit.MoveCheck)
local Noise = require(server.Kit.Story.Noise)
local PlayerData = require(server.Kit.PlayerData)
local Safe = require(server.Kit.Story.Safe)
local Scares = require(server.Kit.Story.Scares)
local Scenarios = require(server.Scenarios)
local Story = require(server.Kit.Story.Story)
local Suspicion = require(server.Kit.Suspicion)
local Supplies = require(server.Kit.Story.Supplies)
local World = require(server.World)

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

local args = Scenarios.args()
World.build()
Kit.start()
Story.start()

---------------------------------------------------------------- the game: a key, a door, a lever, a way out

Interact.prompt(World.doorPrompt, {}, function(player)
	if Supplies.groupHas("Door") then
		Supplies.spend("Door")
		Noise.make(World.door.Position, "Door", player)
		World.door:Destroy()
		World.spot(126, 26) -- the monster can get there from now on
		World.spot(78, 26)
		World.spot(78, -26)
	end
end)
Interact.prompt(World.leverPrompt, {}, function(player)
	if World.gate.Parent then
		World.leverPrompt.Enabled = false
		World.gate:Destroy()
		Noise.make(World.leverPrompt.Parent.Position, "Alarm", player, 140) -- everybody hears it, also the monster
		Scares.play("Slam", "the lever")
		Chapters.gate(World.exit, 30, function()
			Chapters.finish()
			Chapters.ending("Out")
			workspace:SetAttribute("Finished", true)
		end)
	end
end)
Interact.prompt(World.bottlePrompt, {}, function(player)
	if Supplies.give(player, "Decoy") then
		World.bottle.Parent = nil
	end
end)

if not (args and args.noMonster) then
	Monster.spawn("Walker", World.monster())
end
Players.PlayerAdded:Connect(spawnR15)
for _, player in Players:GetPlayers() do
	task.spawn(spawnR15, player)
end
task.spawn(Story.begin, nil, args and args.people)

---------------------------------------------------------------- questions

local ask: { [string]: (Player, any) -> any } = {}

function ask.state(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local walker = Monster.list[1]
	local data = PlayerData.get(player)
	return {
		at = root and root.Position, life = Downed.life(player), stance = player.Character and player.Character:GetAttribute("Stance"), speed = humanoid and humanoid.WalkSpeed, hip = humanoid and humanoid.HipHeight,
		breath = player:GetAttribute("Breath"), hidden = player:GetAttribute("Hidden"), known = Hiding.isKnown(player), battery = Supplies.count(player, "Battery"), decoy = Supplies.count(player, "Decoy"), key = Supplies.has(player, "Door"),
		safe = root ~= nil and Safe.at(root.Position) ~= nil, place = Chapters.place, tries = Chapters.tries, story = data and data.story, signs = Suspicion.signs(player), phase = Director.phase(), pressure = Director.pressure(player), putBack = MoveCheck.putBack,
		monster = walker and { mood = walker.brain.mood, at = walker.root.Position, sure = walker.brain.sure, source = walker.brain.source }, storyMode = workspace:GetAttribute("KitStoryMode"), finished = workspace:GetAttribute("Finished"),
	}
end

function ask.log()
	return { monster = Monster.log, director = Director.log, chapters = Chapters.log, scares = Scares.log }
end

function ask.graph()
	return Director.graph
end

function ask.move(player, at)
	MoveCheck.teleport(player, CFrame.new(at))
	return true
end

function ask.hurt(player)
	return Downed.hurt(player)
end

function ask.noise(_, options)
	Noise.make(options.at, options.kind, nil, options.range)
	return true
end

function ask.hold(_, why)
	Director.hold(why)
	return true
end

function ask.scare(player, name)
	return Scares.play(name, "a test", player)
end

function ask.give(player, options)
	for name, count in options do
		player:SetAttribute(`Has{name}`, count)
	end
	return true
end

local door = Instance.new("BindableFunction")
door.Name = "KitTest"
door.OnInvoke = function(name: string, value: any, who: string?)
	local player = if who then Players:FindFirstChild(who) :: Player else Players:GetPlayers()[1]
	return ask[name](player, value)
end
door.Parent = ServerStorage

if args and args.scenario then
	Scenarios.run(args)
end
