--!strict
-- What happens to somebody who is caught. The first time since the last point they are hurt and go on. The next time, somebody
-- alone starts again at the point; in a group they fall, and a friend can help them up while the monster may hear it. Whoever
-- is not helped watches until the next point, and has one small thing to do. When nobody is left, the group starts again.
-- No heart, no revive and no second chance is ever sold.
--
-- The attribute Life of a player: Up, Hurt, Down, Out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(script.Parent.Chapters)
local Interact = require(script.Parent.Parent.Interact)
local MoveCheck = require(script.Parent.Parent.MoveCheck)
local Noise = require(script.Parent.Noise)
local perPlayer = require(script.Parent.Parent.PerPlayer)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)
local Stance = require(script.Parent.Stance)

local HELP = 4 -- seconds to help somebody up
local LONG = 60 -- seconds until somebody who is down is out
local CRAWL = 3 -- studs per second
local LOOK = 2.5 -- seconds between the end and the new start

local Downed = {}
Downed.changed = Signal.new() -- (player, life, before)

local turns: { [Player]: number } = perPlayer()
local ending = false

function Downed.life(player: Player): string
	return (player:GetAttribute("Life") :: string?) or "Up"
end

-- Whether they can still walk, open doors, and be noticed.
function Downed.isUp(player: Player): boolean
	local life = Downed.life(player)
	return life == "Up" or life == "Hurt"
end

-- And whether a monster may notice them: somebody who still reads the first screen is not there yet.
function Downed.inPlay(player: Player): boolean
	return player:GetAttribute("Here") == true and Downed.isUp(player)
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function set(player: Player, life: string)
	local before = Downed.life(player)
	turns[player] = (turns[player] or 0) + 1
	local root = rootOf(player)
	local prompt = root and root:FindFirstChild("KitHelp")
	if prompt then
		prompt:Destroy()
	end
	player:SetAttribute("Life", life)
	if player.Character then
		player.Character:SetAttribute("Life", life) -- for the devices that draw the body
	end
	Stance.limit(player, if life == "Down" then CRAWL elseif life == "Out" then 0 else nil)
	if root then
		root.Anchored = life == "Out"
	end
	if life ~= before then
		Downed.changed:Fire(player, life, before)
	end
end

local function check()
	if ending or #Players:GetPlayers() == 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		if Downed.isUp(player) then
			return
		end
	end
	ending = true
	task.delay(LOOK, function()
		Chapters.retry("nobody is left")
		ending = false
	end)
end

local function fall(player: Player)
	set(player, "Down")
	local root, turn = rootOf(player), turns[player]
	if not root then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText, prompt.ObjectText = "KitHelp", "Help up", player.DisplayName
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = HELP, 7, false
	local helping: { [Player]: boolean } = {}
	prompt.PromptButtonHoldBegan:Connect(function(helper)
		helping[helper] = true
		while helping[helper] and prompt.Parent do
			Noise.make(root.Position, "Help", helper)
			task.wait(1)
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(helper)
		helping[helper] = nil
	end)
	Interact.prompt(prompt, { inSight = false }, function(helper)
		if helper ~= player and Downed.isUp(helper) and Downed.life(player) == "Down" then
			set(player, "Hurt")
		end
	end)
	prompt.Parent = root
	task.delay(LONG, function()
		if turns[player] == turn and Downed.life(player) == "Down" then
			set(player, "Out")
			check()
		end
	end)
	check()
end

-- Somebody was caught. Answers what became of them.
function Downed.hurt(player: Player): string
	local life = Downed.life(player)
	if life == "Up" then
		set(player, "Hurt")
	elseif life == "Hurt" then
		if #Players:GetPlayers() == 1 then
			set(player, "Out")
			check()
		else
			fall(player)
		end
	end
	return Downed.life(player)
end

-- At a point everybody is well again, and whoever was out comes back.
local function heal()
	for _, player in Players:GetPlayers() do
		local was = Downed.life(player)
		set(player, "Up")
		if was == "Out" then
			task.spawn(Chapters.bring, player)
		end
	end
end

function Downed.start()
	Chapters.reached:Connect(heal)
	Chapters.restarted:Connect(function()
		for _, player in Players:GetPlayers() do
			set(player, "Up")
		end
	end)
	local function watch(player: Player)
		set(player, "Up")
		local function follow(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
			if not humanoid or not root then
				return
			end
			MoveCheck.teleport(player, Chapters.spot(table.find(Players:GetPlayers(), player) or 1))
			set(player, if Downed.life(player) == "Out" then "Out" else "Up")
			-- A fall out of the world, or anything else that ends a body.
			humanoid.Died:Connect(function()
				if player.Parent == Players then
					set(player, "Out")
					check()
				end
			end)
		end
		player.CharacterAdded:Connect(follow)
		if player.Character then
			task.spawn(follow, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function()
		task.wait(0.5)
		check()
	end)
end

return Downed
