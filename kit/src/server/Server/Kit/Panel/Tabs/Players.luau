--!strict
-- Finding a player, seeing what is known, and everything the team can do to somebody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local GiftBox = require(script.Parent.Parent.GiftBox)
local MoveCheck = require(script.Parent.Parent.Parent.MoveCheck)
local Panel = require(script.Parent.Parent.Panel)
local PanelRules = require(script.Parent.Parent.Parent.PanelRules)
local People = require(script.Parent.Parent.People)
local PlayerData = require(script.Parent.Parent.Parent.PlayerData)
local Show = require(script.Parent.Parent.Parent.Show)
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local MUTES = { { 10, "10 minutes" }, { 60, "1 hour" }, { 1440, "1 day" } }
local BANS = { { 1, "1 day" }, { 3, "3 days" }, { 7, "7 days" } }

local PlayersTab = {}

-- A line about somebody that can be undone from their page or from the page of a member.
local function record(actor: Panel.Actor, userId: number, action: string, reason: string?, detail: string?, change: ((any) -> ())?)
	local name = People.nameAsync(userId)
	return (People.changeAsync(userId, function(person: any)
		person.name = name
		People.noteAction(person, action, actor.name, actor.id, reason, detail)
		if change then
			change(person)
		end
	end))
end

function PlayersTab.unmuteAsync(actor: Panel.Actor, userId: number): boolean
	local worked = record(actor, userId, "Unmute", nil, nil, function(person)
		person.mutedUntil, person.mutedBy = nil, nil
	end)
	if worked then
		People.setMuteHere(userId, nil)
		Store.tell({ kind = "Mute", who = userId })
	end
	return worked
end

function PlayersTab.unbanAsync(actor: Panel.Actor, userId: number): boolean
	local worked = Store.try("ending a ban", function()
		Players:UnbanAsync({ UserIds = { userId }, ApplyToUniverse = true })
		return true
	end)
	return worked and record(actor, userId, "Unban", nil, nil, function(person)
		person.bannedUntil, person.bannedBy = nil, nil
	end)
end

local function banAsync(actor: Panel.Actor, userId: number, days: number, reason: string, id: string): (boolean, string)
	local forever = days < 0
	local long = if forever then "for good" else `for {days} {if days == 1 then "day" else "days"}`
	local message = `You cannot play this game {long}. Reason: {Panel.reasonWords(reason)}. {Panel.APPEAL}`
	local worked = Store.try("a ban", function()
		Players:BanAsync({
			UserIds = { userId }, Duration = if forever then -1 else days * 86400, DisplayReason = string.sub(message, 1, 400),
			PrivateReason = `{reason}, by {actor.role} {actor.id}, {id}`, ApplyToUniverse = true, ExcludeAltAccounts = false,
		})
		return true
	end)
	if not worked then
		return false, "Roblox did not accept the ban. Try again, or use Bans in the Creator Hub"
	end
	local noted = record(actor, userId, "Ban", reason, long, function(person)
		person.bannedUntil, person.bannedBy = if forever then -1 else os.time() + days * 86400, actor.id
	end)
	Panel.remember(actor, "Ban", { userId }, id)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:Kick(message) -- Roblox does this too, a moment later
	else
		Store.tell({ kind = "Kick", who = userId, text = message })
	end
	return true, `Banned {long}{if noted then "" else ". The note about it could not be saved"}`
end

---------------------------------------------------------------- pages

local function stat(label: string, value: any, tone: string?): any
	return { type = "stat", label = label, value = tostring(value), tone = tone }
end

local function level(data: any): any
	local name = Panel.config.level
	return if name and data then data[name] else nil
end

Panel.page("Players", { order = 2 }, function()
	local items: { any } = {
		{ type = "form", button = { text = "Find", act = "Find" }, fields = { { name = "name", label = "Find by username", kind = "text", max = 20, placeholder = "Exact username" } } },
		{ type = "head", text = "In this server" },
	}
	for _, player in Players:GetPlayers() do
		local data = PlayerData.get(player)
		local notes = {}
		if level(data) then
			table.insert(notes, `Level {level(data)}`)
		end
		table.insert(notes, if data then `{Words.span(data.playSeconds)} played` else "Still loading")
		if People.isMuted(player.UserId) then
			table.insert(notes, "muted")
		end
		local role = Panel.roleOf(player.UserId)
		table.insert(items, {
			type = "row", text = `{player.DisplayName} (@{player.Name})`, note = table.concat(notes, ", ") .. (if role then `, {role}` else ""),
			buttons = { { text = "Open", open = "Player", arg = player.UserId } },
		})
	end
	return { title = "Players", items = items }
end)

