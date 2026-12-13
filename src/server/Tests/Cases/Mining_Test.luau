--!strict
-- Tests for Server/Mining/Mining: which ore a dig gives and when a dig is refused.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Mining = require(ServerScriptService.Server.Mining.Mining)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Layer 1 bands (weights 60, 25, 10): dirt 0 to 0.6, clay 0.6 to 0.85, pebble 0.85 to 1.

	-- A roll of 0 digs the most common layer 1 ore.
	t.test("roll 0 digs dirt on layer 1", function()
		local data = PlayerDefaults.new(0)
		local ore, reason = Mining.dig(data, 1, 0)
		expect.equal(ore, "dirt")
		expect.falsy(reason)
		expect.equal(data.backpack.dirt, 1)
	end)

	-- A roll near 1 digs the rarest layer 1 ore.
	t.test("roll near 1 digs pebble on layer 1", function()
		local data = PlayerDefaults.new(0)
		expect.equal(Mining.dig(data, 1, 0.99), "pebble")
	end)

	-- The same roll always gives the same ore, so results can be replayed in tests.
	t.test("same roll gives the same ore", function()
		local a = PlayerDefaults.new(0)
		local b = PlayerDefaults.new(0)
		expect.equal(Mining.dig(a, 1, 0.7), Mining.dig(b, 1, 0.7))
	end)

	-- Digging a layer below your unlocked depth is refused and nothing is added.
	t.test("layer below unlocked depth is refused", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 1
		local ore, reason = Mining.dig(data, 2, 0)
		expect.falsy(ore)
		expect.equal(reason, "layer_locked")
		expect.equal(Mining.backpackCount(data), 0)
	end)

	-- Layer 0 does not exist, so it is refused like a locked layer.
	t.test("layer 0 is refused", function()
		local data = PlayerDefaults.new(0)
		local ore, reason = Mining.dig(data, 0, 0)
		expect.falsy(ore)
		expect.equal(reason, "layer_locked")
	end)

	-- A full backpack refuses the dig, and the last item still fits.
	t.test("full backpack refuses the dig", function()
		local data = PlayerDefaults.new(0)
		data.backpackCapacity = 2
		data.backpack = { dirt = 2 }
		local ore, reason = Mining.dig(data, 1, 0)
		expect.falsy(ore)
		expect.equal(reason, "backpack_full")
		expect.equal(data.backpack.dirt, 2)
	end)

	-- Boundary: one item below capacity still allows a dig.
	t.test("backpack one below capacity still accepts ore", function()
		local data = PlayerDefaults.new(0)
		data.backpackCapacity = 2
		data.backpack = { dirt = 1 }
		expect.equal(Mining.dig(data, 1, 0), "dirt")
		expect.equal(Mining.backpackCount(data), 2)
	end)

	-- Backpack count sums every stack.
	t.test("backpack count sums all stacks", function()
		local data = PlayerDefaults.new(0)
		data.backpack = { dirt = 3, clay = 4 }
		expect.equal(Mining.backpackCount(data), 7)
	end)

	-- The first dig is always allowed.
	t.test("first dig is ready", function()
		expect.truthy(Mining.digReady(nil, 0))
	end)

	-- A dig inside the cooldown is refused, and one at exactly the cooldown is allowed.
	t.test("dig inside the cooldown is refused", function()
		expect.falsy(Mining.digReady(10, 10 + Mining.DIG_COOLDOWN - 0.01))
		expect.truthy(Mining.digReady(10, 10 + Mining.DIG_COOLDOWN))
	end)

	-- A roll outside [0, 1) is a bug in the caller, so it is an error.
	t.test("roll of 1 is rejected", function()
		local data = PlayerDefaults.new(0)
		expect.throws(function()
			Mining.dig(data, 1, 1)
		end)
	end)
end
