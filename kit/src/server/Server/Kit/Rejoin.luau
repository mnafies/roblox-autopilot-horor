--!strict
-- Keeps a place for players whose connection broke. When they come back to this server in time, the game hands them what
-- they had in the round. Roblox itself brings a player who presses Reconnect back to the same server while there is room.

local Players = game:GetService("Players")

local KEEP = 180 -- seconds

local Rejoin = {}

local kept: { [number]: { state: any, at: number } } = {}
local savers: { (Player) -> any } = {}

-- collect answers what this player has in the round now, or nil when there is nothing to keep.
function Rejoin.keep(collect: (Player) -> any)
	table.insert(savers, collect)
end

-- What a returning player had, once. nil for everybody else.
function Rejoin.take(player: Player): any
	local mine = kept[player.UserId]
	kept[player.UserId] = nil
	return if mine and os.clock() - mine.at < KEEP then mine.state else nil
end

function Rejoin.start()
	Players.PlayerRemoving:Connect(function(player)
		for _, collect in savers do
			local state = collect(player)
			if state ~= nil then
				local mine = { state = state, at = os.clock() }
				kept[player.UserId] = mine
				task.delay(KEEP, function()
					if kept[player.UserId] == mine then
						kept[player.UserId] = nil
					end
				end)
				return
			end
		end
	end)
end

return Rejoin
