--!strict
-- Who knows whom: friends on Roblox, and people of the same party. Asked once for each pair.

local Players = game:GetService("Players")

local Friends = {}

local known: { [string]: boolean } = {}

-- Asks Roblox. Tests put their own answer here, because test players have no friends.
Friends.ask = function(player: Player, userId: number): boolean
	return player:IsFriendsWithAsync(userId)
end

local function keyOf(a: number, b: number): string
	return `{math.min(a, b)} {math.max(a, b)}`
end

function Friends.areAsync(player: Player, userId: number): boolean
	local other = Players:GetPlayerByUserId(userId)
	if other and player.PartyId ~= "" and other.PartyId == player.PartyId then
		return true
	end
	local key = keyOf(player.UserId, userId)
	if known[key] == nil then
		local worked, answer = pcall(Friends.ask, player, userId)
		if not worked then
			return false -- not remembered: the next question may get through
		end
		known[key] = answer == true
	end
	return known[key]
end

-- Whether this player knows anybody of these people.
function Friends.withAnyAsync(player: Player, people: { number }): boolean
	for _, userId in people do
		if userId ~= player.UserId and Friends.areAsync(player, userId) then
			return true
		end
	end
	return false
end

Players.PlayerRemoving:Connect(function(player)
	task.wait(5)
	for key in known do
		if table.find(string.split(key, " "), tostring(player.UserId)) then
			known[key] = nil
		end
	end
end)

return Friends
