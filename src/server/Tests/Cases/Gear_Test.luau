--!strict
-- Tests for Shared/Config/Gear: stat budgets stay within the rarity's budget and input is checked.
return function(t)
	local Gear = require(game:GetService("ReplicatedStorage").Shared.Config.Gear)
	local expect = t.expect

	local function sum(stats: { [string]: number }): number
		local total = 0
		for _, value in stats do
			total += value
		end
		return total
	end

	-- Equal rolls split the budget evenly, so every stat gets the same value.
	t.test("equal rolls give every stat the same value", function()
		local stats = Gear.rollStats("Rare", { 0.5, 0.5, 0.5, 0.5, 0.5 })
		local first = stats.DigPower
		for _, name in Gear.STATS do
			expect.equal(stats[name], first)
		end
	end)

	-- Total never exceeds the budget, whatever the rolls are.
	t.test("total never exceeds the rarity budget", function()
		local stats = Gear.rollStats("Legendary", { 0.9, 0.1, 0.3, 0.7, 0.5 })
		expect.truthy(sum(stats) <= Gear.BUDGET.Legendary)
	end)

	-- Rounding loses at most one point per stat, so the total stays close to the budget.
	t.test("total is within one point per stat of the budget", function()
		local stats = Gear.rollStats("Mythic", { 0.2, 0.4, 0.6, 0.8, 0.99 })
		expect.truthy(sum(stats) >= Gear.BUDGET.Mythic - #Gear.STATS)
	end)

	-- A strongly favored roll takes most of the budget.
	t.test("a high roll gets the largest share", function()
		local stats = Gear.rollStats("Epic", { 0.99, 0, 0, 0, 0 })
		expect.truthy(stats.DigPower > stats.DrillTime)
		expect.truthy(stats.DigPower >= 20)
	end)

	-- Every stat is present, so no stat is missing from the drill.
	t.test("every stat key is present", function()
		local stats = Gear.rollStats("Common", { 0.1, 0.2, 0.3, 0.4, 0.5 })
		for _, name in Gear.STATS do
			expect.truthy(stats[name] ~= nil)
		end
	end)

	-- A rarity with no budget is a config error.
	t.test("unknown rarity is rejected", function()
		expect.throws(function()
			Gear.rollStats("Divine", { 0.5, 0.5, 0.5, 0.5, 0.5 })
		end)
	end)

	-- Each stat needs its own roll.
	t.test("wrong number of rolls is rejected", function()
		expect.throws(function()
			Gear.rollStats("Common", { 0.5, 0.5 })
		end)
	end)

	-- A roll of exactly 1 is outside [0, 1).
	t.test("roll of 1 is rejected", function()
		expect.throws(function()
			Gear.rollStats("Common", { 1, 0.5, 0.5, 0.5, 0.5 })
		end)
	end)
end
