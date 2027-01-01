--!strict
-- Story Mode, the gentler threat, is for the whole group. The leader can switch it on in the lobby, and one person who has it in
-- their own settings is enough too. The screen never says whose wish it was.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Remotes = require(script.Parent.Parent.Remotes)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local StoryMode = {}
StoryMode.changed = Signal.new() -- (player) told its wish

local started, everybody, chosen = false, false, false

function StoryMode.isWanted(player: Player): boolean
	return player:GetAttribute("WantsStory") == true
end

local function show()
	if not everybody then
		return
	end
	local on = chosen
	for _, player in Players:GetPlayers() do
		on = on or StoryMode.isWanted(player)
	end
	if workspace:GetAttribute("KitStoryMode") ~= on then
		workspace:SetAttribute("KitStoryMode", on)
	end
end

-- What the group chose in the lobby.
function StoryMode.choose(on: boolean)
	chosen = on
	show()
end

-- oneGroup: this server holds one group, so the mode holds for all of it. A lobby has many.
function StoryMode.start(oneGroup: boolean)
	everybody = everybody or oneGroup
	if not started then
		started = true
		Remotes.on("StoryMode", { rate = 1, burst = 4, args = { Check.boolean } }, function(player, on)
			player:SetAttribute("WantsStory", on)
			show()
			StoryMode.changed:Fire(player)
		end)
		Players.PlayerRemoving:Connect(function()
			task.defer(show)
		end)
	end
	show()
end

return StoryMode
