--!strict
-- Sends a wish to the server. What comes of it is seen in Data.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

function Net.send(name: string, ...: any)
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	local remote = folder:WaitForChild(name) :: RemoteEvent
	remote:FireServer(...)
end

return Net
