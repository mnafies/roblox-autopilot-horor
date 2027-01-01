--!strict
-- The screen between two chapters: what this one told, what comes next, and two buttons. Everything is saved already, and
-- nothing on it is for sale.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Controls = require("../Controls")
local Net = require("../Net")
local Show = require("../Show")
local Ui = require("../Ui")

local Between = {}

local white = Color3.new(1, 1, 1)
local gui = Ui.screen("KitBetween", 90, Enum.ScreenInsets.DeviceSafeInsets)
local back = Ui.new("Frame", { Name = "Back", Size = UDim2.new(1, 0, 1, 200), Position = UDim2.fromOffset(0, -100), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.02, Visible = false, Active = true }, gui)
local rows = Ui.new("Frame", { Name = "Rows", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, back)
Ui.row(rows, 16, true).HorizontalAlignment = Enum.HorizontalAlignment.Center
local scale = Ui.new("UIScale", {}, rows)

local function text(name: string, order: number, size: number, bold: boolean?): TextLabel
	return Ui.new("TextLabel", {
		Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = size, TextColor3 = white,
		FontFace = if bold then Ui.theme.font.title else Ui.theme.font.body,
	}, rows)
end
local answer = text("Answer", 1, 22)
local next = text("Next", 2, 30, true)
local line = text("Line", 4, 17)
local buttons = Ui.new("Frame", { Name = "Buttons", LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, rows)
local across = Ui.row(buttons, 12)
across.HorizontalAlignment, across.Wraps = Enum.HorizontalAlignment.Center, true

local ends, count = 0, ""
local chosen: boolean? = nil
local goOn: TextButton, leave: TextButton

local function show()
	local left = math.max(0, math.ceil(ends - workspace:GetServerTimeNow()))
	local clock = string.format("%d:%02d", left // 60, left % 60)
	line.Text = if chosen == false then "Going back to the lobby" elseif #Players:GetPlayers() > 1 and goOn.Visible then `{count} go on, {clock}` else clock
	goOn.Text = if chosen then "✓ Continue" else "Continue"
end

local function choose(on: boolean)
	chosen = on
	Net.send("Between", on)
	show()
end

local function fit()
	local s = Ui.scale()
	scale.Scale = s
	rows.Size = UDim2.fromOffset(math.min(560, gui.AbsoluteSize.X / s - 40), 0)
end

function Between.isOpen(): boolean
	return back.Visible
end

function Between.start()
	goOn = Ui.button({ text = "Continue", name = "Continue", width = 190, height = 54, order = 1 }, buttons, function()
		choose(true)
	end)
	leave = Ui.button({ text = "Back to Lobby", name = "ToLobby", width = 190, height = 54, order = 2, kind = "quiet" }, buttons, function()
		choose(false)
	end)
	goOn.Modal, leave.Modal = true, true
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Ui.onScreen(fit)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Show.on("Between", function(data)
		chosen, count, ends = nil, "", data.ends
		answer.Text, answer.Visible = data.answer or "", data.answer ~= nil
		next.Text, next.Visible = `Next: {data.next or ""}`, data.next ~= nil
		goOn.Visible = data.next ~= nil or not data.canLeave
		leave.Visible = data.canLeave == true
		Ui.paint(leave, if goOn.Visible then "quiet" else "primary")
		back.Visible = true
		show()
		Controls.setMenuOpen(true, "")
		if Controls.device() == "Gamepad" then
			GuiService.SelectedObject = if goOn.Visible then goOn else leave
		end
	end)
	Show.on("BetweenCount", function(data)
		count = data.text
		show()
	end)
	Show.on("BetweenOver", function()
		if back.Visible then
			back.Visible = false
			GuiService.SelectedObject = nil
			Controls.setMenuOpen(false)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if back.Visible then
				show()
			end
		end
	end)
end

return Between