Panel.page("Player", { tab = false }, function(actor, userId)
	assert(type(userId) == "number", "a user id")
	local player = Players:GetPlayerByUserId(userId)
	local person = People.readAsync(userId)
	local data, where = nil :: any, "Not playing now"
	if player then
		data, where = PlayerData.get(player), "In this server"
	else
		local look = PlayerData.lookAsync(userId)
		if look then
			data = look.data
			where = if look.server then "In another server" else `Last seen {Words.ago(look.at)}`
		end
	end
	local name = People.nameAsync(userId)
	local items: { any } = { stat("Where", where) }
	if level(data) then
		table.insert(items, stat("Level", level(data)))
	end
	if data then
		table.insert(items, stat("Played", Words.span(data.playSeconds or 0)))
		table.insert(items, stat("Coins", Words.number(data.coins)))
		table.insert(items, stat("Visits", data.visits))
	else
		table.insert(items, { type = "text", text = "There is no save of this player." })
	end
	if person.mutedUntil and person.mutedUntil > os.time() then
		table.insert(items, stat("Muted", Words.left(person.mutedUntil), "bad"))
	end
	local banned = person.bannedUntil
	if banned and (banned < 0 or banned > os.time()) then
		table.insert(items, stat("Banned", if banned < 0 then "For good" else Words.left(banned), "bad"))
	end
	local role = if Panel.isOwner(userId) then "Owner" else Store.knownRole(userId)
	if role then
		table.insert(items, stat("Role", role))
	end

	local buttons: { any } = {}
	local function button(action: string, item: any)
		if PanelRules.may(actor.role, action) then
			item.act, item.args = action, item.args or { target = userId }
			table.insert(buttons, item)
		end
	end
	local why = Panel.reasonField()
	if PanelRules.mayActOn(actor.id, actor.role, userId, role) then
		if player then
			button("Watch", { text = "Watch", kind = "quiet" })
		end
		if where ~= "Not playing now" and not string.find(where, "Last") then
			button("GoTo", { text = "Go to", kind = "quiet" })
			button("Kick", { text = "Kick", kind = "danger", fields = { why }, confirm = `Remove {name} from the server? They can join again.` })
		end
		if person.mutedUntil and person.mutedUntil > os.time() then
			button("Unmute", { text = "End mute", kind = "quiet" })
		else
			button("Mute", { text = "Mute", kind = "danger", fields = { { name = "minutes", label = "How long?", kind = "choice", options = MUTES }, why }, confirm = `{name} cannot write in the chat.` })
		end
		if banned and (banned < 0 or banned > os.time()) then
			button("Unban", { text = "End ban", kind = "quiet", confirm = `{name} can play again.` })
		else
			button("Ban", { text = "Ban", kind = "danger", fields = { { name = "days", label = "How long?", kind = "choice", options = BANS }, why }, confirm = `{name} cannot join any server of this game.` })
			button("BanForever", { text = "Ban for good", kind = "danger", fields = { why }, confirm = `{name} can never join again, until you end the ban.` })
		end
		button("Gift", {
			text = "Gift", kind = "primary", confirm = `Send this to {name}?`,
			fields = { { name = "coins", label = "Coins", kind = "number", min = 0, max = 100000, default = 0 }, { name = "item", label = "Item", kind = "choice", options = GiftBox.options(actor.role) } },
		})
	end
	table.insert(items, { type = "buttons", buttons = buttons })
	if actor.role == "Owner" then
		local more: { any } = {}
		if data then
			table.insert(more, { text = "Purchases and old saves", kind = "quiet", open = "Care", arg = userId })
		end
		if Store.memberAsync(userId) then -- also when they are not in the team any more
			table.insert(more, { text = "What they did in the team", kind = "quiet", open = "Member", arg = userId })
		end
		table.insert(items, { type = "buttons", buttons = more })
	end

	if PanelRules.mayActOn(actor.id, actor.role, userId, role) then
		table.insert(items, { type = "head", text = "Notes of the team" })
		local noteButtons = {}
		for _, note in People.NOTES do
			table.insert(noteButtons, { text = note, kind = if person.notes[note] then "primary" else "quiet", act = "Note", args = { target = userId, note = note } })
		end
		table.insert(items, { type = "buttons", buttons = noteButtons })
	end
	table.insert(items, { type = "head", text = "What the team did" })
	if #person.history == 0 then
		table.insert(items, { type = "text", text = "Nothing yet." })
	end
	for i = #person.history, math.max(1, #person.history - 14), -1 do
		local item = person.history[i]
		table.insert(items, {
			type = "row", text = item.action .. (if item.reason then `: {Panel.reasonWords(item.reason)}` else ""),
			note = `{Words.ago(item.at)}, by {item.by}{if item.detail then `, {item.detail}` else ""}`,
		})
	end
	table.insert(items, { type = "text", text = "Bad words, threats, or private information: also use Report in the menu of Roblox. Roblox looks at the chat, the team cannot." })
	return { title = name, items = items, back = "Players" }
end)

---------------------------------------------------------------- actions

Panel.action("Find", {
	light = true, args = { name = Check.string(20) },
	run = function(_, args)
		local id = if #args.name >= 3 then People.findAsync(args.name) else nil
		if not id then
			return false, "Nobody has this username"
		end
		return true, "", { open = "Player", arg = id }
	end,
})

