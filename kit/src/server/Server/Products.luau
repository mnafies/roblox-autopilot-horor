--!strict
-- What each developer product gives. The names are the ones in Shared/Ids. A grant changes the save and must not wait.

local Products: { [string]: (data: any) -> () } = {
	-- Confetti = function(data)
	-- 	data.owned.Confetti = true
	-- end,
}

return Products
