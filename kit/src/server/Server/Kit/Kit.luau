--!strict
-- Starts the server half of the kit. The game's own Main script calls Kit.start() first, and then starts its own parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Poses = require(ReplicatedStorage.Shared.Kit.Poses)

local Analytics = require(script.Parent.Analytics)
local Economy = require(script.Parent.Economy)
local Events = require(script.Parent.Panel.Events)
local GiftBox = require(script.Parent.Panel.GiftBox)
local Live = require(script.Parent.Live)
local MoveCheck = require(script.Parent.MoveCheck)
local Panel = require(script.Parent.Panel.Panel)
local PlayerData = require(script.Parent.PlayerData)
local Purchases = require(script.Parent.Purchases)
local Rejoin = require(script.Parent.Rejoin)
local Remotes = require(script.Parent.Remotes)
local Settings = require(script.Parent.Settings)
local Show = require(script.Parent.Show)
local Suspicion = require(script.Parent.Suspicion)
local Travel = require(script.Parent.Travel)

local Kit = {}

local function gestures()
	local names = {}
	for name in Poses.list do
		table.insert(names, name)
	end
	local count = 0
	Remotes.on("Gesture", { rate = 1, burst = 4, args = { Check.oneOf(names) } }, function(player, name)
		local character = player.Character
		if character then
			count += 1 -- the number makes the same gesture twice in a row a change
			character:SetAttribute("Gesture", `{name} {count}`)
		end
	end)
end

function Kit.start()
	Suspicion.start(Config.kickCheaters)
	Live.start()
	Show.start()
	GiftBox.start() -- before the first save opens
	PlayerData.start()
	Remotes.start()
	Settings.start()
	Economy.start()
	Purchases.start()
	MoveCheck.start()
	Travel.start()
	Rejoin.start()
	gestures()
	Events.start()
	Panel.start()
	-- "Ready" is when the player sees the world. Before that a round should not count on them.
	Remotes.on("Ready", { rate = 1, burst = 2, args = { Check.number(0, 600) } }, function(player, seconds)
		if not player:GetAttribute("Ready") then
			player:SetAttribute("Ready", true)
			Analytics.event(player, "LoadSeconds", math.round(seconds))
		end
	end)
	Remotes.on("SmootherOffer", { rate = 1, burst = 2, args = { Check.boolean } }, function(player, yes)
		Analytics.event(player, "SmootherOffer", 1, { if yes then "Yes" else "No" })
	end)
end

return Kit
