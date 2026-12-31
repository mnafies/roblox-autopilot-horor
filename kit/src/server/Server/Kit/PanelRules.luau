--!strict
-- Who may do what in the owner panel, and how much of it. Numbers and tables only, so it can be tested without a game.
-- This is the only list of permissions. A page or an action that is not in it does not exist for anybody.

local PanelRules = {}

local HOUR, DAY = 3600, 86400
PanelRules.RANK = { Moderator = 1, Admin = 2, Owner = 3 } :: { [string]: number }
PanelRules.PROBATION = 7 * DAY -- a new member is a Moderator this long, unless the owner decides otherwise
PanelRules.ADMIN_BAN_DAYS = 7
PanelRules.LONGEST_MUTE = DAY
PanelRules.KEPT = 300 -- actions remembered per member, to undo them

PanelRules.PAGES = {
	Dashboard = "Moderator", Players = "Moderator", Player = "Moderator", Reports = "Moderator",
	Suspicious = "Admin", Events = "Admin", Gifts = "Admin", Announce = "Admin",
	Pins = "Owner", Care = "Owner", Restore = "Owner", Game = "Owner", Creator = "Owner", Moments = "Owner", Team = "Owner", Member = "Owner", Logs = "Owner",
} :: { [string]: string }

PanelRules.ACTIONS = {
	Find = "Moderator", Watch = "Moderator", StopWatching = "Moderator", Mute = "Moderator", Unmute = "Moderator", Kick = "Moderator", Note = "Moderator",
	TakeReport = "Moderator", CloseReport = "Moderator",
	GoTo = "Admin", Ban = "Admin", AssignReport = "Admin", IgnoreSuspect = "Admin", WatchSuspect = "Admin",
	StartEvent = "Admin", StopEvent = "Admin", Announce = "Admin", Gift = "Admin",
	BanForever = "Owner", Unban = "Owner", GiftEveryone = "Owner", MakeCode = "Owner", StopCode = "Owner",
	CountGift = "Admin", GiftServer = "Admin", PreviewNews = "Owner", SendNews = "Owner", StopNews = "Owner", Resend = "Owner", RestoreData = "Owner",
	Switch = "Owner", CreatorTool = "Owner", World = "Owner", NewPlayer = "Owner", Moment = "Owner", Spotlight = "Owner", Quiet = "Owner", Pin = "Owner",
	AddMember = "Owner", ChangeMember = "Owner", RemoveMember = "Owner", Unfreeze = "Owner", UndoMember = "Owner",
	Emergency = "Owner", FreezeTeam = "Owner", ClearAlert = "Owner", FindLogs = "Owner",
} :: { [string]: string }

-- How often in an hour. Going over it freezes the access of that member until the owner looks at it.
PanelRules.PER_HOUR = {
	Moderator = { Kick = 10, Mute = 15, Punish = 20, Any = 80 },
	Admin = { Kick = 15, Mute = 25, Ban = 5, Punish = 30, Gift = 20, GiftServer = 5, StartEvent = 6, Announce = 6, Any = 120 },
} :: { [string]: { [string]: number } }
local PUNISH = { Kick = true, Mute = true, Ban = true }

export type Done = { id: string, kind: string, target: number?, name: string?, at: number, undone: boolean? }
export type Member = {
	role: string?, name: string, since: number, ends: number?, by: number?,
	trial: number?, -- until when a new Moderator is only trying out
	left: number?, -- when they were removed; what they did can still be undone
	frozen: { at: number, why: string }?,
	hour: { { at: number, kind: string } }, -- what was done in the last hour
	day: number, coins: number, items: number, -- given away on this day
	given: { [string]: { number } }, -- [user id] = when
	done: { Done },
}

function PanelRules.member(role: string, name: string, now: number, ends: number?, by: number?): Member
	return { role = role, name = name, since = now, ends = ends, by = by, hour = {}, day = 0, coins = 0, items = 0, given = {}, done = {} }
end

-- The role somebody has at this moment. nil when it ended, was taken away, or is frozen.
function PanelRules.roleOf(member: any, now: number): string?
	if type(member) ~= "table" or not PanelRules.RANK[member.role] or member.role == "Owner" or member.frozen then
		return nil
	end
	return if member.ends and member.ends <= now then nil else member.role
end

local function enough(role: string?, needed: string?): boolean
	return role ~= nil and needed ~= nil and (PanelRules.RANK[role] or 0) >= PanelRules.RANK[needed]
end

function PanelRules.may(role: string?, action: string): boolean
	return enough(role, PanelRules.ACTIONS[action])
end

function PanelRules.mayOpen(role: string?, page: string): boolean
	return enough(role, PanelRules.PAGES[page])
end

-- Nobody can act on the owner, on themselves, or on somebody with the same role.
function PanelRules.mayActOn(actor: number, role: string, target: number, targetRole: string?): boolean
	return actor ~= target and targetRole ~= "Owner" and (PanelRules.RANK[role] or 0) > (PanelRules.RANK[targetRole or ""] or 0)
end

export type Gift = { coins: number?, item: string?, people: number, target: number? }
export type Limits = { coins: number, items: number }

-- Counts one action of a member. It changes the member, also when the answer is no.
-- "Ok", or why not: "NoRole", "Frozen", "Limit" (frozen just now), "Daily".
function PanelRules.spend(member: any, action: string, now: number, gift: Gift?, limits: Limits?): string
	if type(member) == "table" and member.frozen then
		return "Frozen"
	end
	local role = PanelRules.roleOf(member, now)
	if not role or not PanelRules.may(role, action) then
		return "NoRole"
	end
	local recent, same, punished = {}, 1, if PUNISH[action] then 1 else 0
	for _, item in member.hour do
		if now - item.at < HOUR then
			table.insert(recent, item)
			same += if item.kind == action then 1 else 0
			punished += if PUNISH[item.kind] then 1 else 0
		end
	end
	member.hour = recent
	local most = PanelRules.PER_HOUR[role]
	if same > (most[action] or math.huge) or punished > most.Punish or #recent + 1 > most.Any then
		member.frozen = { at = now, why = `Too many actions in one hour ({action})` }
		return "Limit"
	end
	if gift and limits then
		local day = now // DAY
		if member.day ~= day then
			member.day, member.coins, member.items = day, 0, 0
		end
		local coins, items = (gift.coins or 0) * gift.people, if gift.item then gift.people else 0
		if member.coins + coins > limits.coins or member.items + items > limits.items then
			return "Daily"
		end
		member.coins += coins
		member.items += items
	end
	table.insert(recent, { at = now, kind = action })
	return "Ok"
end

-- Remembers something that can be undone.
function PanelRules.remember(member: any, done: Done)
	table.insert(member.done, done)
	while #member.done > PanelRules.KEPT do
		table.remove(member.done, 1)
	end
end

local OFTEN, WEEK = 3, 7 * DAY
-- Notes a gift from one person to another. True when the same person got one often: the owner should have a look.
function PanelRules.gaveOften(member: any, target: number, now: number): boolean
	local key, times = tostring(target), {}
	for _, at in member.given[key] or {} do
		if now - at < WEEK then
			table.insert(times, at)
		end
	end
	table.insert(times, now)
	member.given[key] = times
	for other, list in member.given do
		if now - list[#list] >= WEEK then
			member.given[other] = nil
		end
	end
	return #times >= OFTEN
end

return PanelRules
