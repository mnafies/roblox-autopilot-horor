--!strict
-- Helps one player: what they bought, sending something again, and going back to an older save. Only for the owner.
-- Robux cannot be given back from here; players ask Roblox for that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local Panel = require(script.Parent.Parent.Panel)
local PanelGifts = require(script.Parent.Parent.Parent.PanelGifts)
local People = require(script.Parent.Parent.People)
local PlayerData = require(script.Parent.Parent.Parent.PlayerData)
local Players = game:GetService("Players")
local Products = require(script.Parent.Parent.Parent.Parent.Products) :: any
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local BUSY = "Roblox did not answer. Try again"
local SKIP = { settings = true, purchases = true, bought = true, gifts = true, codes = true, version = true }

local Care = {}
local store: DataStore

local function count(list: any): number
	local many = 0
	for _ in list or {} do
		many += 1
	end
	return many
end

local function short(data: any): string
	return `{Words.count(data.coins or 0, "coin")}, {Words.count(count(data.owned), "item")}, {Words.span(data.playSeconds or 0)} played`
end

-- An older save by its version, or the copy that was made before the last restore.
local function oldAsync(userId: number, version: string): (any, number)
	if version == "backup" then
		local _, copy = Store.readAsync(store, `User_{userId}`)
		return copy and copy.data, if copy then copy.at else 0
	end
	for _, item in PlayerData.versionsAsync(userId, 12) do
		if item.version == version then
			return item.data, item.at
		end
	end
	return nil, 0
end

Panel.page("Care", { order = 8 }, function(_, userId)
	if type(userId) ~= "number" then
		return { title = "Care", items = {
			{ type = "text", text = "For when something is missing. Find the player, then choose Purchases and old saves." },
			{ type = "form", button = { text = "Find", act = "Find" }, fields = { { name = "name", label = "Username", kind = "text", max = 20, placeholder = "Exact username" } } },
			{ type = "text", text = "Robux cannot be given back from here. Roblox decides about that: roblox.com/support." },
		} :: { any } }
	end
	local look = PlayerData.lookAsync(userId)
	assert(look, "there is no save")
	local player = Players:GetPlayerByUserId(userId)
	local data = if player and not PlayerData.isTrial(player) then PlayerData.get(player) or look.data else look.data
	local items: { any } = { { type = "stat", label = "Now", value = short(data) }, { type = "head", text = "Bought with Robux" } }
	local bought = data.bought or {}
	for i = #bought, math.max(1, #bought - 24), -1 do
		local again = table.find(data.purchases or {}, `again:{bought[i].id}`) ~= nil
		table.insert(items, {
			type = "row", text = bought[i].name, note = `{Words.date(bought[i].at)}{if again then ", was sent again" else ""}`,
			buttons = if again then nil else { { text = "Send again", kind = "quiet", act = "Resend", args = { target = userId, id = bought[i].id }, confirm = `Gives {bought[i].name} once more, without paying. This works one time.` } },
		})
	end
	if #bought == 0 then
		table.insert(items, { type = "text", text = "Nothing in the records." })
	end
	for _, item in People.readAsync(userId).failed or {} do
		if not table.find(data.purchases or {}, item.id) then
			table.insert(items, { type = "row", text = `{item.name}: paid, not given yet`, note = `{Words.ago(item.at)}. Roblox sends it again when they join.`, tone = "bad" })
		end
	end
	table.insert(items, { type = "head", text = "Older saves" })
	table.insert(items, { type = "text", text = "Roblox keeps one for each hour, for 30 days." })
	if look.server then
		table.insert(items, { type = "text", text = "They are playing now. A save can only be changed when they have left." })
	end
	local _, copy = Store.readAsync(store, `User_{userId}`)
	if copy then
		table.insert(items, { type = "row", text = "From before the last restore", note = `{Words.ago(copy.at)}: {short(copy.data)}`, buttons = { { text = "Compare", kind = "quiet", open = "Restore", arg = `{userId}|backup` } } })
	end
	for _, item in PlayerData.versionsAsync(userId, 12) do
		table.insert(items, { type = "row", text = Words.ago(item.at), note = short(item.data), buttons = { { text = "Compare", kind = "quiet", open = "Restore", arg = `{userId}|{item.version}` } } })
	end
	return { title = `Care: {People.nameAsync(userId)}`, items = items, back = "Player", backArg = userId }
end)

