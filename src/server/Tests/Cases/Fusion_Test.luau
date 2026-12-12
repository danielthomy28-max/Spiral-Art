--!strict
-- Tests for Server/Economy/Fusion: rarity steps, finding a fusable set, and both fusions.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Fusion = require(ServerScriptService.Server.Economy.Fusion)
	local Base = require(ServerScriptService.Server.Base.Base)
	local Gunmen = require(game:GetService("ReplicatedStorage").Shared.Config.Gunmen)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Adds a drill to a save, with a Damage stat so the stat check is visible.
	local function addDrill(data: any, uid: string, id: string, rarity: string)
		table.insert(data.drills, { uid = uid, id = id, rarity = rarity, stats = { Damage = 1 } })
	end

	local function addGunman(data: any, uid: string, id: string, rarity: string)
		table.insert(data.gunmen, { uid = uid, id = id, rarity = rarity })
	end

	-- Each rarity fuses into the next, and Mythic is the top.
	t.test("next rarity steps up one tier", function()
		expect.equal(Fusion.nextRarity("Common"), "Uncommon")
		expect.equal(Fusion.nextRarity("Legendary"), "Mythic")
		expect.falsy(Fusion.nextRarity("Mythic"))
	end)

	-- Unknown rarities have no next tier.
	t.test("unknown rarity has no next tier", function()
		expect.falsy(Fusion.nextRarity("Divine"))
	end)

	-- Two matching items are not enough.
	t.test("find refuses two matching items", function()
		local items = {
			{ uid = "a", id = "Gear_x", rarity = "Rare" },
			{ uid = "b", id = "Gear_x", rarity = "Rare" },
		}
		expect.falsy(Fusion.findTriple(items))
	end)

	-- Items that differ in rarity do not count as a match.
	t.test("find does not mix rarities", function()
		local items = {
			{ uid = "a", id = "Gear_x", rarity = "Rare" },
			{ uid = "b", id = "Gear_x", rarity = "Rare" },
			{ uid = "c", id = "Gear_x", rarity = "Epic" },
		}
		expect.falsy(Fusion.findTriple(items))
	end)

	-- Mythic items are never picked for fusion.
	t.test("find skips Mythic items", function()
		local items = {
			{ uid = "a", id = "Gear_x", rarity = "Mythic" },
			{ uid = "b", id = "Gear_x", rarity = "Mythic" },
			{ uid = "c", id = "Gear_x", rarity = "Mythic" },
		}
		expect.falsy(Fusion.findTriple(items))
	end)

	-- Three matching items are found, in their order.
	t.test("find returns three matching uids", function()
		local items = {
			{ uid = "a", id = "Gear_x", rarity = "Rare" },
			{ uid = "b", id = "Gear_y", rarity = "Rare" },
			{ uid = "c", id = "Gear_x", rarity = "Rare" },
			{ uid = "d", id = "Gear_x", rarity = "Rare" },
		}
		local uids = Fusion.findTriple(items)
		expect.truthy(uids)
		expect.equal(uids[1], "a")
		expect.equal(uids[2], "c")
		expect.equal(uids[3], "d")
	end)

	-- Three drills become one drill of the next rarity, and the three are removed.
	t.test("fusing drills consumes three and adds one of the next rarity", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "d1", "Gear_x", "Common")
		addDrill(data, "d2", "Gear_x", "Common")
		addDrill(data, "d3", "Gear_x", "Common")
		local before = #data.drills
		local ok = Fusion.fuseDrills(data, { "d1", "d2", "d3" }, "new", function()
			return 0.5
		end)
		expect.truthy(ok)
		expect.equal(#data.drills, before - 2)
		local result = data.drills[#data.drills]
		expect.equal(result.uid, "new")
		expect.equal(result.rarity, "Uncommon")
		expect.truthy(result.stats.Damage ~= nil)
	end)

	-- Fusing the equipped drill moves the equip to the result.
	t.test("fusing an equipped drill equips the result", function()
		local data = PlayerDefaults.new(0)
		data.equippedDrillId = "d1"
		addDrill(data, "d1", "Gear_x", "Common")
		addDrill(data, "d2", "Gear_x", "Common")
		addDrill(data, "d3", "Gear_x", "Common")
		Fusion.fuseDrills(data, { "d1", "d2", "d3" }, "new", function()
			return 0.5
		end)
		expect.equal(data.equippedDrillId, "new")
	end)

	-- Fusing two items of different ids is refused and nothing changes.
	t.test("fusing a mismatched set is refused", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "d1", "Gear_x", "Common")
		addDrill(data, "d2", "Gear_x", "Common")
		addDrill(data, "d3", "Gear_y", "Common")
		local before = #data.drills
		local ok, reason = Fusion.fuseDrills(data, { "d1", "d2", "d3" }, "new", function()
			return 0.5
		end)
		expect.falsy(ok)
		expect.equal(reason, "mismatch")
		expect.equal(#data.drills, before)
	end)

	-- A set of fewer than three is refused.
	t.test("fusing two items is refused", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "d1", "Gear_x", "Common")
		addDrill(data, "d2", "Gear_x", "Common")
		local ok, reason = Fusion.fuseDrills(data, { "d1", "d2" }, "new", function()
			return 0.5
		end)
		expect.falsy(ok)
		expect.equal(reason, "wrong_count")
	end)

	-- A uid listed twice does not count as three items.
	t.test("fusing the same item twice is refused", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "d1", "Gear_x", "Common")
		local ok, reason = Fusion.fuseDrills(data, { "d1", "d1", "d1" }, "new", function()
			return 0.5
		end)
		expect.falsy(ok)
		expect.equal(reason, "duplicate_uid")
	end)

	-- Mythic cannot be fused.
	t.test("fusing Mythic drills is refused", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "d1", "Gear_x", "Mythic")
		addDrill(data, "d2", "Gear_x", "Mythic")
		addDrill(data, "d3", "Gear_x", "Mythic")
		local ok, reason = Fusion.fuseDrills(data, { "d1", "d2", "d3" }, "new", function()
			return 0.5
		end)
		expect.falsy(ok)
		expect.equal(reason, "max_rarity")
	end)

	-- A placed Gunman's slot holds the fused Gunman, and the income rises.
	t.test("fusing placed Gunmen puts the result in the slot and raises income", function()
		local data = PlayerDefaults.new(0)
		addGunman(data, "g1", "gunman_scout", "Common")
		addGunman(data, "g2", "gunman_scout", "Common")
		addGunman(data, "g3", "gunman_scout", "Common")
		data.slots[1] = "g1"
		local before = Base.incomePerSecond(data)
		local ok = Fusion.fuseGunmen(data, { "g1", "g2", "g3" }, "new")
		expect.truthy(ok)
		expect.equal(data.slots[1], "new")
		expect.equal(data.slots[2], nil)
		expect.equal(#data.gunmen, 1)
		expect.truthy(Base.incomePerSecond(data) > before)
		expect.equal(
			Base.incomePerSecond(data),
			Gunmen.income(Gunmen.get("gunman_scout") :: Gunmen.GunmanDef, "Uncommon")
		)
	end)
end
