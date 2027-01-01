--!strict
-- A group in the lobby: who is in it, who leads, who is ready and when it starts. No engine in here, so all of it is tested
-- without Studio. Times are seconds of any one clock.

local StoryRules = require("./StoryRules")

export type Kind = "Friends" | "Open"
export type Group = {
	id: number,
	kind: Kind,
	people: { number }, -- user ids, the one who is here longest first. That one leads.
	picked: number?, -- the chapter the leader chose. Without it, the furthest one of the group.
	gentle: boolean, -- Story Mode, switched on for everybody by the leader
	ready: { [number]: boolean },
	ends: number?, -- it starts by itself then
	moving: boolean,
	failed: boolean, -- the last try to start did not work, so it waits for somebody to press again
}
export type Problem = "Full" | "Moving" | "Gone"

local GroupRules = {}
GroupRules.MOST = 4
GroupRules.READY = 30 -- seconds from the first who is ready to the start
GroupRules.MOVE = 30 -- seconds a move to the story may take, with all its tries

function GroupRules.new(id: number, who: number): Group
	return { id = id, kind = "Friends", people = { who }, picked = nil, gentle = false, ready = {}, ends = nil, moving = false, failed = false }
end

function GroupRules.leader(group: Group): number?
	return group.people[1]
end

-- Gives somebody a seat, or answers why not. Two people who want the last seat: the second one gets "Full".
function GroupRules.join(group: Group?, who: number, most: number?): Problem?
	if not group or #group.people == 0 then
		return "Gone"
	elseif table.find(group.people, who) then
		return nil
	elseif group.moving then
		return "Moving"
	elseif #group.people >= (most or GroupRules.MOST) then
		return "Full"
	end
	table.insert(group.people, who)
	return nil
end

local function forget(group: Group)
	if next(group.ready) == nil then
		group.ends = nil
	end
end

-- Takes somebody out. The next one leads, and whoever was ready still is. Answers whether nobody is left.
function GroupRules.leave(group: Group, who: number): boolean
	local index = table.find(group.people, who)
	if index then
		table.remove(group.people, index)
		group.ready[who] = nil
		forget(group)
	end
	return #group.people == 0
end

function GroupRules.setReady(group: Group, who: number, ready: boolean, now: number)
	if group.moving or not table.find(group.people, who) then
		return
	end
	group.failed = false
	group.ready[who] = if ready then true else nil
	if ready and not group.ends then
		group.ends = now + GroupRules.READY
	end
	forget(group)
end

-- Another chapter or another mode: everybody has to agree again.
function GroupRules.change(group: Group)
	group.ready, group.ends, group.failed = {}, nil, false
end

-- Whether it starts now. After a failed try only a new press starts it.
function GroupRules.due(group: Group, now: number): boolean
	if group.moving or group.failed or #group.people == 0 then
		return false
	end
	local all = true
	for _, who in group.people do
		all = all and group.ready[who] == true
	end
	return all or (group.ends ~= nil and now >= group.ends)
end

-- The group stays as it was, with everybody still ready.
function GroupRules.fail(group: Group)
	group.moving, group.failed, group.ends = false, true, nil
end

-- The chapter this group plays. What the leader picked only counts while somebody in the group has it open.
function GroupRules.chapter(group: Group, stories: { StoryRules.Story }, chapters: { StoryRules.Chapter }): number
	local picked = group.picked
	if picked and chapters[picked] and StoryRules.isOpen(stories, picked) then
		return picked
	end
	return StoryRules.resume(stories, chapters).chapter
end

-- "Find Group": the fullest open group with a free seat. chapterOf answers the chapter of a group, and canPlay whether this
-- player has that one open already, so that nobody is dropped into the middle of a story they do not know.
function GroupRules.find(groups: { Group }, who: number, chapterOf: (Group) -> number, canPlay: (number) -> boolean, most: number?): Group?
	local best: Group? = nil
	for _, group in groups do
		if group.kind == "Open" and not group.moving and #group.people > 0 and #group.people < (most or GroupRules.MOST) and not table.find(group.people, who) and canPlay(chapterOf(group)) then
			if not best or #group.people > #best.people or (#group.people == #best.people and group.id < best.id) then
				best = group
			end
		end
	end
	return best
end

-- After a chapter: who goes on. choices: user id to whether they want to. Whoever said nothing in time goes back.
function GroupRules.goesOn(people: { number }, choices: { [number]: boolean }, over: boolean): { number }?
	local going, open = {}, false
	for _, who in people do
		if choices[who] then
			table.insert(going, who)
		elseif choices[who] == nil then
			open = true
		end
	end
	return if open and not over then nil else going
end

-- Whether somebody who was not expected may stay in a story server.
function GroupRules.mayStay(kind: Kind, here: number, isFriend: boolean, expected: boolean, most: number?): boolean
	return expected or (here <= (most or GroupRules.MOST) and (kind == "Open" or isFriend))
end

return GroupRules
