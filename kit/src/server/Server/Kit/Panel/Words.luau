--!strict
-- Times and numbers in words.

local Words = {}

function Words.span(seconds: number): string
	if seconds < 90 then
		return `{math.max(0, math.round(seconds))} s`
	elseif seconds < 5400 then
		return `{math.round(seconds / 60)} min`
	elseif seconds < 129600 then
		return `{math.round(seconds / 3600)} h`
	end
	return `{math.round(seconds / 86400)} days`
end

function Words.ago(at: number): string
	return `{Words.span(os.time() - at)} ago`
end

function Words.left(at: number): string
	return `{Words.span(at - os.time())} left`
end

function Words.date(at: number): string
	return os.date("!%d %b %Y", at)
end

-- 12500 is "12,500".
function Words.number(value: number): string
	local text = string.format("%d", value)
	while true do
		local new, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
		text = new
		if count == 0 then
			return text
		end
	end
end

-- 1 is "1 coin", 2 is "2 coins".
function Words.count(value: number, thing: string): string
	return `{Words.number(value)} {thing}{if value == 1 then "" else "s"}`
end

return Words
