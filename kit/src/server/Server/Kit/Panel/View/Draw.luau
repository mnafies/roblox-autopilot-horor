--!strict
-- Draws what the server describes: numbers, rows, buttons, and forms. It knows nothing about any tab, so a new tab needs no
-- change here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kit = ReplicatedStorage:WaitForChild("Client"):WaitForChild("Kit")
local Ui = (require :: any)(kit:WaitForChild("Ui"))

local color, font, corner = Ui.theme.color, Ui.theme.font, Ui.theme.corner
local FEW = 5 -- options that are shown side by side; more open a list

local Draw = {}

-- Set by the main script.
Draw.press = function(_: any, _: { [string]: any }?) end
Draw.list = function(_: string, _: { { any } }, _: (any) -> ()) end

local function tone(name: string?): Color3?
	return if name == "good" then color.success elseif name == "bad" then color.danger else nil
end

function Draw.text(parent: Instance, props: { [string]: any }): TextLabel
	local label = Ui.new("TextLabel", {
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	}, nil)
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

local function wrap(parent: Instance, order: number, gap: number?): Frame
	local frame = Ui.new("Frame", { Name = "Buttons", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
	Ui.row(frame, gap or 8).Wraps = true
	return frame
end

function Draw.buttons(parent: Instance, list: { any })
	for i, item in list do
		Ui.button({ text = item.text, name = item.text, kind = item.kind or "primary", height = 44, order = i }, parent, function()
			Draw.press(item, nil)
		end)
	end
end

---------------------------------------------------------------- forms

local function box(parent: Instance, field: any, value: any): TextBox
	local item = Ui.new("TextBox", {
		Name = field.name, Text = tostring(value or ""), PlaceholderText = field.placeholder or "", PlaceholderColor3 = color.textMuted, BackgroundColor3 = color.buttonQuiet, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, Size = if field.kind == "number" then UDim2.fromOffset(130, 46) elseif field.long then UDim2.new(1, 0, 0, 84) else UDim2.fromOffset(260, 46),
		TextWrapped = field.long == true, MultiLine = false, TextYAlignment = if field.long then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, ClipsDescendants = true,
	}, parent)
	Ui.corner(item, corner.button)
	Ui.pad(item, 12, if field.long then 10 else 0)
	return item
end

-- Draws the fields and answers a function that reads what was filled in.
function Draw.fields(parent: Instance, fields: { any }, order: number): () -> { [string]: any }
	local values: { [string]: () -> any } = {}
	for i, field in fields do
		local frame = Ui.new("Frame", { Name = field.name, LayoutOrder = order + i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
		Ui.row(frame, 4, true)
		Draw.text(frame, { Text = field.label, TextSize = 16, TextColor3 = color.textMuted, LayoutOrder = 1 })
		local holder = wrap(frame, 2, 6)
		if field.kind == "choice" then
			local options = field.options
			local chosen = field.default
			if chosen == nil and options[1] then
				chosen = options[1][1]
			end
			if #options <= FEW then
				local buttons = {}
				local function show()
					for j, button in buttons do
						local on = options[j][1] == chosen
						Ui.paint(button, if on then "primary" else "quiet")
						button.Text = (if on then "✓ " else "") .. options[j][2]
					end
				end
				for j, option in options do
					buttons[j] = Ui.button({ text = option[2], name = tostring(option[1]), kind = "quiet", height = 44, order = j }, holder, function()
						chosen = option[1]
						show()
					end)
				end
				show()
			else
				local button: TextButton
				local function show()
					for _, option in options do
						if option[1] == chosen then
							button.Text = `{option[2]} …`
						end
					end
				end
				button = Ui.button({ text = "", name = "Pick", kind = "quiet", height = 46 }, holder, function()
					Draw.list(field.label, options, function(value)
						chosen = value
						show()
					end)
				end)
				show()
			end
			values[field.name] = function()
				return chosen
			end
		else
			local item = box(holder, field, field.default)
			values[field.name] = if field.kind == "number"
				then function()
					local number = math.clamp(math.floor(tonumber((string.gsub(item.Text, "[^%d%-]", ""))) or field.default or 0), field.min or 0, field.max or 1e9)
					item.Text = tostring(number)
					return number
				end
				else function()
					return string.sub(string.match(item.Text, "^%s*(.-)%s*$") or "", 1, field.max or 200)
				end
		end
	end
	return function()
		local result: { [string]: any } = {}
		for name, value in values do
			result[name] = value()
		end
		return result
	end
end

---------------------------------------------------------------- items

local function card(parent: Instance, order: number, mark: Color3?): Frame
	local frame = Ui.new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = color.buttonQuiet, BackgroundTransparency = 0.45 }, parent)
	Ui.corner(frame, corner.button)
	Ui.pad(frame, 12, 8)
	if mark then
		Ui.new("UIStroke", { Color = mark, Thickness = 2 }, frame) -- next to words that say the same
	end
	return frame
end

local function drawRow(parent: Instance, item: any, order: number, wide: boolean)
	local frame = card(parent, order, tone(item.tone))
	frame.Name = item.text
	local side = wide and item.buttons and #item.buttons <= 2
	local list = Ui.row(frame, 8, not side)
	list.HorizontalFlex = Enum.UIFlexAlignment.None
	local words = Ui.new("Frame", { LayoutOrder = 1, Size = UDim2.new(if side then 0 else 1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, frame)
	if side then
		Ui.new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, words)
	end
	Ui.row(words, 2, true)
	Draw.text(words, { Name = "Text", Text = item.text, FontFace = font.title, LayoutOrder = 1 })
	if item.note and item.note ~= "" then
		Draw.text(words, { Name = "Note", Text = item.note, TextSize = 16, TextColor3 = color.textMuted, LayoutOrder = 2 })
	end
	if item.buttons and #item.buttons > 0 then
		if side then
			local holder = Ui.new("Frame", { Name = "Buttons", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1 }, frame)
			Ui.row(holder, 8)
			Draw.buttons(holder, item.buttons)
		else
			Draw.buttons(wrap(frame, 2), item.buttons)
		end
	end
end

-- Several numbers next to each other share a line.
local function drawStats(parent: Instance, items: { any }, order: number)
	local frame = wrap(parent, order)
	frame.Name = "Stats"
	for i, item in items do
		local tile = card(frame, i, tone(item.tone))
		tile.Name, tile.Size, tile.AutomaticSize = item.label, UDim2.fromOffset(0, 0), Enum.AutomaticSize.XY
		Ui.new("UISizeConstraint", { MinSize = Vector2.new(130, 0) }, tile)
		Ui.row(tile, 0, true)
		for j, text in { item.label, item.value } do
			local label = Ui.new("TextLabel", { Text = text, LayoutOrder = j, AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextSize = if j == 1 then 15 else 20, TextColor3 = if j == 1 then color.textMuted else color.textMain, FontFace = if j == 1 then font.body else font.title }, tile)
			Ui.new("UISizeConstraint", { MaxSize = Vector2.new(300, math.huge) }, label)
		end
	end
end

function Draw.page(parent: Instance, page: any, wide: boolean)
	local stats = {}
	for i, item in page.items do
		if item.type == "stat" then
			table.insert(stats, item)
			local after = page.items[i + 1]
			if not after or after.type ~= "stat" then
				drawStats(parent, stats, i * 100)
				stats = {}
			end
		elseif item.type == "head" then
			Draw.text(parent, { Name = "Head", Text = item.text, FontFace = font.title, TextSize = 20, LayoutOrder = i * 100 })
		elseif item.type == "text" then
			Draw.text(parent, { Name = "Line", Text = (if item.tone == "bad" then "! " else "") .. item.text, TextSize = 17, TextColor3 = tone(item.tone) or color.textMuted, LayoutOrder = i * 100 })
		elseif item.type == "row" then
			drawRow(parent, item, i * 100, wide)
		elseif item.type == "buttons" then
			if #item.buttons > 0 then
				Draw.buttons(wrap(parent, i * 100), item.buttons)
			end
		elseif item.type == "form" then
			local frame = card(parent, i * 100)
			frame.Name = "Form"
			Ui.row(frame, 10, true)
			local read = Draw.fields(frame, item.fields, 0)
			Ui.button({ text = item.button.text, name = item.button.text, height = 46, order = 1000 }, frame, function()
				Draw.press(item.button, read())
			end)
		end
	end
end

return Draw
