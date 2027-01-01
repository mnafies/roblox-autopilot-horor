--!strict
-- Where the buttons go on a touch screen: around the jump button of Roblox, where the thumb already is. The first actions of
-- the game get the nearest places. Buttons never cover each other, the jump button or the edge of the screen.

export type Spot = { x: number, y: number }

local TouchPlaces = {}

local GAP = 5
local STEP = 12 -- degrees between two places that are tried
local LAST = 108
local RINGS = { 1, 1.72, 2.44, 3.16 } -- how far out, in times the first ring

-- sizes: how wide each button is, in the order of the actions. reach: how far the first ring is from the jump button.
-- Left-handed players get the same places on the other side, above the thumb stick. There is no jump button there, so the
-- middle is free too.
function TouchPlaces.of(width: number, height: number, sizes: { number }, reach: number, small: boolean, leftHanded: boolean): { Spot }
	local middle = if small then { x = 60, y = height - 55 } else { x = 110, y = height - 150 } -- as if the jump button were on the left
	local tries: { Spot } = {}
	if leftHanded then
		middle.y -= if small then 110 else 150
		table.insert(tries, middle)
	end
	for _, ring in RINGS do
		for angle = 0, LAST, STEP do
			table.insert(tries, { x = middle.x + math.cos(math.rad(angle)) * reach * ring, y = middle.y - math.sin(math.rad(angle)) * reach * ring })
		end
	end
	local placed: { Spot } = {}
	for i, size in sizes do
		local half = size / 2 + 4
		local found: Spot? = nil
		for _, spot in tries do
			local free = spot.x >= half and spot.x <= width - half and spot.y >= half and spot.y <= height - half
			for j, other in placed do
				free = free and math.sqrt((spot.x - other.x) ^ 2 + (spot.y - other.y) ^ 2) >= (size + sizes[j]) / 2 + GAP
			end
			if free then
				found = spot
				break
			end
		end
		-- No room at all: too many buttons for this screen. Along the top edge it can still be pressed.
		table.insert(placed, found or { x = math.clamp(middle.x + i * (size + GAP), half, math.max(half, width - half)), y = half })
	end
	if not leftHanded then
		for i, spot in placed do
			placed[i] = { x = width - spot.x, y = spot.y }
		end
	end
	return placed
end

return TouchPlaces
