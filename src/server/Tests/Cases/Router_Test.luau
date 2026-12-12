--!strict
-- Tests for Server/Net/Router: the order of checks and what each outcome means.
-- Uses fake players and recording handlers, so no Roblox instances are needed.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Router = require(ServerScriptService.Server.Net.Router)
	local RateLimiter = require(ServerScriptService.Server.Net.RateLimiter)
	local expect = t.expect

	local function fakePlayer(userId: number)
		return { UserId = userId, Name = "player" .. userId }
	end

	-- Builds a router with a recording handler for each name and a limiter with the given limits.
	local function makeRouter(limits: { [string]: { capacity: number, refillPerSecond: number } })
		local calls: { { player: any, payload: any } } = {}
		local handlers = {
			RequestSell = function(player: any, payload: any)
				table.insert(calls, { player = player, payload = payload })
			end,
			RequestBuy = function(player: any, payload: any)
				table.insert(calls, { player = player, payload = payload })
			end,
		}
		local limiter = RateLimiter.new(function()
			return 0
		end, limits)
		local router = Router.new({ limiter = limiter, handlers = handlers })
		return router, calls
	end

	-- A name that is not in Names.requests is refused before anything else runs.
	t.test("unknown remote name is refused", function()
		local router, calls = makeRouter({})
		local outcome = router:dispatch(fakePlayer(1), "RequestTeleport", {})
		expect.equal(outcome, "unknown_remote")
		expect.equal(#calls, 0)
	end)

	-- A valid request runs its handler and reports ok.
	t.test("valid request runs the handler", function()
		local router, calls = makeRouter({ RequestBuy = { capacity = 5, refillPerSecond = 0 } })
		local outcome = router:dispatch(fakePlayer(1), "RequestBuy", { itemId = "drill_mk1" })
		expect.equal(outcome, "ok")
		expect.equal(#calls, 1)
		expect.equal(calls[1].payload.itemId, "drill_mk1")
	end)

	-- A bad payload is reported as invalid and the handler never runs.
	t.test("invalid payload is refused and the handler does not run", function()
		local router, calls = makeRouter({ RequestBuy = { capacity = 5, refillPerSecond = 0 } })
		local outcome, reason = router:dispatch(fakePlayer(1), "RequestBuy", { itemId = "" })
		expect.equal(outcome, "invalid")
		expect.truthy(reason)
		expect.equal(#calls, 0)
	end)

	-- Once a player is out of tokens, further requests are refused.
	t.test("rate-limited request is refused", function()
		local router, calls = makeRouter({ RequestSell = { capacity = 1, refillPerSecond = 0 } })
		local player = fakePlayer(1)
		expect.equal(router:dispatch(player, "RequestSell", nil), "ok")
		expect.equal(router:dispatch(player, "RequestSell", nil), "rate_limited")
		expect.equal(#calls, 1)
	end)

	-- The rate limit is checked before the payload, so a flood of bad payloads
	-- still hits the limit instead of costing the server validation work forever.
	t.test("rate limit is checked before validation", function()
		local router = makeRouter({ RequestBuy = { capacity = 1, refillPerSecond = 0 } })
		local player = fakePlayer(1)
		expect.equal(router:dispatch(player, "RequestBuy", { itemId = "" }), "invalid")
		expect.equal(router:dispatch(player, "RequestBuy", { itemId = "" }), "rate_limited")
	end)

	-- Each player has their own budget, so one player cannot block another.
	t.test("players are limited separately", function()
		local router, calls = makeRouter({ RequestSell = { capacity = 1, refillPerSecond = 0 } })
		expect.equal(router:dispatch(fakePlayer(1), "RequestSell", nil), "ok")
		expect.equal(router:dispatch(fakePlayer(2), "RequestSell", nil), "ok")
		expect.equal(#calls, 2)
	end)

	-- A handler that throws is contained and reported, not propagated to the caller.
	t.test("handler error is contained and reported", function()
		local handlers = {
			RequestBuy = function()
				error("boom")
			end,
		}
		local limiter = RateLimiter.new(function()
			return 0
		end, { RequestBuy = { capacity = 5, refillPerSecond = 0 } })
		local router = Router.new({ limiter = limiter, handlers = handlers })
		local outcome, detail = router:dispatch(fakePlayer(1), "RequestBuy", { itemId = "drill" })
		expect.equal(outcome, "handler_error")
		expect.truthy(string.find(tostring(detail), "boom", 1, true))
	end)

	-- A known name with no handler is refused as unknown, not run as a no-op.
	t.test("known name with no handler is refused", function()
		local limiter = RateLimiter.new(function()
			return 0
		end, { RequestBuy = { capacity = 5, refillPerSecond = 0 } })
		local router = Router.new({ limiter = limiter, handlers = {} })
		expect.equal(router:dispatch(fakePlayer(1), "RequestBuy", { itemId = "drill" }), "unknown_remote")
	end)
end
