--!strict
-- Where the group is in the story, and the points it comes back to. Progress is saved for each player apart (StoryRules).
--
-- A point is a part with the tag KitPoint and an attribute Point, a name in GameConfig.story. Walking into it saves. The group
-- starts again there: put it where nothing is going on, before a chase and never in one. An attribute Quiet = true means the
-- game calls Chapters.reach itself.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Interact = require(script.Parent.Parent.Interact)
local MoveCheck = require(script.Parent.Parent.MoveCheck)
local PlayerData = require(script.Parent.Parent.PlayerData)
local Safe = require(script.Parent.Safe)
local Show = require(script.Parent.Parent.Show)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local StoryRules = require(ReplicatedStorage.Shared.Kit.StoryRules)
local Supplies = require(script.Parent.Supplies)
local Travel = require(script.Parent.Parent.Travel)

local SAVE_WAIT = 20 -- seconds a group waits for the saves of its members

local Chapters = {}
Chapters.place = { chapter = 1, point = "" } :: StoryRules.Place
Chapters.tries = 0 -- since the last point
Chapters.reached = Signal.new() -- (place)
Chapters.restarted = Signal.new() -- (place, tries)
Chapters.finished = Signal.new() -- (chapter)
Chapters.log = {} :: { string } -- for tests

local list = Config.story.chapters
local dangers: { () -> boolean } = {}
local waiting: { point: string, player: Player }? = nil
local starting = false

local function note(text: string)
	table.insert(Chapters.log, `{math.round(os.clock())} {text}`)
	if #Chapters.log > 100 then
		table.remove(Chapters.log, 1)
	end
end

-- Something that makes this a bad moment to save, like a chase. Asked again until it is over.
function Chapters.notWhile(isDangerous: () -> boolean)
	table.insert(dangers, isDangerous)
end

local function dangerous(): boolean
	for _, isDangerous in dangers do
		if isDangerous() then
			return true
		end
	end
	return false
end

local function stories(): { StoryRules.Story }
	local all = {}
	for _, player in Players:GetPlayers() do
		local data = PlayerData.get(player)
		if data then
			table.insert(all, data.story)
		end
	end
	return all
end

local function partOf(point: string): BasePart?
	for _, part in CollectionService:GetTagged("KitPoint") do
		if part:IsA("BasePart") and part:GetAttribute("Point") == point then
			return part
		end
	end
	return nil
end

