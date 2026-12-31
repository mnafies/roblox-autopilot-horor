--!strict
-- The flashlight. It runs out slowly, and an empty one still glows a little: darkness makes it harder, never impossible.
-- A lamp somebody paid for is not brighter and lasts just as long. The light itself is drawn on each device.

local Players = game:GetService("Players")

local perPlayer = require(script.Parent.Parent.PerPlayer)
local Remotes = require(script.Parent.Parent.Remotes)
local Supplies = require(script.Parent.Supplies)

local Lamp = {}
Lamp.SECONDS = 240 -- of light in one battery. A starting point.
Lamp.owned = true -- false until the story gives the group a lamp: Lamp.setOwned(true)

local EVERY = 0.5
local charge: { [Player]: number } = perPlayer()

local function show(player: Player, on: boolean?)
	local character = player.Character
	if character then
		if on ~= nil then
			character:SetAttribute("LampOn", on)
		end
		character:SetAttribute("LampCharge", math.ceil((charge[player] or 1) * 20) / 20)
	end
end

function Lamp.isOn(player: Player): boolean
	return player.Character ~= nil and player.Character:GetAttribute("LampOn") == true
end

function Lamp.setOwned(on: boolean)
	Lamp.owned = on
	workspace:SetAttribute("KitLamp", on)
	if not on then
		for _, player in Players:GetPlayers() do
			show(player, false)
		end
	end
end

function Lamp.fill(player: Player)
	charge[player] = 1
	show(player)
end

function Lamp.start()
	workspace:SetAttribute("KitLamp", Lamp.owned)
	Remotes.on("Lamp", { rate = 3, burst = 6, args = {} }, function(player)
		if not Lamp.owned or player:GetAttribute("Life") == "Out" then
			return
		end
		local on = not Lamp.isOn(player)
		if on and (charge[player] or 1) <= 0 and Supplies.use(player, "Battery") then
			charge[player] = 1
		end
		show(player, on)
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(EVERY)
			for _, player in Players:GetPlayers() do
				if Lamp.isOn(player) and (charge[player] or 1) > 0 then
					charge[player] = math.max(0, (charge[player] or 1) - dt / Lamp.SECONDS)
					show(player)
				end
			end
		end
	end)
end

return Lamp
