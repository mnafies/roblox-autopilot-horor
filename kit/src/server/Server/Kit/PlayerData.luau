--!strict
-- What the game remembers about each player. ProfileStore keeps one server in charge of a save, and saves every few
-- minutes, when the player leaves, and when the server closes. The player's own device gets a copy to show, never the save.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local perPlayer = require(script.Parent.PerPlayer)
local ProfileStore = require(script.Parent.ThirdParty.ProfileStore)
local Receipts = require(script.Parent.Receipts)
local Session = require(script.Parent.Session)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local StoryRules = require(ReplicatedStorage.Shared.Kit.StoryRules)
local Suspicion = require(script.Parent.Suspicion)

-- New fields can be added at any time, here or in GameConfig.data: old saves get the default.
local TEMPLATE: { [string]: any } = {
	coins = 0,
	owned = {}, -- [item id] = true
	purchases = {}, -- ids of purchases that were already given
	bought = {}, -- the same purchases to look at: { id, name, at }
	gifts = {}, -- [gift id] = what it gave, see PanelGifts
	codes = {}, -- [gift code] = when it was used
	playSeconds = 0,
	settings = { Phone = {}, PC = {}, Console = {} }, -- only what the player changed, see SettingsSpec
	visits = 0,
	story = StoryRules.new(), -- chapters, the furthest place, secrets and endings
}
for key, value in Config.data do
	assert(TEMPLATE[key] == nil, `GameConfig.data.{key} is a name the kit uses`)
	TEMPLATE[key] = value
end
TEMPLATE.version = #Config.migrations + 1

local OPEN_TIMEOUT = 120 -- seconds; longer than ProfileStore needs to take a save over from another server
local HIDDEN = { purchases = true, bought = true, gifts = true, codes = true } -- never sent to the player's device

local store = ProfileStore.New("PlayerData", TEMPLATE)
if RunService:IsStudio() and workspace:GetAttribute("KitForget") == true then
	store = store.Mock -- everybody starts empty, and nothing is kept
end
local profiles: { [Player]: any } = {}
local joined: { [Player]: number } = {} -- since when play time is not counted yet
local trials: { [Player]: any } = {} -- the save of an owner who plays as a new player; it is never stored
local waiting: { [Player]: { (any) -> () } } = {} -- changes made while the save is still loading
local remote: RemoteEvent
local handlers: { [string]: (player: Player, data: any, message: any) -> () } = {}
local erasers: { [string]: (userId: number) -> boolean } = {}

local PlayerData = {}
PlayerData.opened = Signal.new() -- (player, data)

local function keyOf(userId: number): string
	return `User_{userId}`
end

local due: { [Player]: boolean } = {}
-- Several changes in one moment are sent as one copy.
local function publish(player: Player)
	if due[player] then
		return
	end
	due[player] = true
	task.defer(function()
		due[player] = nil
		local data = PlayerData.get(player)
		if not data then
			return
		end
		local view: { [string]: any } = {}
		for key, value in data do
			if not HIDDEN[key] then
				view[key] = value
			end
		end
		if Session.hasEverything(player) then
			view.owned = {}
			for item in Config.items do
				view.owned[item] = true
			end
		end
		remote:FireClient(player, view)
	end)
end

-- Loads a player's save. They can already walk around meanwhile, and what they earn waits in line.
local function open(player: Player)
	waiting[player] = {}
	local started = os.clock()
	local profile = store:StartSessionAsync(keyOf(player.UserId), {
		Cancel = function()
			-- Giving up removes the player, which beats playing on without a save.
			return player.Parent ~= Players or os.clock() - started > OPEN_TIMEOUT
		end,
	})
	local changes = waiting[player] or {}
	waiting[player] = nil
	if not profile then
		if player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("We could not open your save. Please join again!")
		end
		return
	end
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profile:AddUserId(player.UserId) -- so Roblox can erase the save when a player asks for it
	local data = profile.Data
	local newest = #Config.migrations + 1
	for version = data.version or newest, newest - 1 do
		Config.migrations[version](data)
	end
	data.version = newest
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		-- Another server took over. Playing on here would lose everything from now on.
		if profiles[player] == profile then
			profiles[player] = nil
			if not ProfileStore.IsClosing then
				player:Kick("You are playing somewhere else. Please join again!")
			end
		end
	end)
	profile:MessageHandler(function(message: any, done: () -> ())
		if message.kind == "Erase" then
			done()
			player:Kick("Your saved data is being deleted, as you asked.")
		elseif handlers[message.kind] then
			handlers[message.kind](player, profile.Data, message)
			done()
			publish(player)
		end
	end)
	profiles[player] = profile
	joined[player] = os.clock()
	data.visits += 1
	for _, change in changes do
		change(data)
	end
	publish(player)
	PlayerData.opened:Fire(player, data)
end

local function countTime(player: Player)
	local profile, since = profiles[player], joined[player]
	if profile and since then
		joined[player] = os.clock()
		profile.Data.playSeconds += math.round(os.clock() - since)
	end
end

local function close(player: Player)
	countTime(player)
	local profile = profiles[player]
	profiles[player], joined[player], trials[player] = nil, nil, nil
	waiting[player] = nil
	if profile then
		profile:EndSession()
	end
end

-- A look at the save, or nil while it is loading. Change it only with the functions below.
function PlayerData.get(player: Player): any
	local profile = profiles[player]
	return trials[player] or (profile and profile.Data)
end

-- Changes a save now, or as soon as it has loaded. The change must not wait for anything.
function PlayerData.change(player: Player, change: (any) -> ())
	local data = PlayerData.get(player)
	if data then
		change(data)
		publish(player)
	elseif waiting[player] then
		table.insert(waiting[player], change)
	end