local function plain(value: any): string
	return if value == nil then "as at the start" elseif type(value) == "table" then Words.count(count(value), "thing") elseif type(value) == "number" then (if value % 1 == 0 then Words.number(value) else tostring(value)) else tostring(value)
end

Panel.page("Restore", { tab = false }, function(_, arg)
	local id, version = string.match(tostring(arg), "^(%-?%d+)|(.+)$")
	local userId = tonumber(id) :: number
	local old, at = oldAsync(userId, version :: string)
	local look = PlayerData.lookAsync(userId)
	assert(old and look, "the old save is gone")
	local new = PanelGifts.restored(old, look.data, Products)
	local items: { any } = { { type = "text", text = `The save from {Words.ago(at)}. Things bought with Robux since then stay, and so do the settings.` } }
	local names = {}
	for name, value in look.data do
		if not SKIP[name] and plain(value) ~= plain(new[name]) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	for _, name in names do
		table.insert(items, { type = "stat", label = name, value = `now {plain(look.data[name])}, then {plain(new[name])}`, tone = "bad" })
	end
	if #names == 0 then
		table.insert(items, { type = "text", text = "Nothing would be different." })
	else
		table.insert(items, { type = "buttons", buttons = { {
			text = "Go back to this save", kind = "danger", act = "RestoreData", args = { target = userId, version = version },
			confirm = "The save of now is kept as a copy, so you can undo this.",
		} } })
	end
	return { title = "Before and after", items = items, back = "Care", backArg = userId }
end)

Panel.action("Resend", {
	target = true, args = { id = Check.string(100) },
	run = function(_, args)
		local player = Players:GetPlayerByUserId(args.target)
		if player and PlayerData.get(player) and not PlayerData.isTrial(player) then
			local worked, text = false, ""
			PlayerData.change(player, function(data)
				worked, text = PanelGifts.resend(data, args.id, Products)
			end)
			PlayerData.save(player)
			return worked, text
		end
		local look = PlayerData.lookAsync(args.target)
		if not look then
			return false, "There is no save"
		end
		local worked, text = PanelGifts.resend(look.data, args.id, Products) -- a try on the copy, to know the answer
		if not worked then
			return false, text
		end
		local sent = PlayerData.messageAsync(args.target, { kind = "Resend", id = args.id })
		return sent, if sent then text else BUSY
	end,
})

Panel.action("RestoreData", {
	target = true, args = { version = Check.string(100) },
	run = function(_, args)
		local old = oldAsync(args.target, args.version)
		local look = PlayerData.lookAsync(args.target)
		if not old or not look then
			return false, "That save is gone"
		elseif look.server then
			return false, "They are playing now. Try again when they have left"
		end
		local kept = Store.updateAsync(store, `User_{args.target}`, function()
			return { at = os.time(), data = look.data }
		end, args.target)
		if not kept then
			return false, "The copy of the save of now could not be made, so nothing was changed. Try again"
		end
		local worked, problem = PlayerData.replaceAsync(args.target, function(now)
			return PanelGifts.restored(old, now, Products)
		end)
		return worked, if worked then "Restored" else problem or BUSY, if worked then { open = "Care", arg = args.target } else nil
	end,
})

function Care.start()
	store = Store.open("PanelBackups")
	PlayerData.alsoErase("PanelBackups", function(userId)
		return (Store.try("deleting a copy", function()
			store:RemoveAsync(`User_{userId}`)
			return true
		end))
	end)
	PlayerData.onMessage("Resend", function(_, data, message)
		PanelGifts.resend(data, message.id, Products)
	end)
end

return Care
