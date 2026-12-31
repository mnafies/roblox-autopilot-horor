--!strict
-- Plays an uploaded animation of Ids.animations on the player's own character, and calls the game at the marks in it, so that
-- the effect and the sound fall on the frame that hits. Everybody else sees it too: Roblox sends it on. Every mark is called
-- once, also when the animation is stopped early or is not there yet: a reward never waits for a movement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ids = require(ReplicatedStorage.Shared.Ids)

local STILL = 0.25 -- seconds before walking away ends it
local LATE = 1.5 -- seconds an animation may take to load before the marks go without it

local Moves = {}
Moves.log = {} :: { { name: string, at: number } } -- the marks of the last movement and when they came; for tests

-- An older game has no animations in its Ids.
local ids: { [string]: string } = (Ids :: any).animations or {}
local body: Animator? = nil
local tracks: { [string]: AnimationTrack } = {}
local stopNow: (() -> ())? = nil

local function trackFor(name: string): (AnimationTrack?, Humanoid?)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local id = ids[name]
	if not id or not humanoid or not animator or humanoid.Health <= 0 then
		return nil, nil
	end
	if animator ~= body then -- a new character
		body, tracks = animator, {}
	end
	if not tracks[name] then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		tracks[name] = animator:LoadAnimation(animation)
	end
	return tracks[name], humanoid
end

-- marks: what to do at each mark, by its name.
function Moves.play(name: string, marks: { [string]: () -> () }?): AnimationTrack?
	local before = stopNow
	if before then
		before()
	end
	local waiting: { [string]: (() -> ())? } = table.clone(marks or {}) :: any
	local since = os.clock()
	Moves.log = {}
	local function reach(mark: string)
		local run = waiting[mark]
		waiting[mark] = nil
		if run then
			table.insert(Moves.log, { name = mark, at = os.clock() - since })
			task.spawn(run)
		end
	end
	local function rest()
		for mark in table.clone(waiting) do
			reach(mark)
		end
	end
	local track, humanoid = trackFor(name)
	if not track or not humanoid then
		rest()
		return nil
	end
	local connections: { RBXScriptConnection } = {}
	local function over()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		stopNow = nil
		if track.IsPlaying then
			track:Stop(0.15)
		end
		rest()
	end
	stopNow = over
	for mark in waiting do
		table.insert(connections, track:GetMarkerReachedSignal(mark):Connect(function()
			reach(mark)
		end))
	end
	table.insert(connections, track.Stopped:Connect(over))
	table.insert(connections, RunService.Heartbeat:Connect(function()
		local time = os.clock() - since
		if time > STILL and humanoid.MoveDirection.Magnitude > 0.1 or time > LATE and track.Length == 0 then
			over()
		end
	end))
	track:Play(0.1)
	return track
end

-- What the loading screen gets ready.
function Moves.list(): { Animation }
	local list = {}
	for _, id in ids do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		table.insert(list, animation)
	end
	return list
end

return Moves
