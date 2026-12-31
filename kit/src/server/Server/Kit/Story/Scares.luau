--!strict
-- Scares from the list in GameConfig.scares. The server decides when, once: the same one never comes twice in a chapter, and
-- never in a safe room. How strong it is, each player chooses (Client/Kit/Story/Scares).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(script.Parent.Chapters)
local Config = require(ReplicatedStorage.Shared.GameConfig)
local Safe = require(script.Parent.Safe)
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Scares = {}
Scares.played = Signal.new() -- (name, player or nil)
Scares.log = {} :: { { name: string, at: number, to: string, why: string } }

local remote = Instance.new("RemoteEvent")
remote.Name = "KitScare"
local used: { [string]: boolean } = {}

-- to: one player, or nil for the whole group. why: what set it off, for the log. Answers whether it played.
function Scares.play(name: string, why: string, to: Player?, at: Vector3?): boolean
	assert(Config.scares[name], `GameConfig.scares has no {name}`)
	local mark = `{Chapters.place.chapter} {name} {if to then to.UserId else "all"}`
	if used[mark] then
		return false
	end
	for _, player in if to then { to } else Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and Safe.at(root.Position) then
			return false
		end
	end
	used[mark] = true
	table.insert(Scares.log, { name = name, at = os.clock(), to = if to then to.Name else "all", why = why })
	if to then
		remote:FireClient(to, name, at)
	else
		remote:FireAllClients(name, at)
	end
	Scares.played:Fire(name, to)
	return true
end

function Scares.start()
	remote.Parent = ReplicatedStorage
end

return Scares
