--!strict
-- Gifts for one player, for a server, for everybody, and gift codes. What is given away in total is shown before it is sent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Config = require(ReplicatedStorage.Shared.GameConfig) :: any
local GiftBox = require(script.Parent.Parent.GiftBox)
local Live = require(script.Parent.Parent.Parent.Live)
local Panel = require(script.Parent.Parent.Panel)
local PanelRules = require(script.Parent.Parent.Parent.PanelRules)
local People = require(script.Parent.Parent.People)
local PlayerData = require(script.Parent.Parent.Parent.PlayerData)
local Remotes = require(script.Parent.Parent.Parent.Remotes)
local Show = require(script.Parent.Parent.Parent.Show)
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local MOST_COINS = Panel.config.ownerCoins or 100000 -- in one gift, for everybody
local MOST_CODES = 40
local BUSY = "Roblox did not answer. Try again"
local coinsCheck = Check.integer(0, MOST_COINS)
local USES = { { 0, "No limit" }, { 100, "100 players" }, { 1000, "1,000 players" }, { 10000, "10,000 players" } }
local DAYS = { { 1, "1 day" }, { 3, "3 days" }, { 7, "7 days" }, { 30, "30 days" } }

local Gifts = {}

local function itemCheck(value: any): boolean
	return type(value) == "string" and (value == "" or Config.items[value] ~= nil)
end

-- What the form asks for, or why it cannot be given.
local function read(actor: Panel.Actor, args: any): (GiftBox.Gift?, string)
	local gift: GiftBox.Gift = { coins = if args.coins > 0 then args.coins else nil, item = if args.item ~= "" then args.item else nil }
	if not Live.isOn("Gifts") then
		return nil, "Gifts are closed now"
	elseif not gift.coins and not gift.item then
		return nil, "Choose coins or an item"
	elseif gift.item and actor.role ~= "Owner" and GiftBox.isPaid(gift.item) then
		return nil, "Only the owner can give away something that costs Robux"
	end
	return gift, ""
end

local function here(actorId: number): { number }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player.UserId ~= actorId then -- never for the one who gives
			table.insert(list, player.UserId)
		end
	end
	return list
end

-- The same few people again and again: the owner should know.
local function watchFriends(actor: Panel.Actor, targets: { number })
	if actor.role == "Owner" or #targets > 3 then
		return
	end
	for _, target in targets do
		local often = false
		Store.changeMemberAsync(actor.id, function(member)
			often = member ~= nil and PanelRules.gaveOften(member, target, os.time())
			return member
		end)
		if often then
			Store.alert("Gifts", `{actor.name} gave {People.nameAsync(target)} several gifts this week`, actor.id)
		end
	end
end

local function fields(role: string): { any }
	return {
		{ name = "coins", label = "Coins for each", kind = "number", min = 0, max = MOST_COINS, default = 0 },
		{ name = "item", label = "Item", kind = "choice", options = GiftBox.options(role) },
	}
end

local codesAsync: (fresh: boolean?) -> { [string]: any }

Panel.page("Gifts", { order = 6 }, function(actor)
	local items: { any } = {}
	if not Live.isOn("Gifts") then
		table.insert(items, { type = "text", text = "Gifts are closed now.", tone = "bad" })
	end
	if actor.role ~= "Owner" then
		table.insert(items, { type = "text", text = `You can give away {Words.number(Panel.adminLimits.coins)} coins and {Panel.adminLimits.items} items a day. Everything is written down.` })
	end
	local one = fields(actor.role)
	table.insert(one, 1, { name = "name", label = "Username", kind = "text", max = 20, placeholder = "Exact username" })
	table.insert(items, { type = "head", text = "For one player" })
	table.insert(items, { type = "form", fields = one, button = { text = "Next", act = "CountGift", args = { to = "One", days = 0 } } })
	table.insert(items, { type = "head", text = "For everybody in this server" })
	table.insert(items, { type = "form", fields = fields(actor.role), button = { text = "Next", act = "CountGift", args = { to = "Server", name = "", days = 0 } } })
	if actor.role ~= "Owner" then
		return { title = "Gifts", items = items }
	end
	local all = fields(actor.role)
	table.insert(all, { name = "days", label = "Who plays within", kind = "choice", options = DAYS })
	table.insert(items, { type = "head", text = "For everybody in all servers" })
	table.insert(items, { type = "form", fields = all, button = { text = "Next", act = "CountGift", args = { to = "Everyone", name = "" } } })
	for _, gift in Store.state.gifts do
		if gift.untilAt > os.time() then
			table.insert(items, { type = "row", text = GiftBox.words({ coins = gift.coins, item = gift.item }), note = `Everybody who plays gets it. {Words.left(gift.untilAt)}` })
		end
	end
	table.insert(items, { type = "head", text = "Gift codes" })
	local code = fields(actor.role)
	table.insert(code, 1, { name = "code", label = "Code", kind = "text", max = 20, placeholder = "4 to 20 letters and numbers" })
	table.insert(code, { name = "days", label = "Works for", kind = "choice", options = DAYS })
	table.insert(code, { name = "uses", label = "How many players", kind = "choice", options = USES })
	table.insert(items, { type = "form", fields = code, button = { text = "Make the code", act = "MakeCode", confirm = "Everybody who knows the code can use it once." } })
	for name, def in codesAsync(true) do
		local open = def.untilAt > os.time() and not def.stopped
		local used = if def.uses > 0 then `, used {Gifts.usedAsync(name)} of {Words.number(def.uses)}` else ""
		table.insert(items, {
			type = "row", text = name, note = `{GiftBox.words(def)}{used}, {if def.stopped then "stopped" elseif open then Words.left(def.untilAt) else "over"}`,
			buttons = if open then { { text = "Stop", kind = "danger", act = "StopCode", args = { code = name }, confirm = `Nobody can use {name} any more.` } } else nil,
		})
	end
	return { title = "Gifts", items = items }
end)

