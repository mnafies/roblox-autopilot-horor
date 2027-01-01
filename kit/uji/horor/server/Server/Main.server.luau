--!strict
-- The test room as a game, and the questions tests ask on the server: game.ServerStorage.KitTest:Invoke("state")

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local server = script.Parent
local Kit = require(server.Kit.Kit)
local Arrival = require(server.Kit.Story.Arrival)
local Between = require(server.Kit.Story.Between)
local Chapters = require(server.Kit.Story.Chapters)
local Director = require(server.Kit.Story.Director)
local Downed = require(server.Kit.Story.Downed)
local Groups = require(server.Groups)
local Hiding = require(server.Kit.Story.Hiding)
local Interact = require(server.Kit.Interact)
local Lobby = require(server.Kit.Lobby)
local Monster = require(server.Kit.Story.Monster)
local MoveCheck = require(server.Kit.MoveCheck)
local Narration = require(server.Kit.Story.Narration)
local Noise = require(server.Kit.Story.Noise)
local Place = require(game:GetService("ReplicatedStorage").Shared.Kit.Place)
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
local isLobby = Place.role == "Lobby"
Groups.prepare(args)
if isLobby then
	World.buildLobby()
	Kit.start()
	Lobby.start()
else
	World.build()
	Kit.start()
	Story.start()
	Between.start()
end

---------------------------------------------------------------- the game: a key, a door, a lever, a way out

local function theStory()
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
				if Arrival.hasLobby() and #Between.askAsync({ answer = "The lever was never broken. Somebody held it from the other side.", next = "The second part" }) > 0 then
					Chapters.begin(2)
				end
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
end
if not isLobby then
	theStory()
end
Players.PlayerAdded:Connect(spawnR15)
for _, player in Players:GetPlayers() do
	task.spawn(spawnR15, player)
end
if not isLobby then
	task.spawn(Arrival.beginAsync, args and args.people)
end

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

function ask.say(_, options)
	return Narration.say(options.name, options)
end

function ask.give(player, options)
	for name, count in options do
		player:SetAttribute(`Has{name}`, count)
	end
	return true
end

function ask.groups()
	local all = {}
	for id, group in Lobby.groups do
		table.insert(all, { id = id, group = group })
	end
	return { groups = all, log = Lobby.log }
end

function ask.fake(_, how)
	Groups.move = how
	return true
end

function ask.offer(player, options)
	Groups.offer(player, options)
	return true
end

function ask.between(_, options)
	task.spawn(Between.askAsync, options)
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
