--!strict
-- The copy of this player's save that the server sends. Only for showing: changing it here changes nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Data = {}
Data.view = nil :: { [string]: any }?
Data.changed = Signal.new() -- (view)

function Data.start()
	local remote = ReplicatedStorage:WaitForChild("KitData") :: RemoteEvent
	remote.OnClientEvent:Connect(function(view)
		Data.view = view
		Data.changed:Fire(view)
	end)
	remote:FireServer()
end

return Data