---------------------------------------------------------------- sending

Panel.action("CountGift", {
	light = true, args = { to = Check.oneOf({ "One", "Server", "Everyone" }), name = Check.string(20), coins = coinsCheck, item = itemCheck, days = Check.oneOf({ 0, 1, 3, 7, 30 }) },
	run = function(actor, args)
		local gift, problem = read(actor, args)
		if not gift then
			return false, problem
		end
		local words = GiftBox.words(gift)
		if args.to == "One" then
			local id = if #args.name >= 3 then People.findAsync(args.name) else nil
			if not id then
				return false, "Nobody has this username"
			end
			return true, "", { confirm = { text = `{People.nameAsync(id)} gets {words}.`, act = "Gift", args = { target = id, coins = args.coins, item = args.item } } }
		elseif args.to == "Server" then
			local people = #here(actor.id)
			if people == 0 then
				return false, "Nobody else is in this server"
			end
			local total = if gift.coins then ` Together that is {Words.count(gift.coins * people, "coin")}.` else ""
			return true, "", { confirm = { text = `{people} {if people == 1 then "player gets" else "players get"} {words} each.{total}`, act = "GiftServer", args = { coins = args.coins, item = args.item } } }
		elseif actor.role ~= "Owner" or args.days == 0 then
			return false, "Only the owner can do this"
		end
		local now = 0
		for _, server in Store.serversAsync() do
			now += server.players
		end
		local total = if gift.coins then ` For the {now} playing now that is {Words.count(gift.coins * now, "coin")}, and more for everybody who comes.` else ` {now} are playing now.`
		return true, "", { confirm = { text = `Everybody who plays in the next {Words.count(args.days, "day")} gets {words}.{total}`, act = "GiftEveryone", args = { coins = args.coins, item = args.item, days = args.days } } }
	end,
})

local function counted(people: (any) -> number): (any) -> PanelRules.Gift
	return function(args)
		return { coins = if args.coins > 0 then args.coins else nil, item = if args.item ~= "" then args.item else nil, people = people(args) }
	end
end

Panel.action("Gift", {
	target = true, args = { coins = coinsCheck, item = itemCheck },
	gift = counted(function()
		return 1
	end),
	run = function(actor, args, once)
		local gift, problem = read(actor, args)
		if not gift then
			return false, problem
		end
		local id = `{actor.id}:{once}`
		if not GiftBox.giveAsync(args.target, id, gift, "the team") then
			return false, BUSY
		end
		Panel.remember(actor, "Gift", { args.target }, id)
		watchFriends(actor, { args.target })
		return true, `Sent: {GiftBox.words(gift)}`
	end,
})

