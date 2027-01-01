--!strict
-- The lobby and the way to the story, tried without real servers: moving to another place is played here, and so are friends.
-- Set the attribute KitPlace on Workspace to "Lobby" or "Story" before the test starts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kit = script.Parent.Kit
local Arrival = require(kit.Story.Arrival)
local Between = require(kit.Story.Between)
local Chapters = require(kit.Story.Chapters)
local Friends = require(kit.Friends)
local GroupRules = require(ReplicatedStorage.Shared.Kit.GroupRules)
local GroupStore = require(kit.GroupStore)
local Lobby = require(kit.Lobby)
local Mover = require(kit.Mover)
local Place = require(ReplicatedStorage.Shared.Kit.Place)
local PlayerData = require(kit.PlayerData)
local Scenarios = require(script.Parent.Scenarios)
local Suspicion = require(kit.Suspicion)

local check, bot, waitFor = Scenarios.check, Scenarios.bot, Scenarios.waitFor

local Groups = {}
Groups.move = "Works" -- "Works", "Fails", "Breaks", or the name of the one player it does not work for
Groups.friends = false
Groups.moves = {} :: { { target: Mover.Target, who: { string } } }

function Groups.prepare(args: any)
	if Place.role == "Single" then
		return
	end
	local bots = args ~= nil and args.scenario ~= nil
	if args then
		Groups.move, Groups.friends = args.move or "Works", args.friends == true
	end
	Friends.ask = function()
		return Groups.friends
	end
	Mover.go = function(target: Mover.Target, players: { Player })
		local names: { string } = {}
		for i, player in players do
			names[i] = player.Name
		end
		table.insert(Groups.moves, { target = target, who = names })
		assert(Groups.move ~= "Breaks", "the test wants it")
		for _, player in players do
			if Groups.move == "Fails" or Groups.move == player.Name then
				task.delay(0.5, Mover.failed, player, Enum.TeleportResult.Failure, "the test wants it")
			elseif bots then
				task.spawn(bot, player, "leave")
			else
				task.delay(1.5, player.Kick, player, "Here the move to the other place would be")
			end
		end
	end
	if Place.role == "Lobby" then
		Scenarios.isHere = function(player)
			return player:GetAttribute("Ready") == true and Lobby.groupOf(player) ~= nil
		end
	elseif args and args.record then
		Arrival.server = "test"
		GroupStore.setGroupAsync("test", args.record)
	end
end

function Groups.offer(player: Player, options: any)
	GroupStore.setGroupAsync("there", { people = { 1 }, kind = "Friends", gentle = false, here = options.here or 1 })
	GroupStore.setWhereAsync(77, { kind = options.kind or "Story", server = "there", name = "Ayu" })
	Groups.friends = true
	Lobby.followAsync(player, 77)
end

local function ask(player: Player, wish: string, value: number?)
	bot(player, "send", { "Lobby", wish, value })
	task.wait(0.5)
end

local function groupsNow(): number
	local count = 0
	for _ in Lobby.groups do
		count += 1
	end
	return count
end

local function peopleWith(player: Player): number
	local group = Lobby.groupOf(player)
	return if group then #group.people else 0
end

local function heard(player: Player): string
	local view = bot(player, "lobby")
	return if view and view.notice then view.notice.kind else ""
end

local list = Scenarios.list

