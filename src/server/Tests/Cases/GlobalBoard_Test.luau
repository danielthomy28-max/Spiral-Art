--!strict
-- Tests for Server/Game/GlobalBoard: what gets written to the global leaderboard store.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local GlobalBoard = require(ServerScriptService.Server.Game.GlobalBoard)
	local expect = t.expect

	-- A stand-in store that records every write, so tests don't touch DataStore.
	local function fakeStore()
		local saved: { [string]: number } = {}
		local store = {}
		function store.SetAsync(_, key: string, value: number)
			saved[key] = value
		end
		return store, saved
	end

	-- Each player has one entry, keyed by their user id.
	t.test("key is the user id as text", function()
		expect.equal(GlobalBoard.key(123456), "123456")
	end)

	-- A write stores the wealth under the player's key.
	t.test("write stores wealth under the player's key", function()
		local store, saved = fakeStore()
		local ok, reason = GlobalBoard.write(store, 42, 900)
		expect.truthy(ok)
		expect.falsy(reason)
		expect.equal(saved["42"], 900)
	end)

	-- Fractions are dropped, so the score is always a whole number.
	t.test("write rounds wealth down to a whole number", function()
		local store, saved = fakeStore()
		GlobalBoard.write(store, 42, 12.9)
		expect.equal(saved["42"], 12)
	end)

	-- A negative balance is written as zero.
	t.test("write never stores a negative score", function()
		local store, saved = fakeStore()
		GlobalBoard.write(store, 42, -5)
		expect.equal(saved["42"], 0)
	end)

	-- No store means nothing is written, and the caller is told why.
	t.test("write without a store reports it and writes nothing", function()
		local ok, reason = GlobalBoard.write(nil, 42, 100)
		expect.falsy(ok)
		expect.equal(reason, "store unavailable")
	end)

	-- A failing store is reported, not raised, so one failed write can't break the server loop.
	t.test("write reports a store failure instead of raising", function()
		local store = {
			SetAsync = function()
				error("DataStore is down")
			end,
		}
		local ok, reason = GlobalBoard.write(store, 42, 100)
		expect.falsy(ok)
		expect.truthy(string.find(reason or "", "DataStore is down", 1, true))
	end)
end