-- A free place at the point for the nth player, next to each other and looking the way the part looks.
function Chapters.spot(index: number): CFrame
	local part = partOf(Chapters.place.point)
	if not part then
		return CFrame.new(0, 5, 0)
	end
	return part.CFrame * CFrame.new((index - 1) % 2 * 4 - 2, 3.2 - part.Size.Y / 2, (index - 1) // 2 * 4 - 2)
end

-- Behind a closed screen. Somebody who is still loading has one already.
function Chapters.bring(player: Player)
	local target = Chapters.spot(table.find(Players:GetPlayers(), player) or 1)
	if player:GetAttribute("Ready") then
		Travel.goAsync(player, target)
	else
		MoveCheck.teleport(player, target)
	end
end

-- One line for somebody who comes in later: what is going on.
local function recap(player: Player)
	local chapter = list[Chapters.place.chapter]
	Show.send(player, "Chapter", { name = chapter and chapter.name, number = Chapters.place.chapter, goal = chapter and chapter.goals and chapter.goals[Chapters.place.point], late = true })
end

-- Opens the story for the players who are here. wanted: a chapter that one of them has open.
function Chapters.begin(wanted: number?)
	local since = os.clock()
	while #stories() < #Players:GetPlayers() and os.clock() - since < SAVE_WAIT do
		task.wait(0.2)
	end
	Chapters.place, Chapters.tries, waiting = StoryRules.resume(stories(), list, wanted), 0, nil
	note(`begin {Chapters.place.chapter} {Chapters.place.point}`)
	Supplies.keep()
	local chapter = list[Chapters.place.chapter]
	Show.send(nil, "Chapter", { name = chapter.name, number = Chapters.place.chapter, goal = chapter.goals and chapter.goals[Chapters.place.point] })
	Chapters.reached:Fire(Chapters.place)
	for _, player in Players:GetPlayers() do
		task.spawn(Chapters.bring, player)
	end
end

-- Saves a point for everybody who is here. Answers false while it has to wait, or when the point is behind them.
function Chapters.reach(point: string, player: Player?): boolean
	local place: StoryRules.Place = { chapter = Chapters.place.chapter, point = point }
	if StoryRules.far(list, place) <= StoryRules.far(list, Chapters.place) then
		return false
	end
	if dangerous() then
		if not waiting then
			note(`{point} waits: there is danger`)
		end
		waiting = if player then { point = point, player = player } else nil
		return false
	end
	waiting = nil
	Chapters.place, Chapters.tries = place, 0
	note(`reach {point}`)
	Supplies.keep()
	for _, other in Players:GetPlayers() do
		PlayerData.change(other, function(data)
			StoryRules.reach(data.story, list, place)
		end)
		PlayerData.save(other)
	end
	local chapter = list[place.chapter]
	Show.send(nil, "Saved", { goal = chapter.goals and chapter.goals[point] })
	Chapters.reached:Fire(place)
	return true
end

-- Everybody who is here has this chapter now, also when it was a friend who had it open.
function Chapters.finish()
	local chapter = Chapters.place.chapter
	note(`finish {chapter}`)
	for _, player in Players:GetPlayers() do
		PlayerData.change(player, function(data)
			StoryRules.finish(data.story, list, chapter)
		end)
		PlayerData.save(player)
	end
	Chapters.finished:Fire(chapter)
	if list[chapter + 1] then
		Chapters.place, Chapters.tries = { chapter = chapter + 1, point = list[chapter + 1].points[1] }, 0
	end
end

-- Everybody lost. Back to the last point, with what they had there. What was solved stays solved.
function Chapters.retry(why: string)
	if starting then
		return
	end
	starting = true
	waiting = nil
	Chapters.tries += 1
	note(`retry {Chapters.place.point}: {why}`)
	Chapters.restarted:Fire(Chapters.place, Chapters.tries)
	for _, player in Players:GetPlayers() do
		Supplies.restore(player)
		task.spawn(Chapters.bring, player)
	end
	task.delay(1, function()
		starting = false
	end)
end

function Chapters.secret(player: Player, name: string)
	PlayerData.change(player, function(data)
		data.story.secrets[name] = true
	end)
end

function Chapters.ending(name: string)
	for _, player in Players:GetPlayers() do
		PlayerData.change(player, function(data)
			data.story.endings[name] = true
		end)
		PlayerData.save(player)
	end
end

-- A way on that needs most of the group. The rest gets some time, which everybody sees, and is then brought along.
-- part: the place to come together, without collision.
function Chapters.gate(part: BasePart, seconds: number, open: () -> ())
	local ends: number? = nil
	task.spawn(function()
		while part:IsDescendantOf(workspace) do
			task.wait(0.4)
			local here, able, away = 0, 0, {}
			for _, player in Players:GetPlayers() do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and player:GetAttribute("Life") ~= "Out" then
					able += 1
					if Safe.inside(part, root.Position, 2) then
						here += 1
					else
						table.insert(away, player)
					end
				end
			end
			if here > 0 and here == able and not dangerous() then
				break
			elseif able > 0 and here >= StoryRules.most(able) then
				if not ends then
					ends = workspace:GetServerTimeNow() + seconds
					workspace:SetAttribute("KitGate", ends)
				elseif workspace:GetServerTimeNow() >= (ends :: number) and not dangerous() then
					for _, player in away do
						task.spawn(Travel.goAsync, player, part.CFrame + Vector3.new(0, 3 - part.Size.Y / 2, 0))
					end
					break
				end
			elseif ends then
				ends = nil
				workspace:SetAttribute("KitGate", nil)
			end
		end
		workspace:SetAttribute("KitGate", nil)
		note("gate opens")
		open()
	end)
end

function Chapters.start()
	assert(#list > 0, "GameConfig.story.chapters is empty")
	Chapters.place = { chapter = 1, point = list[1].points[1] }
	local function follow(part: Instance)
		if part:IsA("BasePart") then
			part.CanCollide = false
			if not part:GetAttribute("Quiet") then
				Interact.touch(part, { reach = 6, wait = 1 }, function(player)
					Chapters.reach(part:GetAttribute("Point") :: string, player)
				end)
			end
		end
	end
	CollectionService:GetInstanceAddedSignal("KitPoint"):Connect(follow)
	for _, part in CollectionService:GetTagged("KitPoint") do
		follow(part)
	end
	-- Whoever ran into a point during a chase gets it when the chase is over, if they are still around.
	task.spawn(function()
		while true do
			task.wait(0.5)
			local want = waiting
			if want and not dangerous() then
				waiting = nil
				local part = partOf(want.point)
				local root = want.player.Character and want.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if part and root and (root.Position - part.Position).Magnitude < 40 and want.player:GetAttribute("Life") ~= "Out" then
					Chapters.reach(want.point, want.player)
				end
			end
		end
	end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAppearanceLoaded:Wait()
		recap(player)
	end)
end

return Chapters
