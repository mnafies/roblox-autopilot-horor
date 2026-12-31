--!strict
-- Every message from a player's device comes in through here. It is counted, its values are checked, and only then does the
-- game see it. A message says what the player wants, never what the result is.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Check = require(ReplicatedStorage.Shared.Kit.Check)
local RateLimit = require(script.Parent.RateLimit)
local Suspicion = require(script.Parent.Suspicion)

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

-- rate: messages per second a player can send for a long time. burst: how many may come at once.
function Remotes.on(name: string, options: { rate: number, burst: number?, args: { Check.Check } }, handler: (player: Player, ...any) -> ()): RemoteEvent
	assert(not folder:FindFirstChild(name), `The remote {name} is there already`)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	local allowed = RateLimit.new(options.rate, options.burst)
	remote.OnServerEvent:Connect(function(player: Player, ...: unknown)
		if player.Parent ~= Players then
			return
		end
		if not allowed(player) then
			Suspicion.add(player, "Flood", 0.2, name)
			return
		end
		if not Check.all(options.args, select("#", ...), { ... }) then
			Suspicion.add(player, "BadValues", 3, name)
			return
		end
		handler(player, ...)
	end)
	remote.Parent = folder
	return remote
end

function Remotes.start()
	folder.Parent = ReplicatedStorage
end

return Remotes
