--!strict
-- Small tests for values that come from a player's device. Every one answers true or false and never errors.

export type Check = (value: unknown) -> boolean

local Check = {}

-- NaN is the only number that is not itself, and it slips through every < and >.
local function real(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

function Check.number(min: number, max: number): Check
	return function(value)
		return real(value) and (value :: number) >= min and (value :: number) <= max
	end
end

function Check.integer(min: number, max: number): Check
	local number = Check.number(min, max)
	return function(value)
		return number(value) and (value :: number) % 1 == 0
	end
end

function Check.string(longest: number): Check
	return function(value)
		return type(value) == "string" and #value <= longest and utf8.len(value) ~= nil
	end
end

function Check.boolean(value: unknown): boolean
	return type(value) == "boolean"
end

function Check.oneOf(list: { any }): Check
	return function(value)
		return value ~= nil and table.find(list, value) ~= nil
	end
end

function Check.optional(check: Check): Check
	return function(value)
		return value == nil or check(value)
	end
end

function Check.vector3(longest: number): Check
	return function(value)
		if typeof(value) ~= "Vector3" then
			return false
		end
		local v = value :: Vector3
		return real(v.X) and real(v.Y) and real(v.Z) and v.Magnitude <= longest
	end
end

-- Only a real instance inside a place the server trusts. A table that looks like one is refused.
function Check.instance(className: string, container: () -> Instance?): Check
	return function(value)
		if typeof(value) ~= "Instance" or not (value :: Instance):IsA(className) then
			return false
		end
		local inside = container()
		return inside ~= nil and (value :: Instance):IsDescendantOf(inside)
	end
end

-- The number of arguments has to be right too. Optional ones may be left out at the end.
function Check.all(checks: { Check }, count: number, values: { [number]: unknown }): boolean
	if count > #checks then
		return false
	end
	for i, check in checks do
		if not check(values[i]) then
			return false
		end
	end
	return true
end

return Check
