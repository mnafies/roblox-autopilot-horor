--!strict
-- Numbers for the Creator Dashboard. Names and values stay few and general: no text from players and no user ids.

local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Session = require(script.Parent.Session)

local Analytics = {}
Analytics.sent = {} :: { [string]: number } -- how often, by name; for tests

local function send(player: Player, name: string, call: () -> ())
	if not Session.counts(player) then
		return
	end
	Analytics.sent[name] = (Analytics.sent[name] or 0) + 1
	if RunService:IsStudio() then
		return -- tests should not change the numbers
	end
	local worked, problem = pcall(call)
	if not worked then
		warn(`Analytics {name}: {problem}`)
	end
end

-- Something that happened, with an optional number and up to three short labels.
function Analytics.event(player: Player, name: string, value: number?, labels: { string }?)
	send(player, name, function()
		local fields = {}
		for i, label in labels or {} do
			fields[(Enum.AnalyticsCustomFieldKeys :: any)[`CustomField0{i}`].Name] = label
		end
		AnalyticsService:LogCustomEvent(player, name, value or 1, fields)
	end)
end

-- The steps of a first visit, numbered from 1 and always in order.
function Analytics.firstSteps(player: Player, step: number, name: string)
	send(player, "FirstSteps", function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

-- Coins in (positive) or out (negative), and why.
function Analytics.coins(player: Player, amount: number, balance: number, reason: string)
	send(player, "Coins", function()
		local kind = if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
		local group = if amount > 0 then Enum.AnalyticsEconomyTransactionType.Gameplay else Enum.AnalyticsEconomyTransactionType.Shop
		AnalyticsService:LogEconomyEvent(player, kind, "Coins", math.abs(amount), balance, group.Name, reason)
	end)
end

return Analytics