end

function PlayerData.save(player: Player)
	local profile = profiles[player]
	if profile then
		profile:Save()
	end
end

-- Gives what a purchase holds, once, and answers true only when that is stored for good.
function PlayerData.receiveAsync(player: Player, purchaseId: string, grant: (any) -> ()): boolean
	while not profiles[player] and player.Parent == Players do
		task.wait(0.2)
	end
	local profile = profiles[player]
	if not profile then
		return false
	end
	local given, problem = Receipts.apply(profile.Data, purchaseId, grant)
	if not given then
		warn(`Purchase {purchaseId} was not given: {problem}`)
		return false
	end
	publish(player)
	while not Receipts.has(profile.LastSavedData, purchaseId) do
		if not profile:IsActive() then
			return false -- Roblox asks again on the next visit, and the save knows whether it was given
		end
		local saved = false
		local connection = profile.OnAfterSave:Connect(function()
			saved = true
		end)
		profile:Save()
		local since = os.clock()
		while not saved and profile:IsActive() and os.clock() - since < 10 do
			task.wait(0.1)
		end
		connection:Disconnect()
	end
	return true
end

-- Plays with an empty save that is thrown away, and back. The real one stays open, and what is bought for Robux goes there.
function PlayerData.setTrial(player: Player, on: boolean)
	if not profiles[player] or on == (trials[player] ~= nil) then
		return
	end
	Session.spoil(player)
	trials[player] = if on then Receipts.copy(TEMPLATE) else nil
	publish(player)
	PlayerData.opened:Fire(player, PlayerData.get(player))
end

function PlayerData.isTrial(player: Player): boolean
	return trials[player] ~= nil
end

-- Sends this device its copy again.
PlayerData.publish = publish

---------------------------------------------------------------- players who may be somewhere else

-- What to do with a message for a save. It runs once, wherever that player is, or when they come back.
function PlayerData.onMessage(kind: string, handler: (player: Player, data: any, message: any) -> ())
	handlers[kind] = handler
end

function PlayerData.messageAsync(userId: number, message: { [string]: any }): boolean
	return store:MessageAsync(keyOf(userId), message)
end

-- A look at any save. server is the JobId of the server where they play now, or nil.
function PlayerData.lookAsync(userId: number): { data: any, server: string?, at: number }?
	local view = store:GetAsync(keyOf(userId))
	if not view then
		return nil
	end
	return { data = view.Data, server = view.Session and view.Session.JobId, at = if view.KeyInfo then view.KeyInfo.UpdatedTime // 1000 else 0 }
end

-- Older versions of a save, the newest first. Roblox keeps them for 30 days, and one for each hour with a change.
function PlayerData.versionsAsync(userId: number, most: number): { { version: string, at: number, data: any } }
	local list = {}
	local query = store:VersionQuery(keyOf(userId), Enum.SortDirection.Descending)
	while #list < most do
		local old = query:NextAsync()
		if not old then
			break
		end
		table.insert(list, { version = old.KeyInfo.Version, at = old.KeyInfo.UpdatedTime // 1000, data = old.Data })
	end
	return list
end

-- Writes a save for a player who is not playing. make gets the save of now and answers the new one.
function PlayerData.replaceAsync(userId: number, make: (now: any) -> any): (boolean, string?)
	local view = store:GetAsync(keyOf(userId))
	if not view then
		return false, "There is no save"
	elseif view.Session then
		return false, "This player is in the game. Try again when they have left"
	end
	local new = make(view.Data)
	table.clear(view.Data)
	for key, value in new do
		view.Data[key] = value
	end
	view:SetAsync()
	return true, nil
end

-- Other places that keep something about a player say here how to delete it.
function PlayerData.alsoErase(name: string, erase: (userId: number) -> boolean)
	erasers[name] = erase
end

-- Deletes everything the game keeps about one player, for a request that Roblox passes on. It cannot be undone.
-- Returns whether all of it is gone, and the result for each place.
function PlayerData.eraseAsync(userId: number): (boolean, { [string]: boolean })
	local key = keyOf(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:Kick("Your saved data is being deleted, as you asked.")
	end
	-- The last save has to be over first, or it would bring the data back.
	local since = os.clock()
	local told = false
	while os.clock() - since < 90 do
		local view = store:GetAsync(key)
		if not view or not view.Session then
			break
		end
		if not told and not player then
			told = true
			store:MessageAsync(key, { kind = "Erase" })
		end
		task.wait(3)
	end
	local results = { PlayerData = store:RemoveAsync(key) and store:GetAsync(key) == nil }
	for name, erase in erasers do
		local worked, gone = pcall(erase, userId)
		results[name] = worked and gone == true
	end
	local all = true
	for _, gone in results do
		all = all and gone
	end
	return all, results
end

function PlayerData.start()
	remote = Instance.new("RemoteEvent")
	remote.Name = "KitData"
	remote.Parent = ReplicatedStorage
	-- A device asks once, when it is ready to listen.
	local asked: { [Player]: number } = perPlayer()
	remote.OnServerEvent:Connect(function(player)
		if os.clock() - (asked[player] or -10) > 1 then
			asked[player] = os.clock()
			publish(player)
		end
	end)
	PlayerData.alsoErase("Suspicion", Suspicion.eraseAsync)
	task.spawn(function()
		while true do
			task.wait(60)
			for player in profiles do
				countTime(player)
			end
		end
	end)

	Players.PlayerRemoving:Connect(close)
	Players.PlayerAdded:Connect(open)
	for _, player in Players:GetPlayers() do
		task.spawn(open, player)
	end
end

return PlayerData
