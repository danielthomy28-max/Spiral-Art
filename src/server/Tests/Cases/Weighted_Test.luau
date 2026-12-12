--!strict
-- Tests for Shared/Util/Weighted: band boundaries, input checks, and single entries.
return function(t)
	local Weighted = require(game:GetService("ReplicatedStorage").Shared.Util.Weighted)
	local expect = t.expect

	-- Weights 1 and 3 make bands of 25% and 75%.
	local entries = { { id = "A", weight = 1 }, { id = "B", weight = 3 } }

	-- A roll of 0 lands in the first band.
	t.test("roll 0 picks the first entry", function()
		expect.equal(Weighted.pick(entries, 0), "A")
	end)

	-- Just under 25% is still in the first band.
	t.test("roll just under the boundary picks the first entry", function()
		expect.equal(Weighted.pick(entries, 0.2499), "A")
	end)

	-- Exactly 25% starts the second band.
	t.test("roll exactly at the boundary picks the second entry", function()
		expect.equal(Weighted.pick(entries, 0.25), "B")
	end)

	-- The largest roll below 1 lands in the last band.
	t.test("roll near 1 picks the last entry", function()
		expect.equal(Weighted.pick(entries, 0.9999), "B")
	end)

	-- A single entry takes every roll.
	t.test("a single entry is always picked", function()
		local only = { { id = "solo", weight = 5 } }
		expect.equal(Weighted.pick(only, 0), "solo")
		expect.equal(Weighted.pick(only, 0.9999), "solo")
	end)

	-- Equal weights split evenly: the midpoint falls to the second entry.
	t.test("equal weights split the range evenly", function()
		local even = { { id = "X", weight = 1 }, { id = "Y", weight = 1 } }
		expect.equal(Weighted.pick(even, 0.49), "X")
		expect.equal(Weighted.pick(even, 0.5), "Y")
	end)

	-- Picking from nothing is an error, not a silent nil.
	t.test("empty list is rejected", function()
		expect.throws(function()
			Weighted.pick({}, 0)
		end)
	end)

	-- A roll of exactly 1 is outside [0, 1).
	t.test("roll of 1 is rejected", function()
		expect.throws(function()
			Weighted.pick(entries, 1)
		end)
	end)

	-- Negative rolls are rejected.
	t.test("negative roll is rejected", function()
		expect.throws(function()
			Weighted.pick(entries, -0.1)
		end)
	end)

	-- A zero weight would mean an entry can never be picked, which is a config bug.
	t.test("zero weight is rejected", function()
		expect.throws(function()
			Weighted.pick({ { id = "Z", weight = 0 } }, 0)
		end)
	end)
end
