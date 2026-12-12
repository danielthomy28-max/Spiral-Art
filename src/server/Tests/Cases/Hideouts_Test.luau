--!strict
-- Tests for Server/Base/Hideouts: one plot per player, saved plots reused, and plots freed on leave.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Hideouts = require(ServerScriptService.Server.Base.Hideouts)
	local expect = t.expect

	-- A new server has every plot free.
	t.test("new state has no owners", function()
		local state = Hideouts.new(8)
		expect.equal(state.count, 8)
		expect.falsy(Hideouts.plotOf(state, 1))
	end)

	-- Plot counts must be positive whole numbers.
	t.test("zero plots is rejected", function()
		expect.throws(function()
			Hideouts.new(0)
		end)
	end)

	-- The first player gets the lowest plot.
	t.test("first claim takes plot 1", function()
		local state = Hideouts.new(8)
		expect.equal(Hideouts.claim(state, 100), 1)
		expect.equal(Hideouts.plotOf(state, 100), 1)
	end)

	-- Each player gets their own plot.
	t.test("second player gets the next plot", function()
		local state = Hideouts.new(8)
		Hideouts.claim(state, 100)
		expect.equal(Hideouts.claim(state, 200), 2)
	end)

	-- A player who asks again keeps the plot they have.
	t.test("claiming twice returns the same plot", function()
		local state = Hideouts.new(8)
		local first = Hideouts.claim(state, 100)
		expect.equal(Hideouts.claim(state, 100, 5), first)
	end)

	-- A saved plot that is still free is used.
	t.test("saved plot is used when free", function()
		local state = Hideouts.new(8)
		expect.equal(Hideouts.claim(state, 100, 5), 5)
	end)

	-- A saved plot taken by someone else falls back to the lowest free plot.
	t.test("saved plot taken by another player falls back", function()
		local state = Hideouts.new(8)
		Hideouts.claim(state, 200, 3)
		expect.equal(Hideouts.claim(state, 100, 3), 1)
	end)

	-- A saved plot outside the range is ignored.
	t.test("saved plot out of range is ignored", function()
		local state = Hideouts.new(8)
		expect.equal(Hideouts.claim(state, 100, 9), 1)
		expect.equal(Hideouts.claim(state, 200, 0), 2)
	end)

	-- A fractional saved plot is ignored.
	t.test("fractional saved plot is ignored", function()
		local state = Hideouts.new(8)
		expect.equal(Hideouts.claim(state, 100, 2.5), 1)
	end)

	-- Once every plot is taken, the next player gets nil.
	t.test("full server gives nil", function()
		local state = Hideouts.new(2)
		Hideouts.claim(state, 1)
		Hideouts.claim(state, 2)
		expect.falsy(Hideouts.claim(state, 3))
	end)

	-- Leaving frees the plot for the next player.
	t.test("release frees the plot for the next player", function()
		local state = Hideouts.new(2)
		Hideouts.claim(state, 1)
		Hideouts.claim(state, 2)
		expect.equal(Hideouts.release(state, 1), 1)
		expect.equal(Hideouts.claim(state, 3), 1)
	end)

	-- Releasing a player who holds no plot changes nothing.
	t.test("release of a player with no plot is a no-op", function()
		local state = Hideouts.new(2)
		Hideouts.claim(state, 1)
		expect.falsy(Hideouts.release(state, 99))
		expect.equal(Hideouts.plotOf(state, 1), 1)
	end)
end
