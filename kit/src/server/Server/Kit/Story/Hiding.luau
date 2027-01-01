--!strict
-- Closets, beds, dark corners: a part or model with the tag KitHide. Inside, the monster does not see you, unless it saw you
-- get in, or this spot was used too often. Then it looks, and you have a moment to get out. Hiding is never the only answer:
-- the director sends the monster away before it gets dull.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interact = require(script.Parent.Parent.Interact)
local MoveCheck = require(script.Parent.Parent.MoveCheck)
local Noise = require(script.Parent.Noise)
local perPlayer = require(script.Parent.Parent.PerPlayer)
local Remotes = require(script.Parent.Parent.Remotes)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local OFTEN, FORGET = 3, 150 -- uses of one spot, within so many seconds, that make it a known one

type Stay = { spot: Instance, since: number, back: CFrame, known: boolean }
local stays: { [Player]: Stay } = perPlayer()
local uses: { [Instance]: { number } } = {}
local eyes: { (Player) -> boolean } = {}

local Hiding = {}
Hiding.changed = Signal.new() -- (player, spot or nil)

-- A monster says here whether it saw this player a moment ago.
function Hiding.watch(sawJustNow: (Player) -> boolean)
	table.insert(eyes, sawJustNow)
end

function Hiding.spotOf(player: Player): Instance?
	return stays[player] and stays[player].spot
end

function Hiding.seconds(player: Player): number
	return if stays[player] then os.clock() - stays[player].since else 0
end

-- Whether the monster has a reason to look into the spot where this player is.
function Hiding.isKnown(player: Player): boolean
	return stays[player] ~= nil and stays[player].known
end

-- Where they stood when they got in: a monster that knows goes there, because nobody can walk into a closet.
function Hiding.front(player: Player): Vector3?
	return stays[player] and stays[player].back.Position
end

local function placeOf(spot: Instance): CFrame
	local inside = spot:FindFirstChild("Inside")
	if inside and inside:IsA("Attachment") then
		return inside.WorldCFrame
	end
	return if spot:IsA("PVInstance") then spot:GetPivot() else CFrame.identity
end

function Hiding.leave(player: Player)
	local stay = stays[player]
	if not stay then
		return
	end
	stays[player] = nil
	player:SetAttribute("Hidden", nil)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
		MoveCheck.teleport(player, stay.back)
		Noise.make(stay.back.Position, "Hiding", player)
	end
	Hiding.changed:Fire(player, nil)
end

local function enter(player: Player, spot: Instance)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or stays[player] or player:GetAttribute("Life") == "Down" or player:GetAttribute("Life") == "Out" then
		return
	end
	for _, stay in stays do
		if stay.spot == spot then
			return -- one at a time
		end
	end
	local now, before = os.clock(), {}
	for _, at in uses[spot] or {} do
		if now - at < FORGET then
			table.insert(before, at)
		end
	end
	table.insert(before, now)
	uses[spot] = before
	local known = #before >= OFTEN
	for _, saw in eyes do
		known = known or saw(player)
	end
	stays[player] = { spot = spot, since = now, back = root.CFrame, known = known }
	Noise.make(root.Position, "Hiding", player)
	player:SetAttribute("Hidden", spot.Name)
	MoveCheck.teleport(player, placeOf(spot))
	root.Anchored = true
	Hiding.changed:Fire(player, spot)
end

function Hiding.start()
	Remotes.on("LeaveHiding", { rate = 2, burst = 4, args = {} }, Hiding.leave)
	local function follow(spot: Instance)
		local prompt = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
		if not prompt then
			local new = Instance.new("ProximityPrompt")
			new.ActionText, new.ObjectText, new.HoldDuration, new.MaxActivationDistance, new.RequiresLineOfSight = "Hide", "", 0.25, 7, false
			new.Parent = if spot:IsA("Model") then spot.PrimaryPart or spot:FindFirstChildWhichIsA("BasePart", true) else spot
			prompt = new
		end
		Interact.prompt(prompt :: ProximityPrompt, {}, function(player)
			enter(player, spot)
		end)
	end
	CollectionService:GetInstanceAddedSignal("KitHide"):Connect(follow)
	for _, spot in CollectionService:GetTagged("KitHide") do
		follow(spot)
	end
	Players.PlayerRemoving:Connect(function(player)
		stays[player] = nil
	end)
	-- Whoever is somewhere else by now, because of a new start, a gate or a new body, does not hide any more.
	task.spawn(function()
		while true do
			task.wait(0.25)
			for player, stay in table.clone(stays) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not root or not stay.spot:IsDescendantOf(workspace) or (root.Position - placeOf(stay.spot).Position).Magnitude > 6 then
					stays[player] = nil
					player:SetAttribute("Hidden", nil)
					if root and player:GetAttribute("Life") ~= "Out" then
						root.Anchored = false
					end
					Hiding.changed:Fire(player, nil)
				end
			end
		end
	end)
end

return Hiding
