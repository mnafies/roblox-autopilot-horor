--!strict
-- Walking, running and staying low. The device says what the player wants; the speed is decided here, so the movement check
-- and the monster both know it. Nobody runs forever: that would make every chase a matter of holding one button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local perPlayer = require(script.Parent.Parent.PerPlayer)
local Remotes = require(script.Parent.Parent.Remotes)

local Stance = {}

-- Studs per second. A monster that hunts is a little faster than walking and slower than running.
Stance.SPEED = { Low = 5, Walk = 10, Run = 17 }
Stance.BREATH = { run = 1 / 9, rest = 1 / 7, again = 0.3 } -- per second; from "again" on somebody out of breath can run

local EVERY = 0.2

local FOLD: { [string]: number } = { Low = 0.9, Down = 1.9, Out = 1.9 } -- studs the body sinks

type State = { want: string, breath: number, tired: boolean, limit: number? }
local states: { [Player]: State } = perPlayer()

local function stateOf(player: Player): State
	local state: State? = states[player]
	if state then
		return state
	end
	local new: State = { want = "Walk", breath = 1, tired = false, limit = nil }
	states[player] = new
	return new
end

local function apply(player: Player)
	local state, character = stateOf(player), player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local now = if state.want == "Run" and state.tired then "Walk" else state.want
	humanoid.WalkSpeed = math.min(state.limit or math.huge, Stance.SPEED[now])
	humanoid.JumpHeight = if state.limit or now == "Low" then 0 else 4
	-- The body really gets lower, so low cover hides it and the monster's eyes meet what a player sees.
	local tall = character:GetAttribute("Tall") :: number?
	if not tall then
		tall = humanoid.HipHeight
		character:SetAttribute("Tall", tall)
	end
	local life = player:GetAttribute("Life") :: string?
	humanoid.HipHeight = math.max(0.1, (tall :: number) - (FOLD[life or ""] or FOLD[now] or 0))
	if character:GetAttribute("Stance") ~= now then
		character:SetAttribute("Stance", now)
	end
end

function Stance.of(player: Player): string
	local character = player.Character
	return (character and character:GetAttribute("Stance") :: string?) or "Walk"
end

-- Nobody goes faster than this until it is nil again: for somebody who crawls, or a scene.
function Stance.limit(player: Player, speed: number?)
	stateOf(player).limit = speed
	apply(player)
end

function Stance.start()
	Remotes.on("Stance", { rate = 6, burst = 12, args = { Check.oneOf({ "Low", "Walk", "Run" }) } }, function(player, want)
		stateOf(player).want = want
		apply(player)
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			stateOf(player).want, stateOf(player).breath, stateOf(player).tired = "Walk", 1, false
			apply(player)
		end)
		apply(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	task.spawn(function()
		while true do
			local dt = task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				local state = stateOf(player)
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local v = if root then root.AssemblyLinearVelocity else Vector3.zero
				local running = state.want == "Run" and not state.tired and Vector3.new(v.X, 0, v.Z).Magnitude > Stance.SPEED.Walk
				state.breath = math.clamp(state.breath + dt * (if running then -Stance.BREATH.run else Stance.BREATH.rest), 0, 1)
				local tired = state.breath <= 0 or (state.tired and state.breath < Stance.BREATH.again)
				if tired ~= state.tired then
					state.tired = tired
					apply(player)
				end
				local shown = math.round(state.breath * 20) / 20
				if player:GetAttribute("Breath") ~= shown then
					player:SetAttribute("Breath", shown)
				end
			end
		end
	end)
end

return Stance
