--!strict
-- The team: who is in it, for how long, what each of them did, and undoing it. Only for the owner.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local GiftBox = require(script.Parent.Parent.GiftBox)
local Log = require(script.Parent.Parent.Log)
local Panel = require(script.Parent.Parent.Panel)
local PanelRules = require(script.Parent.Parent.Parent.PanelRules)
local People = require(script.Parent.Parent.People)
local PlayersTab = require(script.Parent.Players)
local Store = require(script.Parent.Parent.Store)
local Words = require(script.Parent.Parent.Words)

local DAY = 86400
local START = { { "Try", "Moderator, 7 days to try" }, { "Moderator", "Moderator right away" }, { "Admin", "Admin right away" } }
local ROLES = { { "Moderator", "Moderator" }, { "Admin", "Admin" } }
local ENDS = { { 0, "Until I change it" }, { 7, "7 days" }, { 30, "30 days" }, { 90, "90 days" } }
local BUSY = "Roblox did not answer. Try again"

local function describe(member: any): (string, string?)
	if not member.role then
		return `Not in the team since {Words.date(member.left or 0)}`, nil
	elseif member.frozen then
		return `{member.role}, paused {Words.ago(member.frozen.at)}: {member.frozen.why}`, "bad"
	elseif member.ends and member.ends <= os.time() then
		return `Was {member.role}, the time is over`, nil
	elseif member.trial then
		return if member.trial > os.time() then `{member.role}, trying out, {Words.left(member.trial)}` else `{member.role}, the 7 days are over: decide`, "good"
	end
	return member.role .. (if member.ends then `, {Words.left(member.ends)}` else ""), nil
end

Panel.page("Team", { order = 12 }, function()
	local items: { any } = {
		{ type = "head", text = "Add somebody" },
		{
			type = "form", button = { text = "Add to the team", act = "AddMember", confirm = "This person can use the panel in every server." },
			fields = {
				{ name = "name", label = "Username", kind = "text", max = 20, placeholder = "Exact username" },
				{ name = "start", label = "Starts as", kind = "choice", options = START },
				{ name = "days", label = "How long?", kind = "choice", options = ENDS },
			},
		},
		{ type = "head", text = "Members" },
	}
	local any = false
	for id, member in Store.team do
		any = true
		local note, tone = describe(member)
		table.insert(items, { type = "row", text = member.name, note = note, tone = tone, buttons = { { text = "Open", open = "Member", arg = tonumber(id) } } })
	end
	if not any then
		table.insert(items, { type = "text", text = "Nobody yet. Only you can use the panel." })
	end
	return { title = "Team", items = items }
end)

