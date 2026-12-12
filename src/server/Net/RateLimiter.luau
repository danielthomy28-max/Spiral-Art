--!strict
-- Token bucket rate limiter, one bucket per (key, remote name).
-- A bucket holds up to `capacity` tokens and refills at `refillPerSecond`.
-- Each allowed request spends one token. The clock is injected for tests.

export type Limit = { capacity: number, refillPerSecond: number }

export type RateLimiter = {
	allow: (self: RateLimiter, key: string, name: string) -> boolean,
	reset: (self: RateLimiter, key: string) -> (),
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

-- `limits` maps each remote name to its Limit. A name with no limit is always denied.
function RateLimiter.new(now: () -> number, limits: { [string]: Limit }): RateLimiter
	local self = setmetatable({}, RateLimiter)
	self._now = now
	self._limits = limits
	self._buckets = {} :: { [string]: { tokens: number, last: number } }
	return self
end

function RateLimiter:allow(key: string, name: string): boolean
	local limit = self._limits[name]
	if limit == nil then
		return false
	end

	local bucketKey = key .. "|" .. name
	local t = self._now()
	local bucket = self._buckets[bucketKey]
	if bucket == nil then
		bucket = { tokens = limit.capacity, last = t }
		self._buckets[bucketKey] = bucket
	end

	local elapsed = math.max(0, t - bucket.last)
	bucket.tokens = math.min(limit.capacity, bucket.tokens + elapsed * limit.refillPerSecond)
	bucket.last = t

	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

-- Drops every bucket for a key, for example when the player leaves.
function RateLimiter:reset(key: string)
	local prefix = key .. "|"
	for bucketKey in self._buckets do
		if string.sub(bucketKey, 1, #prefix) == prefix then
			self._buckets[bucketKey] = nil
		end
	end
end

return RateLimiter
