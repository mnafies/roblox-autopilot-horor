--!strict
-- Messages and small shows from the server to the devices: a line of text, fireworks, a light on somebody.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Show = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "KitShow"

-- to: one player, or nil for everybody. what: see Client/Kit/Show.
function Show.send(to: Player?, what: string, data: { [string]: any })
	if to then
		remote:FireClient(to, what, data)
	else
		remote:FireAllClients(what, data)
	end
end

-- Only text that is written in the code, or that went through the text filter of Roblox.
function Show.say(to: Player?, text: string, kind: string?)
	Show.send(to, "Say", { text = text, kind = kind })
end

function Show.start()
	remote.Parent = ReplicatedStorage
end

return Show
