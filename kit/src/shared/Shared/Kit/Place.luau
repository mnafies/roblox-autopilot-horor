--!strict
-- Which half of the game this server is. The lobby and the story are two places with the same scripts, told apart by their ids.
-- Without ids there is one place with the whole story in it and no lobby: that is enough to build and try the first chapter.
-- In Studio the attribute KitPlace on Workspace, "Lobby" or "Story", says it instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local Ids = require(ReplicatedStorage.Shared.Ids) :: any

local Place = {}

local places = Ids.places or {}
Place.lobby = (places.lobby or 0) :: number
Place.story = (places.story or 0) :: number

local function role(): string
	local said = if RunService:IsStudio() then Workspace:GetAttribute("KitPlace") else nil
	if said == "Lobby" or said == "Story" then
		return said
	elseif game.PlaceId ~= 0 and game.PlaceId == Place.lobby then
		return "Lobby"
	elseif game.PlaceId ~= 0 and game.PlaceId == Place.story then
		return "Story"
	end
	return "Single"
end
Place.role = role() -- "Lobby", "Story" or "Single"

-- The actions of this half. An action with where = "Lobby" or "Story" has no key and no button in the other one.
local actions = {}
for _, def in Config.actions :: { any } do
	if not def.where or def.where == Place.role or (def.where == "Story" and Place.role == "Single") then
		table.insert(actions, def)
	end
end
Place.actions = actions :: { any }

return Place
