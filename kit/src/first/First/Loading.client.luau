--!strict
-- Runs before anything else in the game: puts our own loading screen over the one of Roblox.
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local LoadingScreen = require(script.Parent:WaitForChild("LoadingScreen"))

LoadingScreen.show()
ReplicatedFirst:RemoveDefaultLoadingScreen()
