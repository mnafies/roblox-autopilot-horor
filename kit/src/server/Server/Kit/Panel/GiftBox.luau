--!strict
-- Hands out gifts and takes them back. A gift has a name, and a save takes each name once: pressing twice, two servers, or a
-- message that arrives again make no difference.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig) :: any
local Live = require(script.Parent.Parent.Live)
local PanelGifts = require(script.Parent.Parent.PanelGifts)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Show = require(script.Parent.Parent.Show)
local Store = require(script.Parent.Store)
local Words = require(script.Parent.Words)

local GiftBox = {}

export type Gift = PanelGifts.Gift

function GiftBox.words(gift: Gift): string
	local parts = {}
	if gift.coins then
		table.insert(parts, Words.count(gift.coins, "coin"))
	end
	if gift.item then
		table.insert(parts, Config.items[gift.item] and Config.items[gift.item].label or gift.item)
	end
	return table.concat(parts, " and ")
end

-- Items without a price in coins are the ones that cost Robux.
function GiftBox.isPaid(item: string): boolean
	return Config.items[item] ~= nil and Config.items[item].price == nil
end

-- For a form: items this role may give away.
function GiftBox.options(role: string): { { any } }
	local list = {}
	for name, def in Config.items do
		if role == "Owner" or not GiftBox.isPaid(name) then
			table.insert(list, { name, def.label })
		end
	end
	table.sort(list, function(a: any, b: any)
		return a[2] < b[2]
	end)
	table.insert(list, 1, { "", "No item" })
	return list
end

local function put(player: Player, data: any, id: string, gift: Gift, from: string)
	if PanelGifts.apply(data, id, gift, os.time()) then
		Show.say(player, `You got {GiftBox.words(gift)} from {from}!`, "good")
	end
end

-- Gives it now, or as soon as that player's save is open somewhere. Answers whether that is certain.
function GiftBox.giveAsync(userId: number, id: string, gift: Gift, from: string): boolean
	local player = Players:GetPlayerByUserId(userId)
	if player and PlayerData.get(player) and not PlayerData.isTrial(player) then
		PlayerData.change(player, function(data)
			put(player, data, id, gift, from)
		end)
		return true
	end
	return PlayerData.messageAsync(userId, { kind = "Gift", id = id, gift = gift, from = from })
end

function GiftBox.takeBackAsync(userId: number, id: string): boolean
	local player = Players:GetPlayerByUserId(userId)
	if player and PlayerData.get(player) and not PlayerData.isTrial(player) then
		PlayerData.change(player, function(data)
			PanelGifts.takeBack(data, id, os.time())
		end)
		return true
	end
	return PlayerData.messageAsync(userId, { kind = "TakeBack", id = id })
end

-- The gifts for everyone who plays, for one player.
local function shared(player: Player)
	if not Live.isOn("Gifts") or not PlayerData.get(player) or PlayerData.isTrial(player) then
		return
	end
	local data = PlayerData.get(player)
	for _, gift in Store.state.gifts do
		if gift.untilAt > os.time() and not (data.gifts and data.gifts[gift.id]) then
			PlayerData.change(player, function(save)
				put(player, save, gift.id, { coins = gift.coins, item = gift.item }, "the team")
			end)
		end
	end
end

function GiftBox.start()
	PlayerData.onMessage("Gift", function(player, data, message)
		put(player, data, message.id, message.gift, message.from)
	end)
	PlayerData.onMessage("TakeBack", function(_, data, message)
		PanelGifts.takeBack(data, message.id, os.time())
	end)
	PlayerData.opened:Connect(shared)
	Live.changed:Connect(function()
		for _, player in Players:GetPlayers() do
			shared(player)
		end
	end)
end

return GiftBox
