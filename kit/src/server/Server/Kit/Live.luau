--!strict
-- What the owner can switch while the game runs: the shop, gifts, events, and the game's own maps and modes. The owner panel
-- sets it; without a panel everything is on. A device can read it as attributes of ReplicatedStorage.KitLive (Off_Shop = true).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Live = {}
Live.changed = Signal.new()
Live.BUILT_IN = { "Shop", "Gifts", "Events" } -- what an emergency closes

local folder = Instance.new("Folder")
folder.Name = "KitLive"
local off: { [string]: boolean } = {}
local emergency = false
local factor = 1

function Live.isOn(name: string): boolean
	if emergency and table.find(Live.BUILT_IN, name) then
		return false
	end
	return off[name] ~= true
end

function Live.isEmergency(): boolean
	return emergency
end

function Live.set(newOff: { [string]: boolean }, newEmergency: boolean)
	local names = table.clone(newOff)
	for name in off do
		names[name] = names[name] or false
	end
	for _, name in Live.BUILT_IN do
		names[name] = names[name] or false
	end
	off, emergency = table.clone(newOff), newEmergency
	for name in names do
		folder:SetAttribute(`Off_{name}`, if Live.isOn(name) then nil else true)
	end
	Live.changed:Fire()
end

-- How many times the coins from playing count. An event sets it, and never more than double.
function Live.coinFactor(): number
	return if Live.isOn("Events") then factor else 1
end

function Live.setCoinFactor(new: number)
	factor = math.clamp(new, 1, 2)
end

-- Something for every device to show, like the running events.
function Live.show(name: string, value: any)
	folder:SetAttribute(name, value)
end

function Live.start()
	folder.Parent = ReplicatedStorage
end

return Live
