--!strict
-- The card after finding a star. Sizes come from the FigCraft drawing (art-source/figma), colours from the theme. It leaves by
-- itself, so nobody has to press anything; the button is only for who wants it gone sooner.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local kit = script.Parent:WaitForChild("Kit")
local Hud = require(kit.Hud)
local Settings = require(kit.Settings)
local Ui = require(kit.Ui)

local STAY = 6 -- seconds
local SHORT = 500 -- pixels; on a lower screen the card is flatter, so that it does not cover the character
local narrow = false -- a phone held upright: no button there, so that the words stay readable
local color, font = Ui.theme.color, Ui.theme.font

local RewardCard = {}
RewardCard.shown = 0 -- how often; for tests

local holder = Ui.new("Frame", { Name = "Holder", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY })
local fit = Ui.new("UIScale", {}, holder)
local card = Ui.new("Frame", { Name = "Card", BackgroundColor3 = color.panel, AutomaticSize = Enum.AutomaticSize.XY, Visible = false }, holder)
Ui.corner(card, Ui.theme.corner.panel)
Ui.pad(card, 20, 16)
local row, edge = Ui.row(card, 16), card:FindFirstChildOfClass("UIPadding") :: UIPadding
local pop = Ui.new("UIScale", {}, card)
local big = Ui.icon("Star", "★", 88, color.reward, card)
big.LayoutOrder = 1

local words = Ui.new("Frame", { Name = "Words", LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, card)
Ui.row(words, 8, true)
local title = Ui.new("TextLabel", { Name = "Title", LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.XY, FontFace = font.title, TextSize = 26 }, words)
local line = Ui.new("Frame", { Name = "Progress", LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY }, words)
Ui.row(line, 4)
local small: { GuiObject } = {}
local count = Ui.new("TextLabel", { Name = "Count", LayoutOrder = 99, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), TextColor3 = color.textMuted, TextSize = 18 }, line)

local coins = Ui.new("TextLabel", { Name = "Coins", LayoutOrder = 3, BackgroundTransparency = 0, BackgroundColor3 = color.reward, TextColor3 = color.rewardText, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 39), FontFace = font.title, TextSize = 22 }, card)
Ui.corner(coins, 20)
Ui.pad(coins, 14, 0)
local close = Ui.button({ text = "Great!", name = "Close", order = 4, height = 52 }, card, function()
	card.Visible = false
end)

local function fade(star: GuiObject, there: boolean)
	if star:IsA("ImageLabel") then
		star.ImageTransparency = if there then 0 else 0.75
	elseif star:IsA("TextLabel") then
		star.TextTransparency = if there then 0 else 0.75
	end
end

function RewardCard.show(reward: { title: string, now: number, goal: number, coins: number })
	RewardCard.shown += 1
	local mine = RewardCard.shown
	for i = #small + 1, reward.goal do
		small[i] = Ui.icon("Star", "★", 26, color.reward, line)
		small[i].LayoutOrder = i
	end
	for i, star in small do
		star.Visible = i <= reward.goal
		fade(star, i <= reward.now)
	end
	title.Text, count.Text, coins.Text = reward.title, `{reward.now} of {reward.goal}`, `+{reward.coins}`
	-- With a gamepad the stick would have to leave the character to reach it.
	close.Visible = not narrow and UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad
	card.Visible = true
	if Settings.calm() then
		pop.Scale = 1
	else
		pop.Scale = 0.7
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local newest = small[reward.now]
		if newest then
			local grow = newest:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", {}, newest)
			grow.Scale = 0
			TweenService:Create(grow, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.3), { Scale = 1 }):Play()
		end
	end
	task.delay(STAY, function()
		if RewardCard.shown == mine then
			card.Visible = false
		end
	end)
end

function RewardCard.start()
	Hud.add("Reward", "TopMiddle", holder)
	Ui.onScreen(function()
		local camera = workspace.CurrentCamera
		if camera then
			local short = camera.ViewportSize.Y < SHORT
			narrow = camera.ViewportSize.X < SHORT
			local side, height = UDim.new(0, if short then 16 else 20), UDim.new(0, if short then 8 else 16)
			edge.PaddingLeft, edge.PaddingRight, edge.PaddingTop, edge.PaddingBottom = side, side, height, height
			row.Padding = UDim.new(0, if short then 12 else 16)
			big.Size = if short then UDim2.fromOffset(64, 64) else UDim2.fromOffset(88, 88)
			fit.Scale = math.clamp((camera.ViewportSize.X / (Ui.scale() * Settings.get("HudScale")) - 24) / (if narrow then 460 else 590), 0.5, 1)
		end
	end)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
		pop.Scale = 1
	end)
end

return RewardCard
