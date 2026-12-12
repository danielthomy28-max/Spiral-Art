--!strict
-- Tests for Shared/Config/Gunmen: income formula and the shop list.
return function(t)
	local Gunmen = require(game:GetService("ReplicatedStorage").Shared.Config.Gunmen)
	local expect = t.expect

	-- Scout: base 2, layer 1 (x1), Common (x1) gives 2 per second.
	t.test("Scout earns 2 per second at Common", function()
		expect.equal(Gunmen.income(Gunmen.get("gunman_scout") :: Gunmen.GunmanDef, "Common"), 2)
	end)

	-- Brawler: base 3, layer 2 (x2.5), Common (x1) is 7.5, rounded down to 7.
	t.test("Brawler earns 7 per second at Common, rounded down", function()
		expect.equal(Gunmen.income(Gunmen.get("gunman_brawler") :: Gunmen.GunmanDef, "Common"), 7)
	end)

	-- Brawler at Rare (x3) is 22.5, rounded down to 22.
	t.test("Brawler earns 22 per second at Rare, rounded down", function()
		expect.equal(Gunmen.income(Gunmen.get("gunman_brawler") :: Gunmen.GunmanDef, "Rare"), 22)
	end)

	-- A rarer Gunman of the same kind always earns at least as much.
	t.test("higher rarity earns more", function()
		local scout = Gunmen.get("gunman_scout") :: Gunmen.GunmanDef
		expect.truthy(Gunmen.income(scout, "Rare") > Gunmen.income(scout, "Common"))
	end)

	-- An unknown rarity is a config error.
	t.test("unknown rarity is rejected", function()
		expect.throws(function()
			Gunmen.income(Gunmen.get("gunman_scout") :: Gunmen.GunmanDef, "Divine")
		end)
	end)

	-- Unknown ids return nil.
	t.test("get returns nil for an unknown id", function()
		expect.falsy(Gunmen.get("gunman_mystery"))
	end)

	-- Only shop Gunmen are listed as for sale, and each has a positive price.
	t.test("shop Gunmen have positive prices", function()
		for _, def in Gunmen.ALL do
			if def.shop then
				expect.truthy(def.price > 0)
			end
		end
	end)
end
