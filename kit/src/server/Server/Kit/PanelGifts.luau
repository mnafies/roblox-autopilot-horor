--!strict
-- What gifts and a restore do to a save. Works on plain tables, so it can be tested without a game.

local Receipts = require("./Receipts")

local PanelGifts = {}

local KEPT = 90 * 86400 -- seconds; longer than any gift can still arrive

export type Gift = { coins: number?, item: string?, paid: boolean? }

local function tidy(gifts: { [string]: any }, now: number)
	for id, note in gifts do
		if now - (note.at or 0) > KEPT then
			gifts[id] = nil
		end
	end
end

-- Gives a gift once, however often it arrives. Answers whether it was given now.
function PanelGifts.apply(data: any, id: string, gift: Gift, now: number): boolean
	data.gifts = data.gifts or {}
	if data.gifts[id] then
		return false
	end
	tidy(data.gifts, now)
	local note: any = { at = now }
	if gift.coins then
		note.coins = gift.coins
		data.coins += gift.coins
	end
	if gift.item and not data.owned[gift.item] then
		note.item = gift.item
		data.owned[gift.item] = true
	end
	data.gifts[id] = note
	return true
end

-- Takes a gift back. Coins that are spent already stay spent: nobody ends up below zero. A gift that has not arrived yet will
-- not arrive any more.
function PanelGifts.takeBack(data: any, id: string, now: number): boolean
	data.gifts = data.gifts or {}
	local note = data.gifts[id]
	if note and note.back then
		return false
	end
	if note then
		data.coins = math.max(0, data.coins - (note.coins or 0))
		if note.item then
			data.owned[note.item] = nil
		end
	end
	data.gifts[id] = { at = now, back = true }
	return note ~= nil
end

-- Notes a purchase next to its grant, so there is a history to look at.
function PanelGifts.bought(name: string, id: string, grant: (any) -> (), now: number): (any) -> ()
	return function(data)
		grant(data)
		data.bought = data.bought or {}
		table.insert(data.bought, { id = id, name = name, at = now })
		while #data.bought > 200 do
			table.remove(data.bought, 1)
		end
	end
end

-- Gives a purchase that is in the history once more, and only once.
function PanelGifts.resend(data: any, purchaseId: string, products: { [string]: (any) -> () }): (boolean, string)
	for _, item in data.bought or {} do
		if item.id == purchaseId then
			local grant = products[item.name]
			if not grant then
				return false, "This product does not exist any more"
			end
			local mark = `again:{purchaseId}`
			if Receipts.has(data, mark) then
				return false, "It was sent again already"
			end
			local worked, problem = Receipts.apply(data, mark, grant)
			return worked, if worked then `{item.name} was sent again` else tostring(problem)
		end
	end
	return false, "This purchase is not in the records"
end

-- An older save, with everything bought for Robux since then, and the settings of today.
function PanelGifts.restored(old: any, now: any, products: { [string]: (any) -> () }): any
	local data = Receipts.copy(old)
	data.purchases, data.bought = data.purchases or {}, data.bought or {}
	for _, item in now.bought or {} do
		if not Receipts.has(data, item.id) and products[item.name] then
			Receipts.apply(data, item.id, PanelGifts.bought(item.name, item.id, products[item.name], item.at))
		end
	end
	for _, id in now.purchases or {} do
		local again = string.match(id, "^again:(.+)$")
		if again and not Receipts.has(data, id) then
			PanelGifts.resend(data, again, products)
		end
		if not table.find(data.purchases, id) then
			table.insert(data.purchases, id) -- Roblox may still ask about it, and it must not be given twice
		end
	end
	for id, note in now.gifts or {} do
		if note.back then -- what was taken back stays taken back
			PanelGifts.takeBack(data, id, note.at)
		end
	end
	data.settings, data.visits = Receipts.copy(now.settings), now.visits
	return data
end

return PanelGifts
