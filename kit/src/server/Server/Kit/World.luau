--!strict
-- The time of day and the weather of this server. Devices draw the weather themselves (Client/Kit/Show), so it costs the
-- server nothing.

local Lighting = game:GetService("Lighting")

local World = {}
World.WEATHERS = { "Clear", "Rain", "Snow", "Fog" }

local own: number? = nil -- the time the game itself had
local byEvent, byOwner = "Clear", "Clear"

local function show()
	workspace:SetAttribute("KitWeather", if byOwner ~= "Clear" then byOwner else byEvent)
end

-- who: "Event" or "Owner". What the owner picks wins.
function World.setWeather(who: string, name: string)
	if who == "Owner" then
		byOwner = name
	else
		byEvent = name
	end
	show()
end

-- Hours from 0 to 24, or nil for the time the game had before.
function World.setClock(hours: number?)
	own = own or Lighting.ClockTime
	Lighting.ClockTime = hours or own :: number
	if not hours then
		own = nil
	end
end

return World
