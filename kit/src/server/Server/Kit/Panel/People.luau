--!strict
-- What the panel remembers about one player: what the team did, reports, a mute, a few notes to choose from. Nothing private,
-- no words that players wrote, and never who sent a report.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local PlayerData = require(script.Parent.Parent.PlayerData)
local Store = require(script.Parent.Store)

local People = {}

export type Reports = { count: number, reasons: { [string]: number }, first: number, last: number, assigned: number?, assignedName: string? }
export type Person = {
	name: string,
	history: { { at: number, action: string, by: string, byId: number, reason: string?, detail: string? } },
	notes: { [string]: number }, -- [note] = when
	mutedUntil: number?, mutedBy: number?,
	bannedUntil: number?, bannedBy: number?, -- -1 is for ever
	reports: Reports?, teamReports: Reports?,
	watched: boolean?,
	failed: { { id: string, name: string, at: number } }?, -- paid, and not given yet
}

People.NOTES = { "Was warned", "Is often friendly", "Helped other players", "Needs help with the game", "Appealed a decision", "Team should watch" }

local store: DataStore
local lists: { [string]: OrderedDataStore } = {}
People.LISTS = { "PanelReports", "PanelTeamReports", "PanelSuspects" }

local function key(userId: number): string
	return `User_{userId}`
end

local function fill(value: any): Person
	local person = if type(value) == "table" then value else {}
	person.name = person.name or "?"
	person.history = person.history or {}
	person.notes = person.notes or {}
	return person
end

function People.readAsync(userId: number): Person
	local _, value = Store.readAsync(store, key(userId))
	return fill(value)
end

function People.changeAsync(userId: number, change: (Person) -> ()): (boolean, any)
	return Store.updateAsync(store, key(userId), function(old)
		local person = fill(old)
		change(person)
		return person
	end, userId)
end

function People.noteAction(person: Person, action: string, by: string, byId: number, reason: string?, detail: string?)
	table.insert(person.history, { at = os.time(), action = action, by = by, byId = byId, reason = reason, detail = detail })
	while #person.history > 40 do
		table.remove(person.history, 1)
	end
end

---------------------------------------------------------------- names

local names: { [number]: string } = {}
function People.nameAsync(userId: number): string
	local here = Players:GetPlayerByUserId(userId)
	if here then
		return here.Name
	elseif names[userId] then
		return names[userId]
	end
	local worked, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	names[userId] = if worked then name else `Player {userId}`
	return names[userId]
end

-- A player by their exact username, also when they are not here.
function People.findAsync(name: string): number?
	for _, player in Players:GetPlayers() do
		if string.lower(player.Name) == string.lower(name) then
			return player.UserId
		end
	end
	local worked, id = pcall(function()
		return Players:GetUserIdFromNameAsync(name)
	end)
	return if worked then id else nil
end

---------------------------------------------------------------- lists that are sorted by time

function People.mark(list: string, userId: number, on: boolean)
	Store.try(`the list {list}`, function()
		if on then
			lists[list]:SetAsync(tostring(userId), os.time())
		else
			lists[list]:RemoveAsync(tostring(userId))
		end
		return true
	end)
end

-- The newest of a list: user ids.
function People.listAsync(list: string, most: number): { number }
	local ids = {}
	Store.try(`the list {list}`, function()
		table.clear(ids)
		for _, item in lists[list]:GetSortedAsync(false, most):GetCurrentPage() do
			table.insert(ids, tonumber(item.key) :: number)
		end
		return true
	end)
	return ids
end

---------------------------------------------------------------- reports

function People.report(userId: number, name: string, reason: string, aboutTeam: boolean)
	local field = if aboutTeam then "teamReports" else "reports"
	People.changeAsync(userId, function(person: any)
		person.name = name
		local reports = person[field] or { count = 0, reasons = {}, first = os.time(), last = 0 }
		reports.count += 1
		reports.last = os.time()
		reports.reasons[reason] = (reports.reasons[reason] or 0) + 1
		person[field] = reports
	end)
	People.mark(if aboutTeam then "PanelTeamReports" else "PanelReports", userId, true)
end

---------------------------------------------------------------- mute

local mutes: { [number]: number } = {} -- until when, for players in this server

local function applyTo(source: TextSource)
	local untilAt = mutes[source.UserId]
	if untilAt and untilAt > os.time() then
		if source.CanSend then
			source.CanSend = false
			source:SetAttribute("KitMuted", true)
		end
	elseif source:GetAttribute("KitMuted") then -- only what the panel switched off, never what Roblox did
		source.CanSend = true
		source:SetAttribute("KitMuted", nil)
	end
end

local function applyAll()
	for _, item in TextChatService:GetDescendants() do
		if item:IsA("TextSource") then
			applyTo(item)
		end
	end
end

-- Only in this server; the stored time takes care of the others.
function People.setMuteHere(userId: number, untilAt: number?)
	mutes[userId] = untilAt
	local player = Players:GetPlayerByUserId(userId)
	if player then
		player:SetAttribute("MutedUntil", if untilAt and untilAt > os.time() then untilAt else nil)
	end
	applyAll()
end

function People.isMuted(userId: number): boolean
	return (mutes[userId] or 0) > os.time()
end

function People.eraseAsync(userId: number): boolean
	return (Store.try("deleting a player", function()
		store:RemoveAsync(key(userId))
		for _, list in lists do
			list:RemoveAsync(tostring(userId))
		end
		return true
	end))
end

-- Takes a former team member out of what is kept about another player.
function People.forgetAsync(userId: number, member: number): boolean
	return (Store.updateAsync(store, key(userId), function(old)
		local changed = false
		for _, item in if old then old.history or {} else {} do
			if item.byId == member then
				item.by, item.byId, changed = "Deleted player", 0, true
			end
		end
		for _, reports in if old then { old.reports or {}, old.teamReports or {} } else {} do
			if reports.assigned == member then
				reports.assigned, reports.assignedName, changed = nil, nil, true
			end
		end
		return if changed then old else nil
	end, userId))
end

function People.start()
	store = Store.open("PanelPeople")
	for _, name in People.LISTS do
		pcall(function() -- a place file that was never published has none
			lists[name] = DataStoreService:GetOrderedDataStore(name)
		end)
	end
	TextChatService.DescendantAdded:Connect(function(item)
		if item:IsA("TextSource") then
			applyTo(item)
		end
	end)
	PlayerData.opened:Connect(function(player: Player)
		if PlayerData.isTrial(player) then
			return
		end
		local person = People.readAsync(player.UserId)
		if person.mutedUntil and person.mutedUntil > os.time() then
			People.setMuteHere(player.UserId, person.mutedUntil)
		end
		local last = person.history[#person.history]
		if last and os.time() - last.at < 7 * 86400 and last.action ~= "Unmute" and last.action ~= "Unban" then
			player:SetAttribute("TeamDecision", last.action) -- so they can say that it was unfair
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		mutes[player.UserId] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			for userId, untilAt in table.clone(mutes) do
				if untilAt <= os.time() then
					People.setMuteHere(userId, nil)
				end
			end
		end
	end)
end

return People
