--!strict
-- Which key belongs to which action, and what stands in the way of a new one. Works with KeyCode names only.

export type Action = { name: string, keyboard: string?, gamepad: string? }
export type Binds = { [string]: string }
export type Problem = { kind: "Reserved" | "Taken" | "Wrong", by: string? }

local KeyRules = {}

-- Roblox keeps these for itself, or uses them to walk, look and talk.
KeyRules.RESERVED = {
	Keyboard = {
		"Escape", "F9", "F11", "F12", "Print", "Slash", "Tab", "Backquote", "BackSlash", "Backspace", "Return", "Space",
		"W", "A", "S", "D", "Up", "Down", "Left", "Right", "I", "O", "Unknown",
		"One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero",
	},
	Gamepad = { "ButtonStart", "ButtonSelect", "Thumbstick1", "Thumbstick2", "ButtonA", "ButtonR3", "Unknown" },
}

local function isGamepadKey(key: string): boolean
	return string.match(key, "^Button%u") ~= nil or string.match(key, "^DPad") ~= nil or string.match(key, "^Thumbstick") ~= nil
end

function KeyRules.default(action: Action, device: string): string?
	return if device == "Gamepad" then action.gamepad else action.keyboard
end

-- The key an action has now: the player's own, or the game's.
function KeyRules.current(action: Action, device: string, binds: Binds): string?
	return binds[action.name] or KeyRules.default(action, device)
end

function KeyRules.problem(actions: { Action }, device: string, binds: Binds, name: string, key: string): Problem?
	if isGamepadKey(key) ~= (device == "Gamepad") then
		return { kind = "Wrong" }
	end
	if table.find(KeyRules.RESERVED[device], key) then
		return { kind = "Reserved" }
	end
	for _, action in actions do
		if action.name ~= name and KeyRules.current(action, device, binds) == key then
			return { kind = "Taken", by = action.name }
		end
	end
	return nil
end

-- New binds with this key. If another action had it, that one gets the old key, so none is ever left without.
function KeyRules.with(actions: { Action }, device: string, binds: Binds, name: string, key: string): Binds
	local new = table.clone(binds)
	local mine: Action? = nil
	for _, action in actions do
		if action.name == name then
			mine = action
		end
	end
	if not mine then
		return new
	end
	local old = KeyRules.current(mine, device, binds)
	for _, action in actions do
		if action.name ~= name and KeyRules.current(action, device, binds) == key and old then
			new[action.name] = old
		end
	end
	new[name] = key
	for _, action in actions do -- only what differs from the game's own keys is worth saving
		if new[action.name] == KeyRules.default(action, device) then
			new[action.name] = nil
		end
	end
	return new
end

return KeyRules
