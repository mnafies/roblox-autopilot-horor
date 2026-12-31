--!strict
-- Every action of the game, for keyboard, gamepad and touch, made with the Input Action System. Players can change the keys.
-- The picture of a key always comes from Ui.key, so it is right for the device in use and the key that was chosen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.GameConfig)
local KeyRules = require(ReplicatedStorage.Shared.Kit.KeyRules)
local Settings = require("./Settings")
local Signal = require(ReplicatedStorage.Shared.Kit.Signal)

local Controls = {}
Controls.deviceChanged = Signal.new() -- ("Keyboard" | "Gamepad" | "Touch")
Controls.back = Signal.new() -- B on a gamepad, while a menu is open
Controls.menuChanged = Signal.new() -- (open: boolean)

local play = Instance.new("InputContext")
play.Name = "Play"
play.Priority = 1000
local menu = Instance.new("InputContext")
menu.Name = "Menu"
menu.Priority = 2000
menu.Sink = true
menu.Enabled = false

type Made = { input: InputAction, Keyboard: InputBinding, Gamepad: InputBinding, touch: InputBinding, handlers: { () -> () } }
local NO_KEY: Enum.KeyCode = (Enum.KeyCode :: any).Unknown
local actions: { [string]: Made } = {}
local menuOpen, capturing = false, false
local ownKey = "Settings"

local function binding(name: string, input: InputAction): InputBinding
	local item = Instance.new("InputBinding")
	item.Name = name
	item.Parent = input
	return item
end

for _, def in Config.actions do
	local input = Instance.new("InputAction")
	input.Name = def.name
	input.DisplayName = def.label
	input.Type = Enum.InputActionType.Bool
	local made: Made = { input = input, Keyboard = binding("Keyboard", input), Gamepad = binding("Gamepad", input), touch = binding("Touch", input), handlers = {} }
	actions[def.name] = made
	input.Pressed:Connect(function()
		-- With a menu open only the menu's own key works, so nothing happens behind it. On a gamepad not even that one: the
		-- same buttons move through the menu, and B closes it.
		if capturing or (menuOpen and (def.name ~= ownKey or Controls.device() == "Gamepad")) then
			return
		end
		for _, handler in made.handlers do
			task.spawn(handler)
		end
	end)
	input.Parent = play
end

local back = Instance.new("InputAction")
back.Name = "Back"
back.Type = Enum.InputActionType.Bool
binding("Gamepad", back).KeyCode = Enum.KeyCode.ButtonB
back.Parent = menu
back.Pressed:Connect(function()
	if not capturing then
		Controls.back:Fire()
	end
end)
Controls.backAction = back

local function codeOf(name: string?): Enum.KeyCode
	local worked, code = pcall(function()
		return (Enum.KeyCode :: any)[name or "Unknown"]
	end)
	return if worked then code else NO_KEY
end

local function applyKeys()
	for _, def in Config.actions do
		local made = actions[def.name]
		made.Keyboard.KeyCode = codeOf(KeyRules.current(def, "Keyboard", Settings.get("Keyboard")))
		made.Gamepad.KeyCode = codeOf(KeyRules.current(def, "Gamepad", Settings.get("Gamepad")))
	end
end

function Controls.has(name: string): boolean
	return actions[name] ~= nil
end

function Controls.on(name: string, handler: () -> ())
	local made = actions[name]
	if made then
		table.insert(made.handlers, handler)
	end
end

function Controls.action(name: string): InputAction
	return actions[name].input
end

-- The on-screen button of an action.
function Controls.setTouchButton(name: string, button: GuiButton)
	actions[name].touch.UIButton = button
end

-- own: the action that opened it and may close it again.
function Controls.setMenuOpen(open: boolean, own: string?)
	menuOpen, ownKey = open, own or "Settings"
	menu.Enabled = open
	Controls.menuChanged:Fire(open)
end

function Controls.device(): string
	local preferred = UserInputService.PreferredInput
	return if preferred == Enum.PreferredInput.Touch then "Touch" elseif preferred == Enum.PreferredInput.KeyboardAndMouse then "Keyboard" else "Gamepad"
end

-- Waits for one key of the device in use. onKey answers whether this key is fine; if not, it goes on waiting.
-- Escape and B stop it, like everywhere else. Returns a function that stops it too.
function Controls.capture(device: string, onKey: (key: string) -> boolean, onStop: () -> ()): () -> ()
	capturing = true
	local connection: RBXScriptConnection
	local function stop()
		if connection.Connected then
			connection:Disconnect()
			task.delay(0.1, function() -- the same press should not also use its action
				capturing = false
			end)
			onStop()
		end
	end
	connection = UserInputService.InputBegan:Connect(function(input)
		local isPad = string.match(input.UserInputType.Name, "^Gamepad") ~= nil
		if input.KeyCode == NO_KEY then
			return
		elseif input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Escape then
			stop()
		elseif isPad == (device == "Gamepad") and onKey(input.KeyCode.Name) then
			stop()
		end
	end)
	return stop
end

function Controls.problem(device: string, name: string, key: string): KeyRules.Problem?
	return KeyRules.problem(Config.actions :: any, device, Settings.get(device), name, key)
end

function Controls.rebind(device: string, name: string, key: string)
	Settings.set(device, KeyRules.with(Config.actions :: any, device, Settings.get(device), name, key))
end

function Controls.start()
	Settings.use({ "Keyboard", "Gamepad" }, applyKeys)
	local scripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
	play.Parent, menu.Parent = scripts, scripts
	local last = Controls.device()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		local now = Controls.device()
		if now ~= last then
			last = now
			Controls.deviceChanged:Fire(now)
		end
	end)
	Settings.use({ "CameraSpeed" }, function()
		UserInputService.MouseDeltaSensitivity = Settings.get("CameraSpeed")
	end)
end

return Controls
