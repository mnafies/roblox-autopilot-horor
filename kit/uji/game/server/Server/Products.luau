--!strict
local Products: { [string]: (data: any) -> () } = {
	Confetti = function(data)
		data.confetti += 1
	end,
	Broken = function(data)
		data.confetti += 1000
		error("this grant fails halfway, on purpose")
	end,
}

return Products