Panel.action("GiftServer", {
	args = { coins = coinsCheck, item = itemCheck },
	gift = counted(function()
		return math.max(1, #Players:GetPlayers() - 1)
	end),
	run = function(actor, args, once)
		local gift, problem = read(actor, args)
		if not gift then
			return false, problem
		end
		local id, given = `{actor.id}:{once}`, {}
		for _, target in here(actor.id) do
			if GiftBox.giveAsync(target, id, gift, "the team") then
				table.insert(given, target)
			end
		end
		Panel.remember(actor, "Gift", given, id)
		watchFriends(actor, given)
		return #given > 0, if #given > 0 then `Sent {GiftBox.words(gift)} to {#given} {if #given == 1 then "player" else "players"}` else "Nobody else is in this server"
	end,
})

Panel.action("GiftEveryone", {
	args = { coins = coinsCheck, item = itemCheck, days = Check.oneOf({ 1, 3, 7, 30 }) },
	run = function(actor, args, once)
		local gift, problem = read(actor, args)
		if not gift then
			return false, problem
		end
		local id = `all:{once}`
		local worked = Store.changeStateAsync(function(state)
			for _, item in state.gifts do
				if item.id == id then
					return
				end
			end
			table.insert(state.gifts, { id = id, coins = gift.coins, item = gift.item, untilAt = os.time() + args.days * 86400, by = actor.name })
		end)
		return worked, if worked then `Everybody who plays gets {GiftBox.words(gift)}` else BUSY
	end,
})

---------------------------------------------------------------- codes

local store: DataStore
local known: { [string]: any }, readAt = {}, -math.huge

function codesAsync(fresh: boolean?): { [string]: any }
	if os.clock() - readAt > (if fresh then 0 else 15) then
		local worked, list = Store.readAsync(store, "Codes")
		if worked then
			known, readAt = list or {}, os.clock()
		end
	end
	return known
end

function Gifts.usedAsync(code: string): number
	local _, used = Store.readAsync(store, `Used_{code}`)
	return used or 0
end

Panel.action("MakeCode", {
	args = { code = Check.string(20), coins = coinsCheck, item = itemCheck, days = Check.oneOf({ 1, 3, 7, 30 }), uses = Check.oneOf({ 0, 100, 1000, 10000 }) },
	run = function(actor, args)
		local gift, problem = read(actor, args)
		local code = string.upper(args.code)
		if not gift then
			return false, problem
		elseif not string.match(code, "^%w%w%w%w+$") then
			return false, "A code has 4 to 20 letters and numbers"
		end
		local why: string? = nil
		local worked = Store.updateAsync(store, "Codes", function(old)
			local list, count, now = old or {}, 0, os.time()
			why = nil
			for name, def in list do
				if now - def.untilAt > 60 * 86400 then
					list[name] = nil
				else
					count += 1
				end
			end
			if list[code] then
				why = "This code was used before. Choose another one"
			elseif count >= MOST_CODES then
				why = `{MOST_CODES} codes at most`
			end
			if why then
				return nil
			end
			list[code] = { coins = gift.coins, item = gift.item, untilAt = now + args.days * 86400, uses = args.uses, at = now }
			return list
		end)
		return worked and not why, why or (if worked then `{code} works now` else BUSY)
	end,
})

Panel.action("StopCode", {
	args = { code = Check.string(20) },
	run = function(_, args)
		local worked = Store.updateAsync(store, "Codes", function(list)
			if not list or not list[args.code] then
				return nil
			end
			list[args.code].stopped = true
			return list
		end)
		return worked, if worked then "The code is stopped" else BUSY
	end,
})

local busy: { [Player]: boolean } = {}
local function redeem(player: Player, written: string)
	local code = string.upper(written)
	local data = PlayerData.get(player)
	if not Live.isOn("Gifts") then
		return Show.say(player, "Gifts are closed for a moment")
	elseif not data or PlayerData.isTrial(player) then
		return Show.say(player, "Try again in a moment")
	elseif data.codes[code] then
		return Show.say(player, "You used this code already")
	end
	local def = codesAsync()[code]
	if not def or def.stopped then
		return Show.say(player, "This code does not work")
	elseif def.untilAt <= os.time() then
		return Show.say(player, "This code is over")
	end
	if def.uses > 0 then
		local free = false
		local worked = Store.updateAsync(store, `Used_{code}`, function(used)
			free = (used or 0) < def.uses
			return if free then (used or 0) + 1 else nil
		end)
		if not worked then
			return Show.say(player, "Try again in a moment")
		elseif not free then
			return Show.say(player, "This code is used up")
		end
	end
	PlayerData.change(player, function(save)
		save.codes[code] = os.time()
	end)
	GiftBox.giveAsync(player.UserId, `code:{code}`, { coins = def.coins, item = def.item }, "a gift code")
	return
end

Panel.pins.Gifts = { text = "Gifts", open = "Gifts" }

function Gifts.start()
	store = Store.open("PanelCodes")
	Remotes.on("RedeemCode", { rate = 0.3, burst = 5, args = { Check.string(20) } }, function(player, code)
		if not busy[player] then -- two at once would use it twice
			busy[player] = true
			local worked, problem = pcall(redeem, player, code)
			busy[player] = nil
			if not worked then
				warn(`Gift code: {problem}`)
			end
		end
	end)
end

return Gifts
