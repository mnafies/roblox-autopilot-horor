--!strict
-- What the server lets everybody see: messages, fireworks, the weather, and the clocks of events. Also tidies up when somebody
-- leaves the team while the owner panel is open.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Controls = require("./Controls")
local Graphics = require("./Graphics")
local Hud = require("./Hud")
local Menu = require("./Menu")
local Settings = require("./Settings")
local Ui = require("./Ui")

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local Show = {}
Show.last = { what = "", text = "", bursts = 0, weather = "Clear" } -- for tests
Show.panelGone = nil :: (() -> ())? -- the tools of the panel put here how to undo what they changed

---------------------------------------------------------------- fireworks

local rockets: { ParticleEmitter } = {}
local nextRocket = 0
local untilWhen, always = 0, false

local function burst()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if #rockets == 0 then
		for _ = 1, 5 do
			local spot = Ui.new("Part", { Name = "KitFirework", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one }, workspace)
			table.insert(rockets, Ui.new("ParticleEmitter", {
				Enabled = false, Texture = SPARKLE, Lifetime = NumberRange.new(1, 1.7), Speed = NumberRange.new(24, 34), SpreadAngle = Vector2.new(180, 180), Drag = 2,
				Acceleration = Vector3.new(0, -14, 0), LightEmission = 0.8, Size = NumberSequence.new(1.6, 0),
			}, spot))
		end
	end
	nextRocket = nextRocket % #rockets + 1
	local rocket = rockets[nextRocket]
	local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	ahead = if ahead.Magnitude > 0.1 then ahead.Unit else Vector3.zAxis
	local side = Vector3.new(-ahead.Z, 0, ahead.X);
	(rocket.Parent :: Part).Position = camera.CFrame.Position + ahead * math.random(60, 100) + side * math.random(-45, 45) + Vector3.new(0, math.random(22, 42), 0)
	local hue = math.random()
	rocket.Color = ColorSequence.new(Color3.fromHSV(hue, 0.7, 1), Color3.fromHSV((hue + 0.1) % 1, 0.4, 1))
	rocket:Emit(math.max(14, math.round(70 * Graphics.amount(true))))
	Show.last.bursts += 1
end

---------------------------------------------------------------- weather

local FALL = { Rain = { rate = 600, speed = 80, life = 0.7, size = 0.3, color = Color3.fromRGB(190, 210, 235), stretch = 3 }, Snow = { rate = 170, speed = 14, life = 4, size = 0.3, color = Color3.new(1, 1, 1), stretch = 0 } }
local cloud: Part? = nil
local falling: ParticleEmitter? = nil
local before: { [string]: any }? = nil -- how the air was before the fog

local function fog(on: boolean)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if on and not before then
		before = if air then { Density = air.Density, Haze = air.Haze } else { FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor }
	end
	local old = before
	if not old then
		return
	end
	local info = TweenInfo.new(3)
	if air then
		TweenService:Create(air, info, if on then { Density = math.max(old.Density, 0.6), Haze = 2 } else old):Play()
	else
		TweenService:Create(Lighting, info, if on then { FogEnd = 160, FogColor = Color3.fromRGB(196, 206, 214) } else old):Play()
	end
	if not on then
		before = nil
	end
end

local function weather()
	local name = tostring(workspace:GetAttribute("KitWeather") or "Clear")
	Show.last.weather = name
	fog(name == "Fog")
	local def: any = (FALL :: any)[name]
	if not def then
		if cloud then
			cloud:Destroy()
			cloud, falling = nil, nil
		end
		return
	end
	local box = cloud or Ui.new("Part", { Name = "KitCloud", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(70, 1, 70) }, workspace)
	cloud = box
	box:ClearAllChildren()
	falling = Ui.new("ParticleEmitter", {
		Texture = SPARKLE, EmissionDirection = Enum.NormalId.Bottom, Rate = def.rate * math.max(0.3, Graphics.amount(true)), Speed = NumberRange.new(def.speed), Lifetime = NumberRange.new(def.life),
		Size = NumberSequence.new(def.size :: number), Color = ColorSequence.new(def.color :: Color3), Squash = NumberSequence.new(def.stretch :: number), SpreadAngle = Vector2.new(4, 4),
		Transparency = NumberSequence.new(0.25), LightInfluence = 0.6, Orientation = if def.stretch > 0 then Enum.ParticleOrientation.FacingCameraWorldUp else Enum.ParticleOrientation.FacingCamera,
	}, box)
end

local sky = RaycastParams.new()
sky.RespectCanCollide = true
local function follow()
	local camera, box, drops = workspace.CurrentCamera, cloud, falling
	if camera and box and drops then
		box.CFrame = CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * Vector3.new(16, 0, 16) + Vector3.new(0, 26, 0))
		drops.Enabled = workspace:Raycast(camera.CFrame.Position, Vector3.new(0, 60, 0), sky) == nil -- dry under a roof
	end
end

---------------------------------------------------------------- from the server

local handlers: { [string]: (any) -> () } = {
	Say = function(data)
		Hud.say(data.text, data.kind)
	end,
	News = function(data)
		Hud.say(data.text, "news", true)
	end,
	Fireworks = function(data)
		untilWhen = os.clock() + (data.seconds or 6)
	end,
}

-- For other parts of the game: what to do with a message of the server called what.
function Show.on(what: string, handler: (any) -> ())
	assert(not handlers[what], `{what} is taken`)
	handlers[what] = handler
end

local function events(live: Instance)
	local text = live:GetAttribute("Events")
	local worked, list = pcall(HttpService.JSONDecode, HttpService, if type(text) == "string" then text else "[]")
	list = if worked then list else {}
	Hud.events(list)
	always = false
	local now = workspace:GetServerTimeNow()
	for _, event in list do
		if event.kind == "Fireworks" and event.startsAt <= now + 1 then
			always = true
		end
	end
end

function Show.start()
	(ReplicatedStorage:WaitForChild("KitShow") :: RemoteEvent).OnClientEvent:Connect(function(what: string, data: any)
		Show.last.what, Show.last.text = what, data.text or ""
		if handlers[what] then
			handlers[what](data)
		end
	end)
	local live = ReplicatedStorage:WaitForChild("KitLive")
	live:GetAttributeChangedSignal("Events"):Connect(function()
		events(live)
	end)
	events(live)
	workspace:GetAttributeChangedSignal("KitWeather"):Connect(weather)
	Settings.use({ "Quality" }, weather)
	task.spawn(function()
		while true do
			if always or os.clock() < untilWhen then
				burst()
				task.wait(if always then 1.4 else 0.55)
			else
				task.wait(0.3)
			end
		end
	end)
	RunService.PreRender:Connect(follow)
	-- The owner panel only exists on devices of the team, and it can be taken away at any moment. What it changed goes back.
	local place = Players.LocalPlayer:WaitForChild("PlayerGui")
	place.ChildRemoved:Connect(function(gui)
		if gui.Name == "KitPanel" then
			if Show.panelGone then
				pcall(Show.panelGone)
				Show.panelGone = nil
			end
			Menu.setExtra(nil)
			Controls.setMenuOpen(Menu.isOpen())
			Hud.setHidden(false)
			local camera, character = workspace.CurrentCamera, Players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if camera and humanoid then
				camera.CameraType, camera.CameraSubject = Enum.CameraType.Custom, humanoid
			end
		end
	end)
end

return Show
