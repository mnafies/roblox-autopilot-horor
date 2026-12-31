--!strict
-- A bucket of tokens for each player. It fills at a steady pace, and may be emptied in one go: messages that a bad
-- connection held back arrive together, and that is no reason to refuse them.

local RateLimit = {}

export type Limit = (key: any, now: number?) -> boolean

-- The function it returns takes one token and answers true, or false when there is none left.
function RateLimit.new(perSecond: number, burst: number?): Limit
	local most = burst or math.max(perSecond * 2, 1)
	local buckets: { [any]: { tokens: number, at: number } } = {}
	return function(key, now)
		local time = now or os.clock()
		local bucket = buckets[key]
		if not bucket then
			for old, other in buckets do -- a bucket that is full again is the same as none; so players who left disappear
				if other.tokens + (time - other.at) * perSecond >= most then
					buckets[old] = nil
				end
			end
			bucket = { tokens = most, at = time }
			buckets[key] = bucket
		end
		bucket.tokens = math.min(most, bucket.tokens + (time - bucket.at) * perSecond)
		bucket.at = time
		if bucket.tokens < 1 then
			return false
		end
		bucket.tokens -= 1
		return true
	end
end

return RateLimit
