--!strict
-- Things bought with Robux. What a product gives is written in Server/Products. Its id comes from Shared/Ids.
-- Developer products are given once each and only then confirmed to Roblox. Passes are asked for again and again instead of
-- saved, because they can be bought outside the game, refunded, or be a free trial.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ids = require(ReplicatedStorage.Shared.Ids)
local PanelGifts = require(script.Parent.PanelGifts)
local perPlayer = require(script.Parent.PerPlayer)
local PlayerData = require(script.Parent.PlayerData)
local Products = require(script.Parent.Parent.Products)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local CHECK_EVERY, RETRY_AFTER = 60, 10 -- seconds; Roblox remembers the answers, so asking is cheap

local Purchases = {}
Purchases.failed = Signal.new() -- (user id, product name, purchase id): paid, and not given yet

local byId: { [number]: string } = {}
local passes: { [Player]: { [string]: boolean } } = {}
local justBought: { [Player]: { [string]: number } } = perPlayer()
local BELIEVED = 300 -- seconds a pass counts right after buying, even while Roblox still says no

-- What Roblox calls for every bought product, again and again until it hears that it was given.
function Purchases.process(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local name = byId[receipt.ProductId]
	local grant = name and Products[name]
	if not grant then
		warn(`Product {receipt.ProductId} is not in Ids and Products, so it cannot be given`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(receipt.PurchaseId)
	if player and PlayerData.receiveAsync(player, id, PanelGifts.bought(name, id, grant, os.time())) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	Purchases.failed:Fire(receipt.PlayerId, name, id)
	return Enum.ProductPurchaseDecision.NotProcessedYet -- given on their next visit
end

-- Also true during a free trial. Give nothing lasting for it.
function Purchases.hasPass(player: Player, name: string): boolean
	return passes[player] ~= nil and passes[player][name] == true
end

local function setPass(player: Player, name: string, active: boolean)
	if player.Parent == Players then
		passes[player] = passes[player] or {}
		passes[player][name] = active or nil
		player:SetAttribute(`Pass_{name}`, active or nil)
	end
end

-- Without an answer from Roblox the player keeps what they had.
local function checkPass(player: Player, name: string, id: number): boolean
	local answered, status = pcall(function()
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, id)
	end)
	if answered then
		local bought = justBought[player] and justBought[player][name]
		setPass(player, name, status.Active == true or (bought ~= nil and os.clock() - bought < BELIEVED))
	end
	return answered
end

local function watch(player: Player)
	while player.Parent == Players and next(Ids.passes) do
		local all = true
		for name, id in Ids.passes do
			all = checkPass(player, name, id) and all
		end
		task.wait(if all then CHECK_EVERY else RETRY_AFTER)
	end
end

function Purchases.start()
	for name, id in Ids.products do
		assert(Products[name], `Ids.products.{name} has no grant in Server/Products`)
		byId[id] = name
	end
	MarketplaceService.ProcessReceipt = Purchases.process :: any
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		for name, passId in Ids.passes do
			if bought and passId == id then
				justBought[player] = justBought[player] or {}
				justBought[player][name] = os.clock()
				setPass(player, name, true) -- reported by Roblox to the server, so it can be believed
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		passes[player] = nil
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return Purchases