Panel.action("Kick", {
	target = true, reason = true,
	run = function(actor, args, once)
		local text = `The team removed you from this server. Reason: {Panel.reasonWords(args.reason)}. {Panel.APPEAL}`
		local player = Players:GetPlayerByUserId(args.target)
		local look = if player then nil else PlayerData.lookAsync(args.target)
		if not player and not (look and look.server) then
			return false, "This player is not in the game now"
		end
		record(actor, args.target, "Kick", args.reason)
		Panel.remember(actor, "Kick", { args.target }, once)
		if player then
			player:Kick(text)
		else
			Store.tell({ kind = "Kick", who = args.target, text = text })
		end
		return true, "Removed from the server"
	end,
})

Panel.action("Mute", {
	target = true, reason = true, args = { minutes = Check.oneOf({ 10, 60, 1440 }) },
	run = function(actor, args, once)
		local untilAt = os.time() + args.minutes * 60
		local long = Words.span(args.minutes * 60)
		if not record(actor, args.target, "Mute", args.reason, long, function(person)
			person.mutedUntil, person.mutedBy = untilAt, actor.id
		end) then
			return false, "Roblox did not answer. Try again"
		end
		Panel.remember(actor, "Mute", { args.target }, once)
		People.setMuteHere(args.target, untilAt)
		Store.tell({ kind = "Mute", who = args.target, untilAt = untilAt })
		local player = Players:GetPlayerByUserId(args.target)
		if player then
			Show.say(player, `You cannot chat for {long}. Reason: {Panel.reasonWords(args.reason)}`, "bad")
		end
		return true, `Muted for {long}`
	end,
})

Panel.action("Unmute", {
	target = true,
	run = function(actor, args)
		local worked = PlayersTab.unmuteAsync(actor, args.target)
		return worked, if worked then "Can chat again" else "Roblox did not answer. Try again"
	end,
})

Panel.action("Ban", {
	target = true, reason = true, args = { days = Check.integer(1, 30) },
	run = function(actor, args, once)
		if actor.role ~= "Owner" and args.days > PanelRules.ADMIN_BAN_DAYS then
			return false, `An Admin can ban for {PanelRules.ADMIN_BAN_DAYS} days at most`
		end
		return banAsync(actor, args.target, args.days, args.reason, once)
	end,
})

Panel.action("BanForever", {
	target = true, reason = true,
	run = function(actor, args, once)
		return banAsync(actor, args.target, -1, args.reason, once)
	end,
})

Panel.action("Unban", {
	target = true,
	run = function(actor, args)
		local worked = PlayersTab.unbanAsync(actor, args.target)
		return worked, if worked then "Can play again" else "Roblox did not answer. Try again, or use Bans in the Creator Hub"
	end,
})

Panel.action("Note", {
	target = true, args = { note = Check.oneOf(People.NOTES) },
	run = function(_, args)
		local on = false
		local worked = People.changeAsync(args.target, function(person)
			on = person.notes[args.note] == nil
			person.notes[args.note] = if on then os.time() else nil
		end)
		return worked, if not worked then "Roblox did not answer. Try again" elseif on then `Noted: {args.note}` else `Note removed: {args.note}`
	end,
})

Panel.action("Watch", {
	target = true, light = true,
	run = function(actor, args)
		local player = Players:GetPlayerByUserId(args.target)
		local root = player and player.Character and player.Character.PrimaryPart
		if not player or not root then
			return false, "This player is not in this server"
		end
		if workspace.StreamingEnabled then
			actor.player.ReplicationFocus = root -- so the world around them is there
		end
		return true, "", { tool = "Watch", who = args.target, name = player.Name }
	end,
})

Panel.action("StopWatching", {
	light = true,
	run = function(actor)
		actor.player.ReplicationFocus = nil
		return true, ""
	end,
})

Panel.action("GoTo", {
	target = true,
	run = function(actor, args)
		local player = Players:GetPlayerByUserId(args.target)
		local root = player and player.Character and player.Character.PrimaryPart
		if root then
			MoveCheck.teleport(actor.player, root.CFrame * CFrame.new(0, 0, 5))
			return true, "Here you are"
		end
		local look = PlayerData.lookAsync(args.target)
		if not look or not look.server then
			return false, "This player is not in the game now"
		end
		local options = Instance.new("TeleportOptions")
		options.ServerInstanceId = look.server
		local worked = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { actor.player }, options)
		end)
		return worked, if worked then "On the way to their server" else "That server cannot be joined"
	end,
})

function PlayersTab.start()
	-- What other servers ask for. Only servers of this game can send these.
	Store.act:Connect(function(message)
		if message.kind == "Kick" then
			local player = Players:GetPlayerByUserId(message.who)
			if player then
				player:Kick(message.text)
			end
		elseif message.kind == "Mute" and Players:GetPlayerByUserId(message.who) then
			People.setMuteHere(message.who, message.untilAt)
		end
	end)
end

return PlayersTab
