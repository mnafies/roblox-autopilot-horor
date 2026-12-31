--!strict
-- For everything a player touches, opens or picks up. A device can press a button from the other side of the map, press one
-- that is switched off, or pretend to touch something. So the server looks at the distance, the player, and the clock.

local Players = game:GetService("Players")

local MoveCheck = require(script.Parent.MoveCheck)
local MoveRules = require(script.Parent.MoveRules)
local perPlayer = require(script.Parent.PerPlayer)
local Suspicion = require(script.Parent.Suspicion)

local Interact = {}

type Options = { reach: number?, wait: number?, inSight: boolean?, exact: boolean? }

local BESIDE = 4 -- studs between the middle of a character and something it brushes past
local WAIT = 0.3 -- seconds between two uses by one player
local EARLY = 1 -- seconds a touch waits for the movement it belongs to
local early: { [Player]: { [Instance]: boolean? } } = perPlayer() -- touches that wait
local lastUse: { [Player]: { [any]: number? } } = perPlayer() -- until when each thing has to wait

local function placeOf(thing: Instance): BasePart | Attachment | nil
	if thing:IsA("BasePart") or thing:IsA("Attachment") then
		return thing
	elseif thing:IsA("Model") then
		return thing.PrimaryPart or thing:FindFirstChildWhichIsA("BasePart", true)
	end
	return thing:FindFirstAncestorWhichIsA("BasePart") or thing:FindFirstAncestorWhichIsA("Attachment")
end

-- Whether this player can really reach this thing now. Says nothing about whether they may have it.
function Interact.canReach(player: Player, thing: Instance, options: Options?): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local place = placeOf(thing)
	if not root or not humanoid or humanoid.Health <= 0 or not place or not place:IsDescendantOf(workspace) then
		return false
	end
	if not MoveCheck.isTrusted(player) then
		return false
	end
	local at = if place:IsA("Attachment") then place.WorldPosition else place:GetClosestPointOnSurface(root.Position)
	local distance = (at - root.Position).Magnitude
	local allowed = (options and options.reach) or 8
	if not (options and options.exact) then
		allowed = MoveRules.reach(allowed, humanoid.WalkSpeed, player:GetNetworkPing())
	end
	if distance > allowed and options and options.exact and place:IsA("BasePart") and MoveCheck.passed(player, place, BESIDE) then
		return true
	end
	if distance > allowed then
		-- A little too far is a slow connection. Much too far is not. Once a second, because one touch arrives for every limb.
		if distance > allowed * 2 and Interact.notTooSoon(player, "FromAfar", 1) then
			Suspicion.add(player, "FromAfar", 1, `{thing.Name} at {math.round(distance)} studs`)
		end
		return false
	end
	if options and options.inSight then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { character :: Instance, thing, place }
		params.RespectCanCollide = true
		return workspace:Raycast(root.Position, at - root.Position, params) == nil
	end
	return true
end

-- Whether enough time went by since this player last used this. Counts as a use when it says yes.
function Interact.notTooSoon(player: Player, key: any, seconds: number): boolean
	local mine = lastUse[player]
	if not mine then
		mine = {}
		lastUse[player] = mine
	end
	local now = os.clock()
	if now < (mine[key] or 0) then
		return false
	end
	if mine[key] == nil then -- a new thing: forget the ones that no longer wait
		for old, ends in mine do
			if (ends :: number) <= now then
				mine[old] = nil
			end
		end
	end
	mine[key] = now + seconds
	return true
end

local function use(player: Player, thing: Instance, options: Options, handler: (Player) -> ())
	if Interact.canReach(player, thing, options) and Interact.notTooSoon(player, thing, options.wait or WAIT) then
		MoveCheck.whenSure(player, function()
			if thing:IsDescendantOf(workspace) then
				handler(player)
			end
		end)
	end
end

-- A ProximityPrompt. Use this instead of prompt.Triggered.
function Interact.prompt(prompt: ProximityPrompt, options: Options, handler: (Player) -> ())
	local rules = table.clone(options)
	rules.reach = options.reach or prompt.MaxActivationDistance
	rules.inSight = if options.inSight == nil then prompt.RequiresLineOfSight else options.inSight
	prompt.Triggered:Connect(function(player)
		if prompt.Enabled and prompt.Parent then
			use(player, prompt.Parent, rules, handler)
		end
	end)
end

function Interact.click(detector: ClickDetector, options: Options, handler: (Player) -> ())
	local rules = table.clone(options)
	rules.reach = options.reach or detector.MaxActivationDistance
	detector.MouseClick:Connect(function(player)
		if detector.Parent then
			use(player, detector.Parent, rules, handler)
		end
	end)
end

-- Something to walk into: a coin, a goal. The part should be anchored. Touches arrive together with the movement, so a slow
-- connection needs no extra reach here (measured: at most 6 studs with a ping of 700 ms). After a hole in the connection the
-- touch can be first, so one from close by is looked at again for a moment. The player still has to get there.
function Interact.touch(part: BasePart, options: Options, handler: (Player) -> ())
	local rules = table.clone(options)
	rules.exact = true
	part.Touched:Connect(function(other)
		local character = other:FindFirstAncestorWhichIsA("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or not part.CanTouch then
			return
		elseif Interact.canReach(player, part, rules) then
			use(player, part, rules, handler)
			return
		end
		local mine: { [Instance]: boolean? }, root = early[player] or {}, (character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
		if mine[part] or not root or (part:GetClosestPointOnSurface(root.Position) - root.Position).Magnitude > (rules.reach or 8) * 2 then
			return
		end
		mine[part], early[player] = true, mine
		local since = os.clock()
		repeat
			task.wait(0.1)
			local there = part.CanTouch and Interact.canReach(player, part, rules)
			if there then
				use(player, part, rules, handler)
			end
		until there or os.clock() - since > EARLY
		mine[part] = nil
	end)
end

return Interact
