--!strict
-- Coins and items. Amounts and prices exist only here and in GameConfig. A device can ask for an item by name, no more.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(script.Parent.Analytics)
local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Live = require(script.Parent.Live)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local Session = require(script.Parent.Session)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Suspicion = require(script.Parent.Suspicion)

local Economy = {}
Economy.earned = Signal.new() -- (player, amount), coins from playing

-- Coins from playing. Answers false, and gives nothing, while the player is held for suspicion or uses creator tools.
function Economy.earn(player: Player, amount: number, reason: string): boolean
	assert(amount > 0 and amount % 1 == 0, "coins are whole numbers above zero")
	if Suspicion.isHeld(player) or not Session.counts(player) then
		return false
	end
	local coins = amount * Live.coinFactor()
	PlayerData.change(player, function(data)
		data.coins += coins
		Analytics.coins(player, coins, data.coins, reason)
	end)
	Economy.earned:Fire(player, coins)
	return true
end

function Economy.owns(player: Player, item: string): boolean
	local data = PlayerData.get(player)
	return data ~= nil and (data.owned[item] == true or Session.hasEverything(player))
end

-- Buys an item with coins. The save has to be open: a wish made earlier should not take coins later.
function Economy.buy(player: Player, item: string): boolean
	local def = Config.items[item]
	local data = PlayerData.get(player)
	if not Live.isOn("Shop") or not def or not def.price or not data or data.owned[item] or data.coins < def.price then
		return false
	end
	PlayerData.change(player, function(save)
		save.coins -= def.price
		save.owned[item] = true
		Analytics.coins(player, -def.price, save.coins, item)
	end)
	PlayerData.save(player)
	return true
end

function Economy.start()
	local names = {}
	for name in Config.items do
		table.insert(names, name)
	end
	Remotes.on("BuyItem", { rate = 2, burst = 5, args = { Check.oneOf(names) } }, function(player, item)
		Economy.buy(player, item)
	end)
end

return Economy
