--!strict
-- Tests for Server/Economy/Economy: selling ore and buying drills.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Economy = require(ServerScriptService.Server.Economy.Economy)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Selling an empty backpack earns nothing and changes nothing.
	t.test("selling an empty backpack earns nothing", function()
		local data = PlayerDefaults.new(0)
		expect.equal(Economy.sell(data), 0)
		expect.equal(data.cash, 0)
	end)

	-- Two dirt (1 each) and one clay (3) is 5 cash, and the backpack empties.
	t.test("selling adds the total to cash and empties the backpack", function()
		local data = PlayerDefaults.new(0)
		data.backpack = { dirt = 2, clay = 1 }
		expect.equal(Economy.sell(data), 5)
		expect.equal(data.cash, 5)
		expect.deepEqual(data.backpack, {})
	end)

	-- Selling adds to existing cash rather than replacing it.
	t.test("selling adds to existing cash", function()
		local data = PlayerDefaults.new(0)
		data.cash = 100
		data.backpack = { dirt = 1 }
		Economy.sell(data)
		expect.equal(data.cash, 101)
	end)

	-- A backpack that holds an unknown ore is corrupt data; selling must stop, not guess.
	t.test("selling an unknown ore is rejected", function()
		local data = PlayerDefaults.new(0)
		data.backpack = { mythril = 1 }
		expect.throws(function()
			Economy.sell(data)
		end)
	end)

	-- Buying Mk I Auger (250) with enough cash: cash drops and the new drill is equipped.
	t.test("buying a drill spends cash and equips it", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2
		data.cash = 300
		local ok, reason = Economy.buyDrill(data, "MkIAuger", "auger1")
		expect.truthy(ok)
		expect.falsy(reason)
		expect.equal(data.cash, 50)
		expect.equal(data.equippedDrillId, "auger1")
		expect.equal(#data.drills, 2)
	end)

	-- Exactly enough cash is enough: the price is 250 and cash is 250.
	t.test("buying with exactly the price succeeds", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2
		data.cash = 250
		expect.truthy(Economy.buyDrill(data, "MkIAuger", "auger1"))
		expect.equal(data.cash, 0)
	end)

	-- One cash short is refused, and nothing changes.
	t.test("buying one cash short is refused and changes nothing", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2
		data.cash = 249
		local ok, reason = Economy.buyDrill(data, "MkIAuger", "auger1")
		expect.falsy(ok)
		expect.equal(reason, "insufficient_cash")
		expect.equal(data.cash, 249)
		expect.equal(#data.drills, 1)
	end)

	-- A drill from a deeper layer cannot be bought until that layer is unlocked.
	t.test("drill from a locked layer is refused", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2
		data.cash = 10000
		local ok, reason = Economy.buyDrill(data, "MkIISpiralBore", "bore1")
		expect.falsy(ok)
		expect.equal(reason, "layer_locked")
	end)

	-- Each drill type can be owned once.
	t.test("owning a drill type twice is refused", function()
		local data = PlayerDefaults.new(0)
		local ok, reason = Economy.buyDrill(data, "RookieDrill", "dup")
		expect.falsy(ok)
		expect.equal(reason, "already_owned")
	end)

	-- An unknown drill id is refused rather than creating a broken item.
	t.test("unknown drill id is refused", function()
		local data = PlayerDefaults.new(0)
		local ok, reason = Economy.buyDrill(data, "LaserDrill", "x")
		expect.falsy(ok)
		expect.equal(reason, "unknown_drill")
	end)

	-- Reusing an existing drill uid would make two drills indistinguishable.
	t.test("reusing an existing drill uid is refused", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2
		data.cash = 1000
		local ok, reason = Economy.buyDrill(data, "MkIAuger", "starter")
		expect.falsy(ok)
		expect.equal(reason, "duplicate_uid")
	end)
end
