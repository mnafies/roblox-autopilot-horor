--!strict
-- The stars on this player's own screen: they turn, and the one that was taken flies into the fist and bursts there. When it
-- bursts is decided by the mark "Hit" in the animation, not by a number here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local kit = script.Parent:WaitForChild("Kit")
local Effects = require(kit.Effects)
local Moves = require(kit.Moves)
local RewardCard = require(script.Parent.RewardCard)
local Settings = require(kit.Settings)

local GOAL, COINS = 5, 25
local FLY = 0.62 -- seconds to the fist; the animation needs a little longer
local CARD = 0.3 -- seconds after the burst, so that the card does not cover it

local player = Players.LocalPlayer
local Stars = {}

type Star = { model: Model, home: CFrame, since: number?, gone: boolean }
local stars: { [string]: Star } = {}

local function fist(): Vector3?
	local arm = player.Character and player.Character:FindFirstChild("Right Arm") :: BasePart?
	return if arm then (arm.CFrame * CFrame.new(0, -1.9, 0)).Position else nil
end

local function take(name: string)
	local star = stars[name]
	if not star or star.gone or star.since then
		return
	end
	local spot = (star.model.Parent :: Instance):FindFirstChild(`{name}Spot`)
	local prompt = spot and spot:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = false
	end
	star.since = os.clock()
	local now = player:GetAttribute("Stars") :: number
	Moves.play("StarCheer", {
		Hit = function()
			star.gone = true
			for _, part in star.model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Transparency = 1
				elseif part:IsA("Light") then
					part.Enabled = false
				end
			end
			Effects.play("Star", fist() or star.home.Position)
			task.delay(CARD, RewardCard.show, { title = if now >= GOAL then "You found them all!" else "You found a star!", now = now, goal = GOAL, coins = COINS })
		end,
	})
end

function Stars.start()
	RewardCard.start()
	task.spawn(function()
		local world = workspace:WaitForChild("KitTestWorld")
		for i = 1, GOAL do
			local model = world:WaitForChild(`Star{i}`) :: Model
			stars[model.Name] = { model = model, home = model:GetPivot(), gone = false }
		end
	end)
	player:GetAttributeChangedSignal("Stars"):Connect(function()
		take(player:GetAttribute("TookStar") :: string)
	end)
	RunService.PreRender:Connect(function()
		local time, calm = os.clock(), Settings.calm()
		for _, star in stars do
			if star.gone then
				continue
			end
			local at = star.home
			if star.since then
				local part, goal = math.min(1, (time - star.since) / FLY), fist()
				if goal then
					at = CFrame.new(at.Position:Lerp(goal, part * part) + Vector3.new(0, math.sin(part * math.pi) * 1.5, 0)) * CFrame.Angles(0, part * 9, 0)
				end
			elseif not calm then
				at *= CFrame.new(0, math.sin(time * 1.6) * 0.18, 0) * CFrame.Angles(0, time * 0.9, 0)
			end
			star.model:PivotTo(at)
		end
	end)
end

return Stars
