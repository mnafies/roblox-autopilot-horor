--!strict
-- Plays the effects of GameConfig.effects: particles, a drawn burst, sound, a small shake and a buzz together. Emitters are used again
-- instead of made anew. The big moments stay big on Low; there are only fewer particles around them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require("./Audio")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Graphics = require("./Graphics")
local Ids = require(ReplicatedStorage.Shared.Ids)
local Settings = require("./Settings")
local Ui = require("./Ui")

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local COPIES = 4 -- of one effect at the same time
local LEAST = { small = 0, medium = 0.4, big = 0.7 } -- the part that always stays

local Effects = {}
Effects.last = { name = "", count = 0 } -- for tests

type Spot = { dust: ParticleEmitter, sheet: ParticleEmitter? }
type Pool = { next: number, list: { Spot } }
local pools: { [string]: Pool } = {}
local holder: Part? = nil
local shake = 0
local buzz: HapticEffect? = nil

local function colors(list: { Color3 }): ColorSequence
	if #list == 1 then
		return ColorSequence.new(list[1])
	end
	local keys = {}
	for i, color in list do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#list - 1), color))
	end
	return ColorSequence.new(keys)
end

-- One drawn burst: all pictures of a sheet, once, over its life. It stands still, faces the camera and stays behind the character,
-- so the player is never hidden by it. Without extra light the colour stays the one of the theme, also before a bright sky.
local function sheetFor(def: Config.Effect, spot: Instance): ParticleEmitter?
	local sheet = def.sheet
	local image = sheet and Ids.images[sheet.image]
	if not sheet or not image then
		return nil
	end
	local color: Color3, size: number = sheet.color or def.colors[1], sheet.size
	return Ui.new("ParticleEmitter", {
		Name = "Sheet", Enabled = false, Texture = image, Color = ColorSequence.new(color),
		FlipbookLayout = if sheet.grid == 8 then Enum.ParticleFlipbookLayout.Grid8x8 else Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Lifetime = NumberRange.new(sheet.life), Speed = NumberRange.new(0), Size = NumberSequence.new(size), LightEmission = 0, LightInfluence = 0, ZOffset = -1.5,
	}, spot)
end

local function poolFor(name: string, def: Config.Effect): Pool
	local pool = pools[name]
	if not pool then
		if not holder then
			holder = Ui.new("Part", { Name = "KitEffects", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.identity }, workspace)
		end
		pool = { next = 0, list = {} }
		for _ = 1, COPIES do
			local spot = Ui.new("Attachment", {}, holder)
			local dust = Ui.new("ParticleEmitter", {
				Enabled = false,
				Texture = (def.image and Ids.images[def.image]) or SPARKLE,
				Color = colors(def.colors),
				Lifetime = NumberRange.new(def.life * 0.6, def.life),
				Speed = NumberRange.new(def.speed * 0.5, def.speed),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, def.size * 0.5), NumberSequenceKeypoint.new(0.25, def.size), NumberSequenceKeypoint.new(1, 0) }),
				SpreadAngle = Vector2.new(180, 180),
				Drag = 3,
				Acceleration = Vector3.new(0, -8, 0),
				Rotation = NumberRange.new(-180, 180),
				LightEmission = 0.4,
			}, spot)
			table.insert(pool.list, { dust = dust, sheet = sheetFor(def, spot) })
		end
		pools[name] = pool
	end
	return pool
end

-- What the loading screen gets ready: the emitters that use pictures of the game itself.
function Effects.list(): { ParticleEmitter }
	local list = {}
	for name, def in Config.effects do
		if def.image or def.sheet then
			for _, spot in poolFor(name, def).list do
				table.insert(list, spot.dust)
				if spot.sheet then
					table.insert(list, spot.sheet)
				end
			end
		end
	end
	return list
end


-- mine is false for something another player did: smaller, and without shake.
function Effects.play(name: string, at: Vector3, mine: boolean?, step: number?)
	local def = Config.effects[name]
	if not def then
		warn(`There is no effect {name} in GameConfig`)
		return
	end
	local own = mine ~= false
	local part = math.max(Graphics.amount(own), if own then LEAST[def.tier] else 0)
	local count = math.max(1, math.round(def.count * part))
	local pool = poolFor(name, def)
	pool.next = pool.next % COPIES + 1
	local emitter = pool.list[pool.next];
	(emitter.dust.Parent :: Attachment).WorldPosition = at
	emitter.dust:Emit(count)
	if emitter.sheet then
		emitter.sheet:Emit(1)
	end
	Effects.last = { name = name, count = count }
	if def.sound then
		Audio.play(def.sound, at, step)
	end
	if own and def.shake then
		Effects.shake(def.shake)
	end
	if own and def.buzz then
		Effects.buzz(def.tier == "big")
	end
end

-- 0 to 1. Less, or nothing, when the player asked for less motion.
function Effects.shake(strength: number)
	if not Settings.calm() then
		shake = math.min(1, math.max(shake, strength * Settings.get("CameraShake")))
	end
end

function Effects.buzz(strong: boolean?)
	if not Settings.get("Vibration") then
		return
	end
	if not buzz then
		buzz = Ui.new("HapticEffect", { Name = "KitBuzz" }, workspace)
	end
	local effect = buzz :: HapticEffect
	effect.Type = if strong then Enum.HapticEffectType.GameplayExplosion else Enum.HapticEffectType.GameplayCollision
	effect:Play()
end

function Effects.start()
	RunService:BindToRenderStep("KitShake", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if shake < 0.01 then
			return
		end
		local camera = workspace.CurrentCamera
		local t, amount = os.clock() * 18, shake * shake
		if camera then
			local x, y, r = math.noise(t, 0) * 0.5, math.noise(0, t) * 0.5, math.noise(t, t) * 0.03
			camera.CFrame *= CFrame.new(x * amount, y * amount, 0) * CFrame.Angles(0, 0, r * amount)
		end
		shake *= math.exp(-5 * dt)
	end)
end

return Effects
