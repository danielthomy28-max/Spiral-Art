--!strict
-- Tests for Config/Drops: totals, pick boundaries, and invalid input.
return function(t)
	local Drops = require(game:GetService("ReplicatedStorage").Shared.Config.Drops)
	local expect = t.expect

	-- The standard table is a probability distribution: it must total 100.
	t.test("standard drop table totals 100 percent", function()
		expect.near(Drops.totalChance(Drops.Standard), 100, 1e-9)
	end)

	-- A roll of 0 lands on the first outcome.
	t.test("roll 0 picks the first outcome", function()
		expect.equal(Drops.pick(Drops.Standard, 0), "None")
	end)

	-- Boundary: 44.999 is still inside the 45% "None" band.
	t.test("roll just below 45 still picks None", function()
		expect.equal(Drops.pick(Drops.Standard, 44.999), "None")
	end)

	-- Boundary: exactly 45 starts the 30% "Common" band.
	t.test("roll exactly 45 picks Common", function()
		expect.equal(Drops.pick(Drops.Standard, 45), "Common")
	end)

	-- The last 0.5% band is the Mythic result.
	t.test("roll at 99.9 picks Mythic", function()
		expect.equal(Drops.pick(Drops.Standard, 99.9), "Mythic")
	end)

	-- Each band's width equals its chance: Legendary covers 2.5 points of rolls.
	t.test("Legendary band is 2.5 points wide", function()
		-- Bands: None 0-45, Common 45-75, Rare 75-90, Epic 90-97, Legendary 97-99.5, Mythic 99.5-100.
		expect.equal(Drops.pick(Drops.Standard, 97), "Legendary")
		expect.equal(Drops.pick(Drops.Standard, 99.49), "Legendary")
		expect.equal(Drops.pick(Drops.Standard, 99.5), "Mythic")
	end)

	-- Rolls outside [0, 100) are rejected, not silently mapped.
	t.test("roll of 100 is rejected", function()
		expect.throws(function()
			Drops.pick(Drops.Standard, 100)
		end)
	end)

	-- Negative rolls are rejected.
	t.test("negative roll is rejected", function()
		expect.throws(function()
			Drops.pick(Drops.Standard, -1)
		end)
	end)

	-- An empty table has nothing to pick, so it is an error.
	t.test("empty table is rejected", function()
		expect.throws(function()
			Drops.pick({}, 0)
		end)
	end)

	-- A table that totals less than 100 cannot cover high rolls; that must error, not guess.
	t.test("under-filled table errors on an uncovered roll", function()
		local short = { { result = "A", chance = 10 } }
		expect.throws(function()
			Drops.pick(short, 50)
		end)
	end)
end
