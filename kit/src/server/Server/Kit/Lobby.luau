--!strict
-- The lobby. Everybody has a group, alone at first. Alone, one press starts the story. Together they get ready for each other,
-- but never longer than GroupRules.READY, and then the whole group moves to a story server of its own. The server decides who
-- has a seat, who leads, and which chapter may be played. A device only sends wishes.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Analytics = require(script.Parent.Analytics)
local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Friends = require(script.Parent.Friends)
local GroupRules = require(ReplicatedStorage.Shared.Kit.GroupRules)
local GroupStore = require(script.Parent.GroupStore)
local Mover = require(script.Parent.Mover)
local Place = require(ReplicatedStorage.Shared.Kit.Place)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local StoryMode = require(script.Parent.Story.StoryMode)
local StoryRules = require(ReplicatedStorage.Shared.Kit.StoryRules)
local perPlayer = require(script.Parent.PerPlayer)

local LISTED = 4 -- groups a player can choose from at once
local LAUNCH = 10 -- seconds the data of an invitation may take
local HERE = 100 -- seconds between two notes of who is in this lobby

type Group = GroupRules.Group
type Listed = { id: number, name: string, people: number, chapter: number, friend: boolean }
type Offer = { kind: "Rejoin" | "Follow", place: "Lobby" | "Story", server: string, name: string, ends: number? }

local Lobby = {}
Lobby.groups = {} :: { [number]: Group }
Lobby.log = {} :: { string } -- for tests

local groups = Lobby.groups
local list = Config.story.chapters
local groupOf: { [Player]: number } = perPlayer()
local offers: { [Player]: Offer } = perPlayer()
local notices: { [Player]: { kind: string, count: number } } = perPlayer()
local staying: { [Player]: boolean } = perPlayer()
local shown: { [Player]: string } = perPlayer() -- the last view of each player, so that nothing is sent twice
local remote = Instance.new("RemoteEvent")
remote.Name = "KitLobby"
local lastId, dirty = 0, true

local function note(text: string)
	table.insert(Lobby.log, `{math.round(os.clock())} {text}`)
	if #Lobby.log > 100 then
		table.remove(Lobby.log, 1)
	end
end

-- One short line for one player: the device knows the words.
local function tell(player: Player, kind: string)
	local before = notices[player]
	notices[player] = { kind = kind, count = (if before then before.count else 0) + 1 }
	dirty = true
	note(`{player.Name}: {kind}`)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

function Lobby.groupOf(player: Player): Group?
	local id = groupOf[player]
	return if id then groups[id] else nil
end

local function playersOf(group: Group): { Player }
	local all = {}
	for _, userId in group.people do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(all, player)
		end
	end
	return all
end

local function storiesOf(group: Group): { StoryRules.Story }
	local all = {}
	for _, player in playersOf(group) do
		local data = PlayerData.get(player)
		if data then
			table.insert(all, data.story)
		end
	end
	return all
end

local function chapterOf(group: Group): number
	return GroupRules.chapter(group, storiesOf(group), list)
end

---------------------------------------------------------------- seats

local function drop(player: Player)
	local group = Lobby.groupOf(player)
	groupOf[player] = nil
	if group and GroupRules.leave(group, player.UserId) then
		groups[group.id] = nil
	end
	dirty = true
end

local function alone(player: Player): Group
	drop(player)
	lastId += 1
	local group = GroupRules.new(lastId, player.UserId)
	groups[group.id] = group
	groupOf[player] = group.id
	return group
end

-- Takes a seat in a group, and gives up the one before only when that worked.
local function sit(player: Player, group: Group?): boolean
	local mine = Lobby.groupOf(player)
	if group and mine == group then
		return true
	elseif mine and mine.moving then
		return false
	end
	local problem = GroupRules.join(group, player.UserId)
	if problem or not group then
		tell(player, if problem == "Full" then "Full" else "Gone")
		return false
	end
	if mine and GroupRules.leave(mine, player.UserId) then
		groups[mine.id] = nil
	end
	groupOf[player] = group.id
	dirty = true
	note(`{player.Name} joins {group.id}, {#group.people} people`)
	return true
