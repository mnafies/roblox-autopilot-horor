--!strict
-- The settings on this device. They work at once and are saved a moment later.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Data = require("./Data")
local Net = require("./Net")
local SettingsSpec = require(ReplicatedStorage.Shared.Kit.SettingsSpec)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local SEND_AFTER = 0.5 -- seconds, so a slider sends one message and not fifty

local Settings = {}
Settings.changed = Signal.new() -- (name, value)
Settings.loaded = false

-- The kind of device decides which set of settings is used. It stays the same for the whole visit, also when a gamepad is
-- connected: that is still the same screen.
local function kind(): string
	if GuiService.ViewportDisplaySize == Enum.DisplaySize.Large or GuiService:IsTenFootInterface() then
		return "Console"
	elseif UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return "Phone"
	end
	return "PC"
end
Settings.device = kind()

local values = SettingsSpec.fill(nil)
local pending: { [string]: number } = {}

function Settings.get(name: string): any
	return values[name]
end

function Settings.set(name: string, value: any)
	if not SettingsSpec.accepts(name, value) then
		warn(`{name} cannot be {value}`)
		return
	end
	values[name] = value
	Settings.changed:Fire(name, value)
	local turn = (pending[name] or 0) + 1
	pending[name] = turn
	task.delay(SEND_AFTER, function()
		if pending[name] == turn then
			Net.send("SaveSetting", Settings.device, name, value)
		end
	end)
end

-- Calls the function now and after every change of one of these settings.
function Settings.use(names: { string }, apply: () -> ())
	Settings.changed:Connect(function(name)
		if table.find(names, name) then
			apply()
		end
	end)
	apply()
end

local function replace(new: { [string]: any })
	local old = values
	values = new
	for name, value in new do
		if type(value) == "table" or old[name] ~= value then
			Settings.changed:Fire(name, value)
		end
	end
end

function Settings.reset()
	table.clear(pending)
	replace(SettingsSpec.fill({ Quality = values.Quality, WarningSeen = values.WarningSeen, Language = values.Language }))
	Net.send("ResetSettings", Settings.device)
end

-- Whether things should hold still: the player asked Roblox for less motion.
function Settings.calm(): boolean
	return GuiService.ReducedMotionEnabled
end

function Settings.start()
	local function load(view: any)
		if Settings.loaded then
			return -- the server only repeats what this device sent
		end
		Settings.loaded = true
		replace(SettingsSpec.fill(view.settings[Settings.device]))
	end
	if Data.view then
		load(Data.view)
	end
	Data.changed:Connect(load)
end

return Settings
