--!strict
-- Between two chapters: one answer, the name of what comes next, and the choice to go on or to stop here. What was reached is
-- saved before anybody sees it (Chapters.finish). Nobody waits longer than LIMIT, and nothing is offered for sale.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arrival = require(script.Parent.Arrival)
local Check = require(ReplicatedStorage.Shared.Kit.Check)
local GroupRules = require(ReplicatedStorage.Shared.Kit.GroupRules)
local Remotes = require(script.Parent.Parent.Remotes)
local Show = require(script.Parent.Parent.Show)

local LIMIT = 30 -- seconds

local Between = {}
local choices: { [number]: boolean } = {}
local asking = false

-- Answers who goes on. Everybody else is on the way to the lobby. Call it in a safe place, after Chapters.finish().
-- answer: what this chapter told, in one line. next: the name of the next chapter, or nil after the last one.
function Between.askAsync(options: { answer: string?, next: string? }): { Player }
	choices, asking = {}, true
	local ends = workspace:GetServerTimeNow() + LIMIT
	local canLeave = Arrival.hasLobby()
	Show.send(nil, "Between", { answer = options.answer, next = options.next, ends = ends, canLeave = canLeave })
	local sent: { [number]: boolean } = {}
	local going: { number }? = nil
	local shown = ""
	while not going do
		task.wait(0.2)
		local here, yes = {}, 0
		for _, player in Players:GetPlayers() do
			if not sent[player.UserId] then
				if choices[player.UserId] == false and canLeave then -- no need to wait for the others
					sent[player.UserId] = true
					task.spawn(Arrival.toLobbyAsync, { player })
				else
					yes += if choices[player.UserId] then 1 else 0
					table.insert(here, player.UserId)
				end
			end
		end
		local words = `{yes}/{#here}`
		if words ~= shown then
			shown = words
			Show.send(nil, "BetweenCount", { text = words })
		end
		going = GroupRules.goesOn(here, choices, workspace:GetServerTimeNow() >= ends)
	end
	asking = false
	local on, back = {}, {}
	for _, player in Players:GetPlayers() do
		if table.find(going :: { number }, player.UserId) or (not canLeave and not sent[player.UserId]) then
			table.insert(on, player)
		elseif not sent[player.UserId] then
			table.insert(back, player)
		end
	end
	Show.send(nil, "BetweenOver", {})
	if #back > 0 then
		task.spawn(Arrival.toLobbyAsync, back)
	end
	return on
end

function Between.start()
	Remotes.on("Between", { rate = 1, burst = 4, args = { Check.boolean } }, function(player, goesOn)
		if asking then
			choices[player.UserId] = goesOn
		end
	end)
	-- Any time, from the settings.
	Remotes.on("ToLobby", { rate = 0.2, burst = 2, args = {} }, function(player)
		if Arrival.hasLobby() then
			Arrival.toLobbyAsync({ player })
		end
	end)
end

return Between