end

-- A group of friends is only open to somebody who knows one of them. Asked on the server, whatever the list on a device showed.
local function mayJoinAsync(player: Player, group: Group): boolean
	return group.kind == "Open" or Friends.withAnyAsync(player, group.people)
end

---------------------------------------------------------------- to the story

local function goAsync(group: Group)
	group.moving, group.failed = true, false
	group.ends = now() + GroupRules.MOVE
	dirty = true
	local people = playersOf(group)
	for _, player in people do
		staying[player] = nil
		Analytics.event(player, "StoryStart", #people)
	end
	local chapter, server = chapterOf(group), HttpService:GenerateGUID(false)
	local gentle = group.gentle
	for _, player in people do
		gentle = gentle or StoryMode.isWanted(player)
	end
	note(`{group.id} goes, {#people} people, chapter {chapter}, gentle {gentle}`)
	local left = people
	if GroupStore.setGroupAsync(server, { people = table.clone(group.people), kind = group.kind, chapter = chapter, gentle = gentle, here = 0 }) then
		left = Mover.sendAsync(people, { place = Place.story, group = server }, GroupRules.MOVE, function(player)
			return staying[player] == true
		end)
	end
	local gone = #left < #people
	if gone then
		-- The others are on their way or there already. Whoever is still here keeps a seat with them.
		for _, player in left do
			local stays = staying[player]
			alone(player)
			offers[player] = { kind = "Rejoin", place = "Story", server = server, name = people[1].DisplayName, ends = os.time() + 180 }
			if not stays then
				tell(player, "Left")
			end
		end
		group.moving = false
	else
		local failed = false
		GroupRules.fail(group)
		for _, player in left do
			if not staying[player] then
				failed = true
				tell(player, "Failed")
			end
		end
		if not failed then -- everybody changed their mind: a start like any other next time
			GroupRules.change(group)
		end
	end
	for _, player in people do
		staying[player] = nil
	end
	dirty = true
	note(`{group.id}: {#people - #left} went, {#left} are still here`)
end

---------------------------------------------------------------- offers: back to a group, or after a friend

local function offer(player: Player, new: Offer)
	offers[player] = new
	dirty = true
	note(`{player.Name}: {new.kind} {new.place}`)
end

-- After a friend: into their group when it is here, or a button that leads to where they are.
function Lobby.followAsync(player: Player, userId: number)
	if userId == player.UserId or userId == 0 then
		return
	end
	local other = Players:GetPlayerByUserId(userId)
	local group = if other then Lobby.groupOf(other) else nil
	if group then
		if mayJoinAsync(player, group) then
			sit(player, group)
		end
		return
	end
	local where = GroupStore.whereAsync(userId)
	if not where or not Friends.areAsync(player, userId) or offers[player] then
		return
	end
	if where.kind == "Lobby" then
		if where.server ~= game.JobId then
			offer(player, { kind = "Follow", place = "Lobby", server = where.server, name = where.name })
		end
		return
	end
	local record = GroupStore.groupAsync(where.server)
	if record and record.here < GroupRules.MOST then
		offer(player, { kind = "Follow", place = "Story", server = where.server, name = where.name })
	elseif record then
		tell(player, "Full")
	end
end

-- One player alone, to a server that is there already.
local function takeOfferAsync(player: Player)
	local mine = offers[player]
	if not mine or Mover.isMoving(player) then
		return
	end
	if mine.ends and os.time() > mine.ends then
		offers[player] = nil
		tell(player, "Gone")
		return
	end
	if mine.place == "Story" and mine.kind == "Follow" then
		local record = GroupStore.groupAsync(mine.server)
		if not record or record.here >= GroupRules.MOST then
			offers[player] = nil
			tell(player, if record then "Full" else "Gone")
			return
		end
	end
	local group = alone(player)
	group.moving, group.ends = true, now() + GroupRules.MOVE
	staying[player] = nil
	dirty = true
	local target: Mover.Target = if mine.place == "Story" then { place = Place.story, group = mine.server } else { place = Place.lobby, server = mine.server }
	local left = Mover.sendAsync({ player }, target, GroupRules.MOVE, function()
		return staying[player] == true
	end)
	if #left > 0 then
		group.moving, group.ends = false, nil
		if not staying[player] then
			tell(player, "Failed")
		end
		staying[player] = nil
		dirty = true
	end
end

---------------------------------------------------------------- what a device can ask for

local wishes: { [string]: (Player, Group, number) -> () } = {}

-- The big button: start, get ready, or try again. 0 takes it back.
function wishes.Ready(player, group, value)
	GroupRules.setReady(group, player.UserId, value ~= 0, now())
end

function wishes.Join(player, _, value)
	local group = groups[value]
	if group and not mayJoinAsync(player, group) then
		tell(player, "Gone")
	else
		sit(player, groups[value]) -- asked again: it may be gone by now
	end
end

-- Without an open group this one opens, so that the next who looks finds somebody.
function wishes.Find(player, group)
	if #group.people > 1 or group.moving then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local all = {}
	for _, other in groups do
		table.insert(all, other)
	end
	local found = GroupRules.find(all, player.UserId, chapterOf, function(chapter)
		return StoryRules.isOpen({ data.story }, chapter)
	end)
	if not found then
		group.kind = "Open"
		tell(player, "NoOpen")
	elseif sit(player, found) then
		tell(player, "Found")
	end
end

function wishes.Leave(player, group)
	if not group.moving and #group.people > 1 then
		alone(player)
	end
end

-- Stays in the lobby while the others go, or puts an offer away.
function wishes.Stay(player, group)
	if group.moving then
		staying[player] = true
	elseif offers[player] then
		offers[player] = nil
	end
end

function wishes.Offer(player)
	takeOfferAsync(player)
end

local leading: { [string]: (Group, number) -> () } = {}
function leading.Open(group, value)
	group.kind = if value ~= 0 then "Open" else "Friends"
end
function leading.Chapter(group, value)
	if list[value] and StoryRules.isOpen(storiesOf(group), value) and value ~= chapterOf(group) then
		group.picked = value
		GroupRules.change(group)
	end
end
function leading.Gentle(group, value)
	if group.gentle ~= (value ~= 0) then
		group.gentle = value ~= 0
		GroupRules.change(group)
	end
end

---------------------------------------------------------------- what a device sees

local function viewOf(player: Player): any
	local group = Lobby.groupOf(player)
	local data = PlayerData.get(player)
	if not group or not data then
		return nil
	end
	local stories, people, asked = storiesOf(group), {}, false
	for i, other in playersOf(group) do
		asked = asked or StoryMode.isWanted(other)
		people[i] = { name = other.DisplayName, id = other.UserId, ready = group.ready[other.UserId] == true, leads = i == 1, you = other == player }
	end
	local chapters = {} -- only names of chapters that are open: the others would tell too much
	for i, chapter in list do
		if StoryRules.isOpen(stories, i) then
			table.insert(chapters, { number = i, name = chapter.name })
		end
	end
	local others: { Listed } = {}
	if #group.people == 1 then
		for _, other in groups do
			local leader = Players:GetPlayerByUserId(other.people[1] or 0)
			if other ~= group and leader and not other.moving and #other.people < GroupRules.MOST then
				local knows = Friends.withAnyAsync(player, other.people)
				local chapter = chapterOf(other)
				if knows or (other.kind == "Open" and StoryRules.isOpen({ data.story }, chapter)) then
					table.insert(others, { id = other.id, name = leader.DisplayName, people = #other.people, chapter = chapter, friend = knows })
				end
			end
		end
		table.sort(others, function(a: Listed, b: Listed)
			if a.friend ~= b.friend then
				return a.friend
			end
			return if a.people ~= b.people then a.people > b.people else a.id < b.id
		end)
		while #others > LISTED do
			table.remove(others)
		end
	end
	local mine, told = offers[player], notices[player]
	return {
		begun = data.story.at ~= nil, people = people, most = GroupRules.MOST, leads = group.people[1] == player.UserId, open = group.kind == "Open", chapter = chapterOf(group), chapters = chapters,
		gentle = group.gentle or asked, asked = asked, ready = group.ready[player.UserId] == true, ends = group.ends, moving = group.moving, failed = group.failed, others = others,
		offer = if mine then { kind = mine.kind, place = mine.place, name = mine.name, ends = mine.ends } else nil, notice = told,
	}
end

local sending = false
local function publish()
	sending, dirty = true, false
	for _, player in Players:GetPlayers() do
		local view = viewOf(player) -- may ask Roblox who is a friend, once for each pair
		if view and player.Parent == Players then
			local words = HttpService:JSONEncode(view)
			if words ~= shown[player] then
				shown[player] = words
				remote:FireClient(player, view)
			end
		end
	end
	sending = false
end

---------------------------------------------------------------- coming and going

local function arriveAsync(player: Player)
	local since = os.clock()
	while not PlayerData.get(player) and os.clock() - since < 60 do
		task.wait(0.1)
	end
	if player.Parent ~= Players then
		return
	end
	alone(player)
	if player.PartyId ~= "" then -- people who came together play together
		for _, other in SocialService:GetPlayersByPartyId(player.PartyId) :: { any } do
			local group = if other ~= player then Lobby.groupOf(other) else nil
			if group and not group.moving and #group.people < GroupRules.MOST then
				sit(player, group)
				break
			end
		end
	end
	local where = GroupStore.whereAsync(player.UserId)
	if where and where.kind == "Story" and where.ends and where.ends > os.time() then
		offer(player, { kind = "Rejoin", place = "Story", server = where.server, name = where.name, ends = where.ends })
	end
	Lobby.followAsync(player, player.FollowUserId)
	-- An invitation says who sent it. It comes from a device, so it only points at somebody: everything else is asked here.
	while player.Parent == Players and os.clock() - since < LAUNCH do
		local data = player:GetJoinData().LaunchData
		local sender = if type(data) == "string" then tonumber(string.match(data, "^from=(%-?%d+)$")) else nil
		if sender then
			Lobby.followAsync(player, sender)
			break
		end
		task.wait(1)
	end
end

local function noteHere()
	for _, player in Players:GetPlayers() do
		local mine = offers[player]
		if not Mover.isMoving(player) and not (mine and mine.kind == "Rejoin") then
			GroupStore.setWhereAsync(player.UserId, { kind = "Lobby", server = game.JobId, name = player.DisplayName })
		end
	end
end

-- Another way into the same wishes, for a door or a board in the lobby: Lobby.ask(player, "Ready", 1)
function Lobby.ask(player: Player, wish: string, value: number?)
	local group = Lobby.groupOf(player)
	if not group then
		return
	end
	if leading[wish] then
		if group.people[1] == player.UserId and not group.moving then
			leading[wish](group, value or 0)
		end
	else
		wishes[wish](player, group, value or 0)
	end
	dirty = true
end

function Lobby.start()
	StoryMode.start(false)
	StoryMode.changed:Connect(function()
		dirty = true
	end)
	local names = {}
	for _, kinds in { wishes, leading } :: { { [string]: any } } do
		for name in kinds do
			table.insert(names, name)
		end
	end
	Remotes.on("Lobby", { rate = 4, burst = 12, args = { Check.oneOf(names), Check.optional(Check.integer(0, 1000000)) } }, Lobby.ask)
	remote.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(function(player)
		shown[player], dirty = nil, true -- a device that starts to listen; nothing it says is used
	end)
	PlayerData.opened:Connect(function()
		dirty = true
	end)
	Players.PlayerRemoving:Connect(drop)
	Players.PlayerAdded:Connect(arriveAsync)
	for _, player in Players:GetPlayers() do
		task.spawn(arriveAsync, player)
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, group in groups do
				if GroupRules.due(group, now()) then
					task.spawn(goAsync, group)
				end
			end
			if dirty and not sending then
				task.spawn(publish)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			noteHere()
			task.wait(HERE)
		end
	end)
end

return Lobby