Panel.page("Member", { tab = false }, function(_, userId)
	assert(type(userId) == "number", "a user id")
	local member = Store.memberAsync(userId)
	assert(member, "never in the team")
	local note, tone = describe(member)
	local items: { any } = { { type = "stat", label = "Role", value = note, tone = tone }, { type = "stat", label = "Since", value = Words.date(member.since) } }
	local buttons: { any } = {}
	if member.role then
		if member.frozen then
			table.insert(buttons, { text = "End the pause", kind = "primary", act = "Unfreeze", args = { target = userId }, confirm = `{member.name} can use the panel again.` })
		end
		table.insert(buttons, {
			text = "Change role", kind = "quiet", act = "ChangeMember", args = { target = userId },
			fields = { { name = "role", label = "New role", kind = "choice", options = ROLES }, { name = "days", label = "How long?", kind = "choice", options = ENDS } },
		})
		table.insert(buttons, { text = "Remove from the team", kind = "danger", act = "RemoveMember", args = { target = userId }, confirm = `{member.name} loses the panel in every server.` })
	end
	local open = 0
	for _, done in member.done do
		if not done.undone and done.kind ~= "Kick" then
			open += 1
		end
	end
	if open > 0 then
		table.insert(buttons, {
			text = "Undo what they did", kind = "danger", act = "UndoMember", args = { target = userId },
			fields = { { name = "what", label = "What?", kind = "choice", options = { { "All", "Everything" }, { "Ban", "Bans" }, { "Mute", "Mutes" }, { "Gift", "Gifts" } } } },
			confirm = "Coins that are spent already stay spent. Nobody ends up below zero.",
		})
	end
	table.insert(items, { type = "buttons", buttons = buttons })
	table.insert(items, { type = "stat", label = "Given away today", value = if member.day == os.time() // DAY then `{Words.number(member.coins)} coins, {member.items} items` else "Nothing" })
	table.insert(items, { type = "head", text = "Last 3 days" })
	local shown = 0
	for daysAgo = 0, 2 do
		for _, line in Log.readAsync(daysAgo) do
			if line.by == userId and shown < 40 then
				shown += 1
				table.insert(items, {
					type = "row", text = `{line.action}{if line.targetName then `: {line.targetName}` else ""}`, tone = if line.ok then nil else "bad",
					note = `{Words.ago(line.at)}{if line.reason then `, {Panel.reasonWords(line.reason)}` else ""}{if line.detail then `. {line.detail}` else ""}`,
				})
			end
		end
	end
	if shown == 0 then
		table.insert(items, { type = "text", text = "Did nothing." })
	end
	return { title = member.name, items = items, back = "Team" }
end)

-- Changes a member and the list of all servers. change answers why not, or nil when it is fine.
local function edit(userId: number, change: (any) -> string?): (boolean, string?)
	local problem: string? = nil
	local worked, member = Store.changeMemberAsync(userId, function(old)
		if not old then
			problem = "This person is not in the team"
			return nil
		end
		problem = change(old)
		return if problem then nil else old
	end)
	if not worked then
		return false, BUSY
	elseif problem then
		return false, problem
	elseif not Store.listMemberAsync(userId, member) then
		return true, "Done. Other servers follow a little later"
	end
	return true, nil
end

Panel.action("AddMember", {
	args = { name = Check.string(20), start = Check.oneOf({ "Try", "Moderator", "Admin" }), days = Check.oneOf({ 0, 7, 30, 90 }) },
	run = function(actor, args)
		local id = if #args.name >= 3 then People.findAsync(args.name) else nil
		if not id then
			return false, "Nobody has this username"
		elseif Panel.isOwner(id) then
			return false, "That is you"
		end
		local name, now, already = People.nameAsync(id), os.time(), false
		local worked, member = Store.changeMemberAsync(id, function(old)
			already = PanelRules.roleOf(old, now) ~= nil or (old ~= nil and old.frozen ~= nil and old.role ~= nil)
			if already then
				return nil
			end
			local new = PanelRules.member(if args.start == "Admin" then "Admin" else "Moderator", name, now, if args.days > 0 then now + args.days * DAY else nil, actor.id)
			new.trial = if args.start == "Try" then now + PanelRules.PROBATION else nil
			if old then
				new.done, new.given = old.done, old.given -- what they did before can still be undone
			end
			return new
		end)
		if not worked then
			return false, BUSY
		elseif already then
			return false, `{name} is in the team already`, { about = id }
		end
		Store.listMemberAsync(id, member)
		return true, `{name} is {if member.role == "Admin" then "an Admin" else "a Moderator"} now`, { open = "Member", arg = id, about = id }
	end,
})

Panel.action("ChangeMember", {
	target = true, args = { role = Check.oneOf({ "Moderator", "Admin" }), days = Check.oneOf({ 0, 7, 30, 90 }) },
	run = function(_, args)
		local worked, text = edit(args.target, function(member)
			if not member.role then
				return "This person is not in the team"
			end
			member.role, member.trial, member.ends = args.role, nil, if args.days > 0 then os.time() + args.days * DAY else nil
			return nil
		end)
		return worked, text or `{args.role} now`
	end,
})

Panel.action("RemoveMember", {
	target = true,
	run = function(_, args)
		local worked, text = edit(args.target, function(member)
			member.role, member.frozen, member.trial, member.left = nil, nil, nil, os.time()
			return nil
		end)
		return worked, text or "Not in the team any more", if worked then { open = "Member", arg = args.target } else nil -- where what they did can be undone
	end,
})

Panel.action("Unfreeze", {
	target = true,
	run = function(_, args)
		local worked, text = edit(args.target, function(member)
			member.frozen, member.hour = nil, {}
			return nil
		end)
		return worked, text or "Can use the panel again"
	end,
})

Panel.action("UndoMember", {
	target = true, args = { what = Check.oneOf({ "All", "Ban", "Mute", "Gift" }) },
	run = function(actor, args)
		local member = Store.memberAsync(args.target)
		if not member then
			return false, "This person was never in the team"
		end
		local count, failed, finished = 0, 0, {} :: { [string]: boolean }
		for _, done in member.done do
			local target = done.target
			if target and not done.undone and (args.what == "All" or done.kind == args.what) and done.kind ~= "Kick" then
				local worked = false
				if done.kind == "Gift" then
					worked = GiftBox.takeBackAsync(target, done.id)
				else
					local person = People.readAsync(target)
					if done.kind == "Mute" then
						worked = if person.mutedBy == args.target then PlayersTab.unmuteAsync(actor, target) else true -- somebody else decided since then
					elseif done.kind == "Ban" then
						worked = if person.bannedBy == args.target then PlayersTab.unbanAsync(actor, target) else true
					end
				end
				if worked then
					count += 1
					finished[`{done.kind} {done.id} {target}`] = true
				else
					failed += 1
				end
			end
		end
		Store.changeMemberAsync(args.target, function(now)
			for _, done in if now then now.done else {} do
				if finished[`{done.kind} {done.id} {done.target}`] then
					done.undone = true
				end
			end
			return now
		end)
		return failed == 0, if failed > 0 then `Undone: {count}. Not yet: {failed}. Try again` else `Undone: {count}`
	end,
})

return {}