-- Coming in, and everything a device can ask for that is not allowed.
function list.refuse(people)
	local a, b = people[1], people[2]
	check("everybody has a group of their own", groupsNow() == #people, groupsNow())
	local view = bot(a, "lobby")
	check("the screen knows the chapter and the seats", view and view.chapter == 1 and #view.people == 1 and view.leads and not view.begun)
	ask(a, "Chapter", 2)
	check("a chapter nobody has open cannot be picked", (bot(a, "lobby") :: any).chapter == 1)
	local group = Lobby.groupOf(a) :: any
	ask(b, "Join", group.id)
	check("a group of friends stays closed for a stranger", peopleWith(a) == 1 and heard(b) == "Gone", heard(b))
	ask(a, "Open", 1)
	ask(b, "Join", group.id)
	check("an open group takes them in", peopleWith(a) == 2 and groupsNow() == #people - 1, peopleWith(a))
	ask(b, "Open", 0)
	ask(b, "Gentle", 1)
	check("only the leader decides", group.kind == "Open" and group.gentle == false)
	PlayerData.change(b, function(data)
		data.story.open["2"] = true
	end)
	ask(a, "Chapter", 2)
	check("a chapter that one of the group has open can be picked", (bot(b, "lobby") :: any).chapter == 2)
	ask(a, "Gentle", 1)
	check("everybody sees Story Mode before the start", (bot(b, "lobby") :: any).gentle == true)
	ask(b, "Leave")
	check("without that friend the leader has chapter 1 again", (bot(a, "lobby") :: any).chapter == 1 and peopleWith(a) == 1)
	ask(a, "Gentle", 0)
	ask(a, "Open", 0)
	local before = table.concat(bot(b, "read", "KitLobby"), " | ")
	PlayerData.change(b, function(data)
		data.story.at = { chapter = 2, point = "End" }
	end)
	ask(b, "Gentle", 1)
	local words = table.concat(bot(b, "read", "KitLobby"), " | ")
	check("with a saved point the big button says Continue, in the furthest chapter", string.find(before, "Start Story") ~= nil and string.find(words, "Continue") ~= nil and string.find(words, "Chapter 2: The second part") ~= nil, words)
	bot(a, "send", { "Lobby", "Delete", 1 })
	bot(a, "send", { "Lobby", "Join", -5 })
	bot(a, "send", { "Lobby", "Join", "1" })
	task.wait(0.5)
	check("made-up messages are refused and noticed", #Suspicion.signs(a) > 0 and peopleWith(a) == 1, #Suspicion.signs(a))
	for _ = 1, 500 do
		task.spawn(bot, b, "send", { "Lobby", "Find" })
	end
	task.wait(3)
	check("500 messages at once do no harm", groupsNow() == #people, groupsNow())
end

-- Finding a group, and two people who want the last seat. Three people.
function list.seats(people)
	local a, b, c = people[1], people[2], people[3]
	ask(b, "Open", 0)
	ask(a, "Find")
	check("without an open group this one opens", (Lobby.groupOf(a) :: any).kind == "Open" and heard(a) == "NoOpen", heard(a))
	GroupRules.MOST = 2
	local id = (Lobby.groupOf(a) :: any).id
	task.spawn(bot, b, "send", { "Lobby", "Join", id })
	task.spawn(bot, c, "send", { "Lobby", "Join", id })
	waitFor(8, function() -- both have an answer
		return peopleWith(b) + peopleWith(c) > 2 and (heard(b) == "Full" or heard(c) == "Full")
	end)
	check("one of two gets the last seat", peopleWith(a) == 2 and peopleWith(b) + peopleWith(c) == 3, `{peopleWith(b)} {peopleWith(c)}`)
	local late = if peopleWith(b) == 1 then b else c
	check("the other one hears why, and keeps a group", heard(late) == "Full", `{heard(late)} {table.concat(Lobby.log, " | ")}`)
	GroupRules.MOST = 4
	ask(late, "Find")
	check("Find Group brings them to the fullest open group", peopleWith(a) == 3 and heard(late) == "Found", `{peopleWith(a)} {heard(late)}`)
	ask(a, "Leave")
	local group = Lobby.groupOf(b) :: any
	check("the next one leads, and the group stays", group and #group.people == 2 and group == Lobby.groupOf(c) and groupsNow() == 2)
	ask(b, "Leave")
	ask(c, "Leave")
	check("nothing is left of it", groupsNow() == 3, groupsNow())
end

local function together(people: { Player })
	ask(people[1], "Open", 1)
	for i = 2, #people do
		ask(people[i], "Join", (Lobby.groupOf(people[1]) :: any).id)
	end
end

-- One person is ready and the others say nothing. Then the move does not work for anybody, and then it does for all but one.
function list.move(people)
	local a, b = people[1], people[2]
	together(people)
	local group = Lobby.groupOf(a) :: any
	task.wait(3)
	check("nobody is ready, nothing starts", not group.moving and group.ends == nil)
	Groups.move = "Fails"
	ask(b, "Ready", 1)
	local since = os.clock()
	local read = bot(a, "read", "KitLobby")
	check("everybody sees who is ready and when it starts", string.find(table.concat(read, "|"), `1 of {#people} ready`) ~= nil, table.concat(read, " | "))
	ask(a, "Leave")
	local other = Lobby.groupOf(b) :: any
	check("the leader leaves: the ready sign and the clock stay", other.ready[b.UserId] and other.ends ~= nil)
	other.kind = "Open"
	ask(a, "Join", other.id)
	check("it starts by itself 30 seconds after the first one", waitFor(35, function()
		return other.moving
	end) and math.abs(os.clock() - since - 30) < 3, `{math.round(os.clock() - since)} s`)
	task.wait(1)
	check("the screen says where it goes", table.find(bot(a, "read", "KitLobby"), "Stay Here") ~= nil, table.concat(bot(a, "read", "KitLobby"), " | "))
	local begun = os.clock()
	check("a move that fails is over in 30 seconds", waitFor(34, function()
		return not other.moving
	end), `{math.round(os.clock() - begun)} s, {#Groups.moves} tries`)
	task.wait(0.5)
	check("the group and its ready signs are still there", #other.people == #people and other.ready[b.UserId] and other.failed and heard(a) == "Failed", heard(a))
	check("it does not start again by itself", not waitFor(3, function()
		return other.moving
	end))
	Groups.move = a.Name
	for _, player in people do
		ask(player, "Ready", 1)
	end
	check("Try Again takes everybody but one", waitFor(36, function()
		return #Players:GetPlayers() == 1 and not other.moving
	end), #Players:GetPlayers())
	task.wait(1)
	local record = GroupStore.groupAsync(Groups.moves[#Groups.moves].target.group :: string)
	check("the story server knows who comes, and which chapter", record and #record.people == #people and record.kind == "Open" and record.chapter ~= nil, record and record.chapter)
	local view = bot(a, "lobby")
	check("whoever is left gets Rejoin", view and view.offer and view.offer.kind == "Rejoin" and heard(a) == "Left" and #view.people == 1, heard(a))
	check("their group is still one", groupsNow() == 1, groupsNow())
	Groups.move = "Works"
	local moves = #Groups.moves
	ask(a, "Offer")
	check("and it leads to the same server", #Groups.moves == moves + 1 and Groups.moves[#Groups.moves].target.group == Groups.moves[moves].target.group)
	waitFor(8, function()
		return #Players:GetPlayers() == 0
	end)
	task.wait(1)
	check("when everybody is gone, no group is left", groupsNow() == 0 and #Players:GetPlayers() == 0, groupsNow())
end

-- After a friend who plays somewhere else, and somebody who stays while the others go.
function list.offers(people)
	local a, b = people[1], people[2]
	Groups.friends = true
	Groups.offer(a, { here = 4 })
	task.wait(0.5)
	check("a full story server is said, not offered", heard(a) == "Full" and (bot(a, "lobby") :: any).offer == nil, heard(a))
	GroupStore.setGroupAsync("there", nil :: any)
	Lobby.followAsync(a, 77)
	task.wait(0.5)
	check("a group that is over is not offered", (bot(a, "lobby") :: any).offer == nil)
	Groups.offer(a, { here = 2 })
	task.wait(0.5)
	local read = bot(a, "read", "KitLobby")
	check("a friend in the story can be joined", table.find(read, "Join Ayu") ~= nil, table.concat(read, " | "))
	GroupStore.setGroupAsync("there", { people = { 1 }, kind = "Friends", gentle = false, here = 4 })
	ask(a, "Offer")
	check("full by now: asked again before the move", heard(a) == "Full" and not Mover.isMoving(a) and #Groups.moves == 0, heard(a))
	Lobby.followAsync(a, b.UserId)
	task.wait(0.5)
	check("a friend in the same lobby: straight into their group", peopleWith(a) == 2 and Lobby.groupOf(a) == Lobby.groupOf(b))
	Groups.move = "Fails"
	ask(b, "Ready", 1)
	ask(a, "Ready", 1)
	local group = Lobby.groupOf(a) :: any
	check("everybody ready: it starts at once", group.moving)
	ask(a, "Stay")
	Groups.move = "Works"
	check("one stays, the other one goes", waitFor(12, function()
		return b.Parent ~= Players and not group.moving
	end) and a.Parent == Players)
	task.wait(0.5)
	check("whoever stayed has a group, and may still follow", peopleWith(a) == 1 and (bot(a, "lobby") :: any).offer ~= nil)
end

-- The story server: it knows who comes, where to begin, and that Story Mode is on.
function list.arrive(people, args)
	check("it plays the chapter of the group", Chapters.place.chapter == (args.chapter or 1), Chapters.place.chapter)
	check("Story Mode came along", workspace:GetAttribute("KitStoryMode") == args.record.gentle)
	local where = GroupStore.whereAsync(people[1].UserId)
	check("a friend could find them now", where ~= nil and where.kind == "Story" and where.server == "test")
end

-- After the chapter: one goes on, one goes back, one says nothing. Three people.
function list.between(people)
	local a, b, c = people[1], people[2], people[3]
	Chapters.finish()
	local on: { Player }? = nil
	local since = os.clock()
	task.spawn(function()
		on = Between.askAsync({ answer = "One answer.", next = "The second part" })
	end)
	task.wait(1)
	local read = bot(c, "read", "KitBetween")
	check("the screen has an answer, the next chapter and two buttons", table.find(read, "One answer.") and table.find(read, "Next: The second part") and table.find(read, "Continue") and table.find(read, "Back to Lobby") ~= nil, table.concat(read, " | "))
	bot(a, "send", { "Between", true })
	bot(b, "send", { "Between", false })
	check("whoever goes back does not wait for the others", waitFor(8, function()
		return b.Parent ~= Players
	end), `{math.round(os.clock() - since)} s`)
	check("it waits 30 seconds for an answer, and no longer", waitFor(34, function()
		return on ~= nil
	end) and math.abs(os.clock() - since - 30) < 3, `{math.round(os.clock() - since)} s`)
	check("one goes on", on and #on == 1 and on[1] == a)
	waitFor(8, function()
		return c.Parent ~= Players
	end)
	check("whoever said nothing is on the way to the lobby", c.Parent ~= Players and GroupStore.whereAsync(c.UserId) == nil)
	Chapters.begin(2)
	local data = PlayerData.get(a)
	check("the next chapter begins without another server", Chapters.place.chapter == 2 and data ~= nil and data.story.open["2"] == true)
	task.wait(1)
	check("the screen is gone", table.find(bot(a, "read", "KitBetween"), "Continue") == nil)
end

-- Somebody loses the connection: the seat is kept.
function list.lost(people)
	local b = people[2]
	local id = b.UserId
	bot(b, "leave")
	waitFor(8, function()
		return b.Parent ~= Players
	end)
	task.wait(0.5)
	local where = GroupStore.whereAsync(id)
	local left = if where and where.ends then where.ends - os.time() else 0
	check("the seat of somebody who lost the connection is kept for 180 seconds", left > 170 and left <= 180, left)
	local record = GroupStore.groupAsync("test")
	check("the lobby knows how many play here", record and record.here == #people - 1, record and record.here)
end

-- Somebody who was not sent here. args.record.people has only the first one, args.friends says whether the others know them.
-- A stranger may be gone before they see anything, so start this one with people = 1, for two windows.
function list.guest(people, args)
	local a = Players:GetPlayerByUserId(args.record.people[1]) :: Player
	if args.friends then
		local b = people[2]
		check("a friend may come later", b.Parent == Players and table.find((Arrival.record :: any).people, b.UserId) ~= nil)
		return
	end
	check("a stranger came and is gone again", waitFor(60, function()
		return #Groups.moves > 0 and #Players:GetPlayers() == 1
	end), `{#Groups.moves} tries to the lobby, {#Players:GetPlayers()} here`)
	check("the group goes on", a.Parent == Players and #(Arrival.record :: any).people == 1)
end

return Groups
