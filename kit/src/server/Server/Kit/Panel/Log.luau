--!strict
-- Who did what to whom, when, and why. One list per day. Nothing in the panel can delete a line. The only change ever made is
-- taking a player's name out when Roblox passes on their request.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Store = require(script.Parent.Store)

local Log = {}

export type Line = {
	id: string, at: number, by: number, byName: string, role: string, action: string, ok: boolean, target: number?, targetName: string?,
	reason: string?, detail: string?, proof: { string }?,
}

local MOST = 6000 -- lines per day; a data store entry could hold about twice as much
local DAY = 86400
local waiting: { Line } = {} -- not stored yet
local writing = false
local store: DataStore

Log.added = Signal.new()

local function key(at: number): string
	return `Log_{at // DAY}`
end

local function writeAsync()
	if writing then
		return
	end
	writing = true
	while #waiting > 0 do
		local day, batch = key(waiting[1].at), {}
		for _, line in waiting do
			if key(line.at) == day then
				table.insert(batch, line)
			end
		end
		local worked = Store.updateAsync(store, day, function(old)
			local list, known = if type(old) == "table" then old else {}, {}
			for i = math.max(1, #list - #batch - 50), #list do
				known[list[i].id] = true -- a write that worked but was not confirmed is tried again
			end
			for _, line in batch do
				if not known[line.id] then
					table.insert(list, line)
				end
			end
			while #list > MOST do
				table.remove(list, 1)
			end
			return list
		end)
		if worked then
			for _, line in batch do
				table.remove(waiting, table.find(waiting, line))
			end
		else
			task.wait(15) -- the lines wait here, and readAsync shows them meanwhile
		end
	end
	writing = false
end

function Log.add(line: { [string]: any })
	line.id, line.at = Store.newId(), os.time()
	table.insert(waiting, line :: any)
	Log.added:Fire(line)
	task.spawn(writeAsync)
end

-- The lines of one day, the newest first. daysAgo 0 is today.
function Log.readAsync(daysAgo: number): { Line }
	local day = key(os.time() - daysAgo * DAY)
	local _, stored = Store.readAsync(store, day)
	local list: { Line }, known = {}, {}
	for _, line in stored or {} do
		table.insert(list, line)
		known[line.id] = true
	end
	for _, line in waiting do
		if key(line.at) == day and not known[line.id] then
			table.insert(list, line)
		end
	end
	table.sort(list, function(a: Line, b: Line)
		return a.at > b.at
	end)
	return list
end

-- Whether a line has these words in it: a name, an action, a reason.
function Log.matches(line: Line, words: string): boolean
	local all = string.lower(table.concat({ line.byName, line.targetName or "", line.action, line.reason or "", line.detail or "", line.role }, " "))
	for word in string.gmatch(string.lower(words), "%S+") do
		if not string.find(all, word, 1, true) then
			return false
		end
	end
	return true
end

-- Does something with every day. Returns whether that worked for all of them.
local function eachDayAsync(what: string, work: (day: string) -> boolean): boolean
	local all = true
	return Store.try(what, function()
		local pages = store:ListKeysAsync("Log_")
		while true do
			for _, item in pages:GetCurrentPage() do
				all = work(item.KeyName) and all
			end
			if pages.IsFinished then
				return true
			end
			pages:AdvanceToNextPageAsync()
		end
	end) and all
end

-- What the log knows about somebody: how they were called, and to whom they did something. Roblox no longer tells the name of an
-- account that is gone, and that is when it has to be found in the middle of a text.
function Log.tracesAsync(userId: number): (boolean, { [string]: boolean }, { [number]: boolean })
	local names, touched = {}, {}
	local worked = eachDayAsync("reading the log", function(day)
		local answered, list = Store.readAsync(store, day)
		for _, line in list or {} do
			if line.by == userId then
				names[line.byName] = true
				if line.target then
					touched[line.target] = true
				end
			end
			if line.target == userId and line.targetName then
				names[line.targetName] = true
			end
		end
		return answered
	end)
	return worked, names, touched
end

-- names: how this player was called, because it can also stand in the middle of a line.
function Log.eraseAsync(userId: number, names: { [string]: boolean }): boolean
	return eachDayAsync("cleaning the log", function(day)
		return (Store.updateAsync(store, day, function(list)
			local changed = false
			for _, line in list or {} do
				if line.by == userId then
					line.by, line.byName, changed = 0, "Deleted player", true
				end
				if line.target == userId then
					line.target, line.targetName, line.proof, changed = 0, "Deleted player", nil, true
				end
				for name in names do
					if line.detail and string.find(line.detail, name, 1, true) then
						line.detail, changed = (string.gsub(line.detail, (string.gsub(name, "%p", "%%%0")), "Deleted player")), true
					end
				end
			end
			return if changed then list else nil
		end))
	end)
end

function Log.start()
	store = Store.open("PanelLog")
	game:BindToClose(function()
		local since = os.clock()
		while #waiting > 0 and os.clock() - since < 20 do
			task.wait(0.2)
		end
	end)
end

return Log
