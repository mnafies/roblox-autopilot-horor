--!strict
-- Plays the scares of GameConfig.scares the way this player chose. Full: all at once. Softer: the sound rises, the picture fades
-- in. Reduced: a line of words first, then something small and quiet. What happens in the story is the same for all three.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Audio = require("../Audio")
local Captions = require("./Captions")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Effects = require("../Effects")
local Ids = require(ReplicatedStorage.Shared.Ids)
local Settings = require("../Settings")
local Ui = require("../Ui")

type Way = { loud: number, rise: number, size: number, fade: number, warn: number, shake: boolean, clear: number }
local WAYS: { [string]: Way } = {
	Full = { loud = 1, rise = 0, size = 0.95, fade = 0.03, warn = 0, shake = true, clear = 0 },
	Softer = { loud = 0.5, rise = 0.7, size = 0.7, fade = 0.4, warn = 0, shake = false, clear = 0.15 },
	Reduced = { loud = 0.22, rise = 1, size = 0.36, fade = 0.8, warn = 1.4, shake = false, clear = 0.3 },
}

local Scares = {}
Scares.last = nil :: { name: string, kind: string, loud: number, rise: number, size: number, shake: boolean, warned: number }? -- for tests

local handlers: { [string]: (kind: string, at: Vector3?) -> () } = {}
local gui = Ui.screen("KitScare", 500, Enum.ScreenInsets.None)
local picture = Ui.new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1, Visible = false }, gui)

-- What the world does during a scare: a door that slams, a figure that passes. kind is Full, Softer or Reduced.
function Scares.on(name: string, handler: (kind: string, at: Vector3?) -> ())
	handlers[name] = handler
end

function Scares.play(name: string, at: Vector3?)
	local def = Config.scares[name]
	if not def then
		return
	end
	local kind = Settings.get("JumpScares") :: string
	local way = WAYS[kind]
	if way.warn > 0 then
		Captions.say(def.warning or "Something is about to happen", { at = at, seconds = way.warn + 0.8 })
		task.wait(way.warn)
	end
	Scares.last = { name = name, kind = kind, loud = way.loud, rise = way.rise, size = way.size, shake = way.shake, warned = way.warn }
	if def.sound then
		Audio.scare(def.sound, way.loud * (def.loud or 1), way.rise)
	end
	if def.caption then
		Captions.say(def.caption, { at = at })
	end
	if way.shake and def.shake then
		Effects.shake(def.shake)
		Effects.buzz(true)
	end
	if handlers[name] then
		task.spawn(handlers[name], kind, at)
	end
	local image = def.image and Ids.images[def.image]
	if image then
		local fade = if Settings.get("LessFlashing") then math.max(way.fade, 0.4) else way.fade
		picture.Image, picture.ImageTransparency, picture.Visible = image, 1, true
		picture.Size = UDim2.fromScale(way.size * 0.8, way.size * 0.8)
		TweenService:Create(picture, TweenInfo.new(fade, Enum.EasingStyle.Quad), { ImageTransparency = way.clear, Size = UDim2.fromScale(way.size, way.size) }):Play()
		task.delay(fade + (def.seconds or 0.6), function()
			local out = TweenService:Create(picture, TweenInfo.new(0.35), { ImageTransparency = 1 })
			out:Play()
			out.Completed:Wait()
			picture.Visible = false
		end)
	end
end

function Scares.start()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui");
	(ReplicatedStorage:WaitForChild("KitScare") :: RemoteEvent).OnClientEvent:Connect(Scares.play)
end

return Scares
