--!strict
-- Tests for Shared/Config/Ores: data sanity and the value formula.
return function(t)
	local Ores = require(game:GetService("ReplicatedStorage").Shared.Config.Ores)
	local expect = t.expect

	-- Ore ids are the keys of the backpack, so they must be unique.
	t.test("ore ids are unique", function()
		local seen = {}
		for _, ore in Ores.ALL do
			expect.falsy(seen[ore.id])
			seen[ore.id] = true
		end
	end)

	-- Every ore must use a rarity and layer that the config knows about.
	t.test("every ore has a known rarity and layer", function()
		for _, ore in Ores.ALL do
			expect.truthy(Ores.RARITY_MULTIPLIER[ore.rarity])
			expect.truthy(Ores.LAYER_MULTIPLIER[ore.layer])
		end
	end)

	-- Every layer must have at least one ore to dig.
	t.test("each MVP layer has ore", function()
		for layer = 1, 3 do
			expect.truthy(#Ores.inLayer(layer) > 0)
		end
	end)

	-- Dirt: common (x1) on layer 1 (x1), base 1, so it is worth 1.
	t.test("dirt is worth 1 cash", function()
		expect.equal(Ores.value(Ores.get("dirt")), 1)
	end)

	-- Clay: uncommon (x1.5), layer 1, base 2, so 3.
	t.test("clay is worth 3 cash", function()
		expect.equal(Ores.value(Ores.get("clay")), 3)
	end)

	-- Limestone: 3 base, uncommon 1.5, layer 2 multiplier 2.5 = 11.25, rounded down.
	t.test("limestone value rounds down to 11", function()
		expect.equal(Ores.value(Ores.get("limestone")), 11)
	end)

	-- Tin: rare (x3) on layer 3 (x6), base 8, so 144.
	t.test("tin is worth 144 cash", function()
		expect.equal(Ores.value(Ores.get("tin")), 144)
	end)

	-- Deeper ore is worth more than shallower ore of the same rarity.
	t.test("common ore is worth more in deeper layers", function()
		expect.truthy(Ores.value(Ores.get("iron")) > Ores.value(Ores.get("stone")))
		expect.truthy(Ores.value(Ores.get("stone")) > Ores.value(Ores.get("dirt")))
	end)

	-- Layer 2 holds exactly its three ores.
	t.test("layer 2 lists its three ores", function()
		expect.equal(#Ores.inLayer(2), 3)
	end)

	-- Unknown ids return nil rather than a broken ore.
	t.test("get returns nil for an unknown id", function()
		expect.falsy(Ores.get("mythril"))
	end)
end
