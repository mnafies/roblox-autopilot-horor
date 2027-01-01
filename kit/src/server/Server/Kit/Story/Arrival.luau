--!strict
-- The story server of one group: who was sent here, who may come later, and the way back to the lobby. In a place without a
-- lobby it just starts the story for whoever is there.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Friends = require(script.Parent.Parent.Friends)
local GroupRules = require(game:GetService("ReplicatedStorage").Shared.Kit.GroupRules)
local GroupStore = require(script.Parent.Parent.GroupStore)
local Mover = require(script.Parent.Parent.Mover)
local Place = require(game:GetService("ReplicatedStorage").Shared.Kit.Place)
local Show = require(script.Parent.Parent.Show)
local Story = require(script.Parent.Story)
local StoryMode = require(script.Parent.StoryMode)
local perPlayer = require(script.Parent.Parent.PerPlayer)

local SEAT = 180 -- seconds a seat is kept for somebody who lost the connection
local NOTE = 100 -- seconds between two notes of who plays here

local Arrival = {}
Arrival.server = game.PrivateServerId -- tests say which group this is
Arrival.record = nil :: GroupStore.Record?

local belongs: { [number]: boolean } = {}
local leaving: { [Player]: boolean } = perPlayer()

local function noteGroup()
	local record = Arrival.record
	if record then
		local here = 0
		for _, player in Players:GetPlayers() do
			here += if belongs[player.UserId] and not leaving[player] then 1 else 0
		end
		record.here = here
		GroupStore.setGroupAsync(Arrival.server, record)
	end
end

local function noteWhere(player: Player)
	GroupStore.setWhereAsync(player.UserId, { kind = "Story", server = Arrival.server, name = player.DisplayName })
end

-- Whether there is a lobby to go back to.
function Arrival.hasLobby(): boolean
	return Place.role == "Story"
end

-- Back to the lobby, with everything saved. Answers who could not go; they just play on.
function Arrival.toLobbyAsync(players: { Player }): { Player }
	for _, player in players do
		leaving[player] = true
		GroupStore.setWhereAsync(player.UserId, nil)
	end
	local left = Mover.sendAsync(players, { place = Place.lobby }, GroupRules.MOVE)
	for _, player in left do
		leaving[player] = nil
		Show.say(player, "Could not reach the lobby. You are still with your group", "bad")
		noteWhere(player)
	end
	return left
end

local function welcomeAsync(player: Player)
	local record = Arrival.record :: GroupStore.Record
	local people = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and belongs[other.UserId] then
			table.insert(people, other.UserId)
		end
	end
	local expected = belongs[player.UserId] == true
	if GroupRules.mayStay(record.kind, #people + 1, not expected and Friends.withAnyAsync(player, people), expected) then
		belongs[player.UserId] = true
		if not table.find(record.people, player.UserId) then
			table.insert(record.people, player.UserId)
		end
		noteWhere(player)
		noteGroup()
		return
	end
	leaving[player] = true
	Show.say(player, if #people >= GroupRules.MOST then "This group is full" else "This group plays with friends only", "bad")
	if #Mover.sendAsync({ player }, { place = Place.lobby }, GroupRules.MOVE) > 0 then
		player:Kick("This group plays without more people. Join again to come to the lobby.")
	end
end

-- Instead of Story.begin(). people: how many a test expects in a place without a lobby.
function Arrival.beginAsync(people: number?)
	local record = if Arrival.hasLobby() and Arrival.server ~= "" then GroupStore.groupAsync(Arrival.server) else nil
	if not record then
		Story.begin(nil, people)
		return
	end
	Arrival.record = record
	for _, userId in record.people do
		belongs[userId] = true
	end
	StoryMode.choose(record.gentle)
	Players.PlayerAdded:Connect(welcomeAsync)
	for _, player in Players:GetPlayers() do
		task.spawn(welcomeAsync, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if belongs[player.UserId] and not leaving[player] then
			GroupStore.setWhereAsync(player.UserId, { kind = "Story", server = Arrival.server, name = player.DisplayName, ends = os.time() + SEAT }, SEAT)
		end
		task.defer(noteGroup)
	end)
	task.spawn(function()
		while true do
			task.wait(NOTE)
			noteGroup()
			for _, player in Players:GetPlayers() do
				if belongs[player.UserId] and not leaving[player] then
					noteWhere(player)
				end
			end
		end
	end)
	if not RunService:IsStudio() then
		game:BindToClose(function() -- an update, or a server that has to stop: nobody is thrown out of the game
			if #Players:GetPlayers() > 0 then
				Arrival.toLobbyAsync(Players:GetPlayers())
			end
		end)
	end
	Story.begin(record.chapter, #record.people)
end

return Arrival
