--!strict
-- Whether what a player does in this visit counts. The owner can fly, look at everything, and play as a new player. None of
-- that may reach a leaderboard, a reward, or the numbers about the game. Only the server writes this.

local perPlayer = require(script.Parent.PerPlayer)

local Session = {}

local spoiled: { [Player]: boolean } = perPlayer()
local everything: { [Player]: boolean } = perPlayer()

-- Ask before writing down a record or giving a prize.
function Session.counts(player: Player): boolean
	return not spoiled[player]
end

-- From now on, until they join again.
function Session.spoil(player: Player)
	spoiled[player] = true
end

-- Owning every item for as long as this visit lasts. Nothing of it is saved.
function Session.hasEverything(player: Player): boolean
	return everything[player] == true
end

function Session.giveEverything(player: Player, on: boolean)
	everything[player] = on or nil
	Session.spoil(player)
end

return Session
