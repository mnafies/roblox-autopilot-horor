--!strict
-- Words for what is said and for every sound that matters, with an arrow to where it comes from. So the game can be finished
-- with the sound off, and a friend's sign is seen without looking at them.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Language = require("../Language")
local Settings = require("../Settings")
local Ui = require("../Ui")

local MOST = 3 -- lines at the same time
local AGAIN = 4 -- seconds before the same sound gets another line

local Captions = {}
Captions.log = {} :: { string } -- for tests

type Line = { frame: Frame, arrow: TextLabel, at: Vector3?, ends: number, text: string }
local lines: { Line } = {}
local last: { [string]: number } = {}

local gui = Ui.screen("KitCaptions", 60, Enum.ScreenInsets.DeviceSafeInsets)
gui:SetAttribute("KitKeep", true)
gui.AutoLocalize = false
local list = Ui.new("Frame", { Name = "Lines", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -92), Size = UDim2.fromScale(0.62, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, gui)
local rows = Ui.row(list, 6, true)
rows.HorizontalAlignment = Enum.HorizontalAlignment.Center
local scale = Ui.new("UIScale", {}, list)

local function remove(index: number)
	local line = table.remove(lines, index)
	if line then
		line.frame:Destroy()
	end
end

-- An arrow on the screen: up is ahead, down is behind you.
function Captions.arrow(at: Vector3, camera: CFrame): string
	local way = camera:PointToObjectSpace(at)
	if Vector2.new(way.X, way.Z).Magnitude < 3 then
		return "•"
	end
	local turn = math.deg(math.atan2(way.X, -way.Z)) -- 0 ahead, 90 right
	local ARROWS = { "↑", "↗", "→", "↘", "↓", "↙", "←", "↖" }
	return ARROWS[math.floor((turn + 22.5) / 45) % 8 + 1]
end

-- text: written in the game's own table of words. who: the name in front of something that is said. at: where a sound is.
function Captions.say(text: string, options: { who: string?, at: Vector3?, seconds: number?, subtitles: { [string]: string }? }?): Frame?
	local who, at = options and options.who, options and options.at
	table.insert(Captions.log, text)
	if #Captions.log > 30 then
		table.remove(Captions.log, 1)
	end
	if not Settings.get("Captions") or (last[text] and os.clock() - last[text] < AGAIN and not who) then
		return nil
	end
	last[text] = os.clock()
	if #lines >= MOST then
		remove(1)
	end
	local frame = Ui.new("Frame", { Name = "Line", AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.35 }, list)
	Ui.corner(frame, 6)
	Ui.pad(frame, 12, 5)
	Ui.row(frame, 8)
	local arrow = Ui.new("TextLabel", { Name = "Arrow", LayoutOrder = 1, Size = UDim2.fromOffset(20, 24), TextSize = 22, TextColor3 = Color3.new(1, 1, 1), Visible = at ~= nil, FontFace = Ui.theme.font.title }, frame)
	local selected = Language.track("SubtitleLanguage")
	local shown = (options and options.subtitles and options.subtitles[selected]) or Language.of(text, selected)
	local words = Ui.new("TextLabel", {
		Name = "Words", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = true, TextSize = 20, TextColor3 = Color3.new(1, 1, 1), RichText = false,
		Text = if who then `{who}: {shown}` elseif at then `[{shown}]` else shown,
	}, frame)
	Ui.new("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }, words)
	table.insert(lines, { frame = frame, arrow = arrow, at = at, ends = os.clock() + ((options and options.seconds) or 1.6 + utf8.len(text) :: number * 0.06), text = text })
	return frame
end

function Captions.dismiss(frame: Frame)
	for i, line in lines do
		if line.frame == frame then
			remove(i)
			return
		end
	end
end

function Captions.clear()
	while #lines > 0 do
		remove(1)
	end
end

function Captions.start()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Ui.onScreen(function()
		scale.Scale = Ui.scale()
	end)
	Settings.use({ "Captions" }, function()
		if not Settings.get("Captions") then
			Captions.clear()
		end
	end)
	RunService.PreRender:Connect(function()
		local camera, now = workspace.CurrentCamera, os.clock()
		for i = #lines, 1, -1 do
			local line = lines[i]
			if now > line.ends then
				remove(i)
			elseif line.at and camera then
				line.arrow.Text = Captions.arrow(line.at, camera.CFrame)
			end
		end
	end)
end

return Captions
