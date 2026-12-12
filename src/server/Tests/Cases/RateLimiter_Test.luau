--!strict
-- Tests for Server/Net/RateLimiter: bursts, refill, isolation, and clock edge cases.
return function(t)
	local RateLimiter = require(game:GetService("ServerScriptService").Server.Net.RateLimiter)
	local expect = t.expect

	-- A controllable clock for each case.
	local function makeClock(start: number)
		local clock = { now = start }
		return clock, function()
			return clock.now
		end
	end

	-- Allows a burst up to capacity, then denies until refill.
	t.test("allows a burst up to capacity then denies", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 2, refillPerSecond = 0 } })
		expect.truthy(rl:allow("p1", "Buy"))
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
	end)

	-- One token per second brings back one request after a second.
	t.test("refills one token per second", function()
		local clock, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 1 } })
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
		clock.now = 1
		expect.truthy(rl:allow("p1", "Buy"))
	end)

	-- Fractional refill: half a token is not enough for a request.
	t.test("half a token of refill is not enough", function()
		local clock, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 0.5 } })
		expect.truthy(rl:allow("p1", "Buy"))
		clock.now = 1
		expect.falsy(rl:allow("p1", "Buy"))
		clock.now = 2
		expect.truthy(rl:allow("p1", "Buy"))
	end)

	-- Idle time never builds up more than one burst.
	t.test("long idle time does not exceed capacity", function()
		local clock, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 2, refillPerSecond = 1 } })
		clock.now = 10000
		expect.truthy(rl:allow("p1", "Buy"))
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
	end)

	-- One player running out does not affect another player.
	t.test("players have separate buckets", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 0 } })
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
		expect.truthy(rl:allow("p2", "Buy"))
	end)

	-- The same player has separate buckets per remote name.
	t.test("remotes have separate buckets for one player", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, {
			Buy = { capacity = 1, refillPerSecond = 0 },
			Sell = { capacity = 1, refillPerSecond = 0 },
		})
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
		expect.truthy(rl:allow("p1", "Sell"))
	end)

	-- A remote with no limit is always denied, so it can never slip through.
	t.test("name without a limit is denied", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, {})
		expect.falsy(rl:allow("p1", "Teleport"))
	end)

	-- Reset gives a player a full bucket again, for example after they leave.
	t.test("reset restores a full bucket", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 0 } })
		expect.truthy(rl:allow("p1", "Buy"))
		expect.falsy(rl:allow("p1", "Buy"))
		rl:reset("p1")
		expect.truthy(rl:allow("p1", "Buy"))
	end)

	-- Reset only clears the one player, not others.
	t.test("reset leaves other players alone", function()
		local _, now = makeClock(0)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 0 } })
		rl:allow("p1", "Buy")
		rl:allow("p2", "Buy")
		rl:reset("p1")
		expect.falsy(rl:allow("p2", "Buy"))
	end)

	-- A clock that runs backwards must not grant free tokens or go negative.
	t.test("clock moving backwards grants nothing", function()
		local clock, now = makeClock(10)
		local rl = RateLimiter.new(now, { Buy = { capacity = 1, refillPerSecond = 1 } })
		expect.truthy(rl:allow("p1", "Buy"))
		clock.now = 5
		expect.falsy(rl:allow("p1", "Buy"))
	end)
end
