--!strict
-- Gives what a purchase holds exactly once, however often Roblox reports it. Works on plain tables.

local Receipts = {}

local REMEMBERED = 200 -- purchases per player

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local new = {}
	for key, item in value do
		new[key] = copy(item)
	end
	return new
end
Receipts.copy = copy

function Receipts.has(data: any, purchaseId: string): boolean
	return data ~= nil and data.purchases ~= nil and table.find(data.purchases, purchaseId) ~= nil
end

-- grant changes the data it is given. It works on a copy, so one that fails halfway leaves nothing behind.
-- Returns whether the purchase is in the data now, and what went wrong if it is not.
function Receipts.apply(data: any, purchaseId: string, grant: (any) -> ()): (boolean, string?)
	if Receipts.has(data, purchaseId) then
		return true, nil
	end
	local draft = copy(data)
	local thread = coroutine.create(grant)
	local worked, problem = coroutine.resume(thread, draft)
	if not worked then
		return false, tostring(problem)
	elseif coroutine.status(thread) ~= "dead" then
		coroutine.close(thread)
		return false, "a grant must not wait for anything"
	end
	draft.purchases = draft.purchases or {}
	table.insert(draft.purchases, purchaseId)
	while #draft.purchases > REMEMBERED do
		table.remove(draft.purchases, 1)
	end
	for key, value in draft do
		data[key] = value
	end
	for key in data do
		if draft[key] == nil then
			data[key] = nil
		end
	end
	return true, nil
end

return Receipts
