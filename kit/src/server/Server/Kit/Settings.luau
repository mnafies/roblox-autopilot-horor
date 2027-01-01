--!strict
-- Keeps the settings of each player, apart for phone, PC and console.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(script.Parent.Analytics)
local Check = require(ReplicatedStorage.Shared.Kit.Check)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)
local SettingsSpec = require(ReplicatedStorage.Shared.Kit.SettingsSpec)
local Suspicion = require(script.Parent.Suspicion)

local Settings = {}

local names = {}
for name in SettingsSpec.list do
	table.insert(names, name)
end
local device, anything = Check.oneOf(SettingsSpec.DEVICES), function(_: unknown)
	return true -- looked at below, because it depends on the name
end

function Settings.start()
	Remotes.on("SaveSetting", { rate = 5, burst = 30, args = { device, Check.oneOf(names), anything } }, function(player, on, name, value)
		if not SettingsSpec.accepts(name, value) then
			Suspicion.add(player, "BadValues", 3, `SaveSetting {name}`)
			return
		end
		PlayerData.change(player, function(data)
			data.settings[on][name] = value
		end)
		if name == "Quality" then
			Analytics.event(player, "QualityChosen", 1, { value, on })
		end
	end)
	Remotes.on("ResetSettings", { rate = 1, burst = 3, args = { device } }, function(player, on)
		PlayerData.change(player, function(data)
			-- The choice of Low, Medium or High is about the device, not about taste, so it stays. The warning was read already.
			data.settings[on] = { Quality = data.settings[on].Quality, WarningSeen = data.settings[on].WarningSeen, Language = data.settings[on].Language }
		end)
	end)
end

return Settings
