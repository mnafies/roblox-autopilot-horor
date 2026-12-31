--!strict
-- A drawing of the keyboard or gamepad with the used keys lit, for the Controls page.

local Ui = require("./Ui")

local DevicePicture = {}

local ROWS = { "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM" }
local PAD: { [string]: { number } } = { -- place and size, in a field of 300 by 120
	ButtonL2 = { 62, 8, 34 }, ButtonL1 = { 62, 24, 40 }, ButtonR2 = { 238, 8, 34 }, ButtonR1 = { 238, 24, 40 },
	DPadUp = { 62, 52, 18 }, DPadDown = { 62, 88, 18 }, DPadLeft = { 44, 70, 18 }, DPadRight = { 80, 70, 18 },
	Thumbstick1 = { 112, 92, 26 }, Thumbstick2 = { 188, 92, 26 }, ButtonL3 = { 112, 92, 14 }, ButtonR3 = { 188, 92, 14 },
	ButtonY = { 238, 50, 20 }, ButtonA = { 238, 90, 20 }, ButtonX = { 218, 70, 20 }, ButtonB = { 258, 70, 20 },
}

-- used: KeyCode name to the words for it.
function DevicePicture.draw(device: string, used: { [string]: string }, parent: Instance): Frame
	local color = Ui.theme.color
	local frame = Ui.new("Frame", { Name = "Picture", Size = UDim2.fromOffset(300, 120), BackgroundTransparency = 1 }, parent)
	local function key(name: string, x: number, y: number, width: number, height: number, round: number)
		local lit = used[name] ~= nil
		local item = Ui.new("TextLabel", {
			Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height), BackgroundTransparency = 0,
			BackgroundColor3 = if lit then color.buttonPrimary else color.buttonQuiet, TextColor3 = if lit then color.buttonPrimaryText else color.textMuted,
			TextSize = 13, FontFace = Ui.theme.font.title,
			-- the letters on this player's own keyboard
			Text = if device == "Keyboard" then Ui.keyWords((Enum.KeyCode :: any)[name]) else "",
		}, frame)
		Ui.corner(item, round)
		if lit then
			Ui.new("UIStroke", { Thickness = 2, Color = color.textMain, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, item)
		end
	end
	if device == "Keyboard" then
		for r, row in ROWS do
			for i = 1, #row do
				key(string.sub(row, i, i), 4 + r * 10 + i * 27, r * 28 - 8, 24, 24, 5)
			end
		end
		key("Space", 150, 104, 130, 22, 5)
		key("LeftShift", 23, 76, 46, 24, 5)
	else
		for name, spot in PAD do
			key(name, spot[1], spot[2], spot[3], if string.match(name, "[LR][12]$") then 12 else spot[3], 10)
		end
	end
	return frame
end

return DevicePicture
