--!strict
-- Starts the horror half of the kit on the server. The game's Main script calls Kit.start(), then Story.start(), puts its
-- monsters and scares into the world, and calls Story.begin(). A server that is only a lobby does not start it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(script.Parent.Chapters)
local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Decoy = require(script.Parent.Decoy)
local Director = require(script.Parent.Director)
local Downed = require(script.Parent.Downed)
local Hiding = require(script.Parent.Hiding)
local Lamp = require(script.Parent.Lamp)
local Monster = require(script.Parent.Monster)
local Noise = require(script.Parent.Noise)
local Ping = require(script.Parent.Ping)
local Remotes = require(script.Parent.Parent.Remotes)
local Safe = require(script.Parent.Safe)
local Scares = require(script.Parent.Scares)
local Stance = require(script.Parent.Stance)
local Supplies = require(script.Parent.Supplies)

local WAIT = 25 -- seconds for the rest of a group that is on its way here
local AWAY = 14 -- studs from the start after which somebody plays, whatever their device says

local Story = {}

-- Story Mode is for the whole group, and one person who needs it is enough. Nobody is told who that was.
local function mode()
	local on = false
	for _, player in Players:GetPlayers() do
		on = on or player:GetAttribute("WantsStory") == true
	end
	if workspace:GetAttribute("KitStoryMode") ~= on then
		workspace:SetAttribute("KitStoryMode", on)
	end
end

function Story.start()
	workspace:SetAttribute("KitStory", true) -- devices look at this
	Remotes.on("StoryMode", { rate = 1, burst = 4, args = { Check.boolean } }, function(player, on)
		player:SetAttribute("WantsStory", on)
		mode()
	end)
	-- How far up or down somebody looks, for their lamp and their head on the other devices.
	Remotes.on("Look", { rate = 6, burst = 12, args = { Check.integer(-90, 90) } }, function(player, pitch)
		if player.Character then
			player.Character:SetAttribute("LookPitch", pitch)
		end
	end)
	mode()
	Players.PlayerRemoving:Connect(function()
		task.defer(mode)
	end)
	-- Whoever still reads the first screen is not in the story yet: nothing sees, hears or hunts them. Walking off ends that too,
	-- so it is no way to stay hidden.
	Remotes.on("Here", { rate = 1, burst = 2, args = {} }, function(player)
		player:SetAttribute("Here", true)
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for index, player in Players:GetPlayers() do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and player:GetAttribute("Ready") and not player:GetAttribute("Here") and (root.Position - Chapters.spot(index).Position).Magnitude > AWAY then
					player:SetAttribute("Here", true)
				end
			end
		end
	end)
	Safe.start()
	Supplies.start()
	Stance.start()
	Lamp.start()
	Noise.start()
	Decoy.start()
	Hiding.start()
	Chapters.start()
	Downed.start()
	Scares.start()
	Ping.start()
	Director.start()
	Monster.start()
end

-- Waits for the group and opens the story where it left off. wanted: a chapter somebody picked. people: how many are coming.
function Story.begin(wanted: number?, people: number?)
	local since = os.clock()
	while #Players:GetPlayers() < (people or 1) and (os.clock() - since < WAIT or #Players:GetPlayers() == 0) do
		task.wait(0.2)
	end
	Chapters.begin(wanted)
end

return Story
