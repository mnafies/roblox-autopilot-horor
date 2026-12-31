--!strict
-- An event for tables and functions, which a BindableEvent would copy.

local Signal = {}
Signal.__index = Signal

export type Signal<T...> = typeof(setmetatable({} :: { handlers: { [any]: (T...) -> () } }, Signal))

function Signal.new(): any
	return setmetatable({ handlers = {} }, Signal)
end

function Signal.Connect(self: any, handler: (...any) -> ()): () -> ()
	local key = {}
	self.handlers[key] = handler
	return function()
		self.handlers[key] = nil
	end
end

function Signal.Fire(self: any, ...: any)
	for _, handler in table.clone(self.handlers) do
		task.spawn(handler, ...)
	end
end

return Signal
