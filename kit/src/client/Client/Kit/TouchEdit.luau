--!strict
-- Lets players on a phone put their buttons where they like: drag to move, tap and use + and - for the size.

local UserInputService = game:GetService("UserInputService")

local Hud = require("./Hud")
local Settings = require("./Settings")
local Ui = require("./Ui")

local TouchEdit = {}

function TouchEdit.open(onDone: () -> ())
	local layer = Hud.touchLayer
	local shade = Ui.new("Frame", { Name = "Edit", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.6, Active = true, ZIndex = 5 }, layer)
	local tools = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, ZIndex = 8 }, shade)
	Ui.row(tools, 8)
	local connections: { RBXScriptConnection } = {}
	local chosen: string? = nil
	local own = table.clone(Settings.get("Touch"))

	local function store(name: string, x: number, y: number, size: number)
		own = table.clone(own)
		own[name] = { x = math.clamp(x, 0, 1), y = math.clamp(y, 0, 1), s = math.clamp(size, 0.7, 1.8) }
		Settings.set("Touch", own)
	end
	local function resize(amount: number)
		return function()
			local button = chosen and Hud.touchButtons[chosen]
			if chosen and button then
				local area = layer.AbsoluteSize
				local old = own[chosen]
				store(chosen, button.Position.X.Offset / area.X, button.Position.Y.Offset / area.Y, (if old then old.s else 1) + amount)
			end
		end
	end
	Ui.button({ text = "–", name = "Smaller", kind = "quiet", width = 48, order = 1 }, tools, resize(-0.1))
	Ui.button({ text = "+", name = "Bigger", kind = "quiet", width = 48, order = 2 }, tools, resize(0.1))
	Ui.button({ text = "Reset", kind = "quiet", order = 3 }, tools, function()
		own = {}
		Settings.set("Touch", own)
	end)
	Ui.button({ text = "Done", order = 4 }, tools, function()
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, button in Hud.touchButtons do
			button.ZIndex = 1
		end
		shade:Destroy()
		onDone()
	end)

	local dragging: { name: string, input: InputObject, offset: Vector2 }? = nil
	for name, button in Hud.touchButtons do
		button.ZIndex = 6
		table.insert(connections, button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				chosen = name
				dragging = { name = name, input = input, offset = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset) - Vector2.new(input.Position.X, input.Position.Y) }
			end
		end))
	end
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		local drag = dragging
		if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local spot = Vector2.new(input.Position.X, input.Position.Y) + drag.offset
			local old = own[drag.name]
			store(drag.name, spot.X / layer.AbsoluteSize.X, spot.Y / layer.AbsoluteSize.Y, if old then old.s else 1)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging.input or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil
		end
	end))
end

return TouchEdit
