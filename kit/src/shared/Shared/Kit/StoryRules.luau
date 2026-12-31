--!strict
-- What a player has of the story: which chapters are open, the furthest place, secrets and endings. Numbers and tables only.
-- It belongs to each player. A group may play a chapter that one of them has open, and nothing further is ever overwritten.

-- points in the order they are reached; the first is the beginning. goals: what to do now, by point.
export type Chapter = { name: string, points: { string }, goals: { [string]: string }? }
export type Place = { chapter: number, point: string }
export type Story = { open: { [string]: boolean }, at: Place?, secrets: { [string]: boolean }, endings: { [string]: boolean } }

local StoryRules = {}

function StoryRules.new(): Story
	return { open = { ["1"] = true }, at = nil, secrets = {}, endings = {} }
end

-- How far a place is, for comparing two of them. 0 is a place the game no longer has.
function StoryRules.far(chapters: { Chapter }, place: Place?): number
	local chapter = place and chapters[place.chapter]
	local index = chapter and table.find(chapter.points, (place :: Place).point)
	return if index then (place :: Place).chapter * 1000 + index else 0
end

-- Remembers a place, but only when it is further than the one that was there. Answers whether it was.
function StoryRules.reach(story: Story, chapters: { Chapter }, place: Place): boolean
	if StoryRules.far(chapters, place) <= StoryRules.far(chapters, story.at) then
		return false
	end
	story.at = { chapter = place.chapter, point = place.point }
	story.open[tostring(place.chapter)] = true
	return true
end

-- Whoever finishes a chapter owns it, also when a friend had it open and they did not, and the next one opens.
function StoryRules.finish(story: Story, chapters: { Chapter }, chapter: number)
	story.open[tostring(chapter)] = true
	local after = chapters[chapter + 1]
	if after then
		story.open[tostring(chapter + 1)] = true
		StoryRules.reach(story, chapters, { chapter = chapter + 1, point = after.points[1] })
	end
end

function StoryRules.isOpen(stories: { Story }, chapter: number): boolean
	for _, story in stories do
		if story.open[tostring(chapter)] then
			return true
		end
	end
	return false
end

-- Where this group goes on. wanted: the chapter somebody picked. A place inside it only counts for whoever has it, and a
-- chapter that nobody has open is answered with the furthest one instead.
function StoryRules.resume(stories: { Story }, chapters: { Chapter }, wanted: number?): Place
	local best: Place = { chapter = 1, point = chapters[1].points[1] }
	for _, story in stories do
		if story.at and StoryRules.far(chapters, story.at) > StoryRules.far(chapters, best) then
			best = story.at
		end
	end
	if wanted and chapters[wanted] and wanted ~= best.chapter and StoryRules.isOpen(stories, wanted) then
		return { chapter = wanted, point = chapters[wanted].points[1] }
	end
	return { chapter = best.chapter, point = best.point }
end

-- How many have to be there before the next part opens: more than half, and one when somebody is alone.
function StoryRules.most(players: number): number
	return players // 2 + 1
end

return StoryRules
