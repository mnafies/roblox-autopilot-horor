--!strict
-- Low, Medium and High. It changes only what this game made itself, never the graphics setting of Roblox.
-- What helps to play stays the same in all three: paths, dangers, goals, how far you see, and what someone bought.
--
-- How a map takes part:
--   tag KitDecor on parts or models without collision, attribute Detail: 1 always there, 2 from Medium, 3 only on High
--   tag KitGlow on lights, and KitParticles on emitters that belong to the place

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Settings = require("./Settings")
local Signal = require(game:GetService("ReplicatedStorage").Shared.Kit.Signal)

local LEVEL = { Low = 1, Medium = 2, High = 3 }
local PARTICLES = { 0.35, 0.7, 1 }
local OTHERS = { 0.25, 0.6, 1 } -- effects of other players
local GLOW = { 0, 0.5, 1 }
local SLOW, SLOW_FOR = 32, 12 -- frames per second, seconds

local Graphics = {}
Graphics.slow = Signal.new() -- once, when the game keeps running badly
Graphics.fps = 60

-- What fits this device best. The player can always choose something else.
function Graphics.recommended(): string
	if Settings.device == "Phone" then
		return if GuiService.ViewportDisplaySize == Enum.DisplaySize.Small then "Low" else "Medium"
	end
	return if Settings.device == "Console" then "High" else "Medium"
end

function Graphics.quality(): string
	local chosen = Settings.get("Quality")
	return if chosen == "" then Graphics.recommended() else chosen
end

function Graphics.level(): number
	return LEVEL[Graphics.quality()]
end

-- The part of the particles to show, for an effect of this player or of somebody else.
function Graphics.amount(mine: boolean): number
	return (if mine then PARTICLES else OTHERS)[Graphics.level()]
end

local shadowsWanted = Lighting.GlobalShadows

-- How this thing was made. Written on the thing itself: it goes away with it, and a copy that streams in again starts fresh.
local function original(item: Instance, property: string): any
	local name = `Kit{property}`
	local value = item:GetAttribute(name)
	if value == nil then
		value = (item :: any)[property]
		item:SetAttribute(name, value)
	end
	return value
end

local function decor(item: Instance)
	local level = Graphics.level()
	local shown: boolean = level >= ((item:GetAttribute("Detail") :: number?) or 2)
	local list = item:GetDescendants()
	table.insert(list, item)
	for _, part in list do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if shown then 0 else 1
			part.CastShadow = original(part, "CastShadow") == true and shown and level == 3
		elseif part:IsA("Decal") then
			part.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function glow(item: Instance)
	if item:IsA("Light") then
		item.Brightness = original(item, "Brightness") * GLOW[Graphics.level()]
	end
end

local function particles(item: Instance)
	if item:IsA("ParticleEmitter") then
		item.Rate = original(item, "Rate") * PARTICLES[Graphics.level()]
	end
end

local function post(item: Instance)
	local part = GLOW[Graphics.level()]
	if item:IsA("BloomEffect") or item:IsA("SunRaysEffect") then
		(item :: any).Intensity = original(item, "Intensity") * part
	elseif item:IsA("DepthOfFieldEffect") then
		item.FarIntensity = original(item, "FarIntensity") * part
	end
end

local TAGS: { [string]: (Instance) -> () } = { KitDecor = decor, KitGlow = glow, KitParticles = particles }

-- Low has no real shadows. A soft round one keeps characters on the ground, and shows where a jump will land.
local blobs: { [Model]: Part } = {}
local function blobShadows()
	local low = Graphics.level() == 1 and shadowsWanted
	local seen = {}
	if low then
		local camera = workspace.CurrentCamera
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if character and root and camera and (root.Position - camera.CFrame.Position).Magnitude < 120 then
				local params = RaycastParams.new()
				params.FilterDescendantsInstances = { character }
				params.RespectCanCollide = true
				local hit = workspace:Raycast(root.Position, Vector3.new(0, -24, 0), params)
				if hit then
					local blob = blobs[character]
					if not blob then
						blob = Instance.new("Part")
						blob.Name = "BlobShadow"
						blob.Shape = Enum.PartType.Cylinder
						blob.Anchored, blob.CanCollide, blob.CanQuery, blob.CanTouch, blob.CastShadow = true, false, false, false, false
						blob.Material = Enum.Material.SmoothPlastic
						blob.Color = Color3.new()
						blob.Parent = camera
						blobs[character] = blob
					end
					seen[character] = true
					local high = hit.Distance - 3
					local size = math.max(1.5, 4 - high * 0.12)
					blob.Transparency = math.clamp(0.62 + high * 0.02, 0.62, 0.92)
					blob.Size = Vector3.new(0.06, size, size)
					blob.CFrame = CFrame.lookAlong(hit.Position, hit.Normal) * CFrame.Angles(0, math.pi / 2, 0)
				end
			end
		end
	end
	for character, blob in blobs do
		if not seen[character] then
			blob:Destroy()
			blobs[character] = nil
		end
	end
end

local function apply()
	Lighting.GlobalShadows = shadowsWanted and Graphics.level() > 1
	for tag, change in TAGS do
		for _, item in CollectionService:GetTagged(tag) do
			change(item)
		end
	end
	for _, item in Lighting:GetChildren() do
		post(item)
	end
end

-- Starts looking at the frame rate. Call it when the world is open: loading is always slow.
function Graphics.watch()
	local slowFor, told = 0, false
	local frames, since = 0, 0
	RunService.PreRender:Connect(function(dt)
		frames += 1
		since += dt
		if since >= 1 then
			Graphics.fps = frames / since
			slowFor = if Graphics.fps < SLOW then slowFor + since else 0
			frames, since = 0, 0
			if slowFor >= SLOW_FOR and not told and Graphics.level() > 1 then
				told = true
				Graphics.slow:Fire()
			end
		end
	end)
end

function Graphics.start()
	Settings.use({ "Quality" }, apply)
	for tag, change in TAGS do
		CollectionService:GetInstanceAddedSignal(tag):Connect(change)
	end
	Lighting.ChildAdded:Connect(post)
	RunService.PreRender:Connect(blobShadows)
end

return Graphics
