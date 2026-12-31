--!strict
-- A table with something for each player, emptied a moment after they leave.
-- Do not use a weak table for this. Luau may drop an entry whose key is an Instance while that Instance still exists, and then
-- a limit or a purchase is forgotten without any error.

local Players = game:GetService("Players")

return function(): any
	local list: { [Player]: any } = {}
	Players.PlayerRemoving:Connect(function(player)
		task.wait(5) -- whoever is still saving may need it
		list[player] = nil
	end)
	return list
end
