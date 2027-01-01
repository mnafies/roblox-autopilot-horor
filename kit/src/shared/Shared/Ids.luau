--!strict
-- Every id of this game, for the DEV and the LIVE experience. No id is written anywhere else.
-- Put 0 or "" where something does not exist yet: the kit then leaves it out, without errors.

export type Ids = {
	owner: number, -- user id of the owner
	places: { lobby: number, story: number }, -- 0 and 0: one place, without a lobby
	passes: { [string]: number },
	products: { [string]: number },
	badges: { [string]: number },
	images: { [string]: string }, -- "rbxassetid://..."
	sounds: { [string]: string },
	animations: { [string]: string }, -- made for R15
}

local LIVE_GAME = 0 -- game.GameId of the LIVE experience. Every other game is DEV.

local DEV: Ids = {
	owner = 0,
	places = { lobby = 0, story = 0 },
	passes = {},
	products = {},
	badges = {},
	images = {},
	sounds = {},
	animations = {},
}

local LIVE: Ids = {
	owner = 0,
	places = { lobby = 0, story = 0 },
	passes = {},
	products = {},
	badges = {},
	images = {},
	sounds = {},
	animations = {},
}

local isLive = LIVE_GAME ~= 0 and game.GameId == LIVE_GAME
local ids = table.clone(if isLive then LIVE else DEV)
for _, kind in { "passes", "products", "badges", "images", "sounds", "animations" } do
	local real = {}
	for name, id in (ids :: any)[kind] do
		if id ~= 0 and id ~= "" then
			real[name] = id
		end
	end
	(ids :: any)[kind] = real
end

return ids
