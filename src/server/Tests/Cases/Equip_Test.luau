--!strict
-- Tests for equipping the best drill: Economy.equipBest and the Actions wrapper.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Economy = require(ServerScriptService.Server.Economy.Economy)
	local Actions = require(ServerScriptService.Server.Game.Actions)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Adds a drill with the given Damage stat and returns its uid.
	local function addDrill(data: any, uid: string, damage: number)
		table.insert(data.drills, { uid = uid, id = "Gear_test", rarity = "Common", stats = { Damage = damage } })
		return uid
	end

	-- A new save starts with the Rookie Drill equipped, so there is nothing better yet.
	t.test("a new save already has its best drill equipped", function()
		local ok, reason = Economy.equipBest(PlayerDefaults.new(0))
		expect.falsy(ok)
		expect.equal(reason, "already_best")
	end)

	-- A drill with more Damage than the current one is equipped.
	t.test("a higher Damage drill is equipped", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "g1", 7)
		local ok = Economy.equipBest(data)
		expect.truthy(ok)
		expect.equal(data.equippedDrillId, "g1")
	end)

	-- A lower Damage drill does not replace the current one.
	t.test("a lower Damage drill is not equipped", function()
		local data = PlayerDefaults.new(0)
		data.equippedDrillId = "g1"
		addDrill(data, "g1", 9)
		addDrill(data, "g2", 3)
		local ok, reason = Economy.equipBest(data)
		expect.falsy(ok)
		expect.equal(reason, "already_best")
		expect.equal(data.equippedDrillId, "g1")
	end)

	-- Equal Damage goes to the newer drill, so a boss drop with no Damage stat still gets equipped.
	t.test("a tie goes to the newer drill", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "old", 0)
		addDrill(data, "new", 0)
		local ok = Economy.equipBest(data)
		expect.truthy(ok)
		expect.equal(data.equippedDrillId, "new")
	end)

	-- The action reports the equipped drill's name on success.
	t.test("equip action reports the drill it equipped", function()
		local data = PlayerDefaults.new(0)
		addDrill(data, "g1", 7)
		local ok, message = Actions.equipBest(data)
		expect.truthy(ok)
		expect.truthy(string.find(message, "Gear_test", 1, true) ~= nil)
	end)

	-- The action refuses when the best drill is already equipped.
	t.test("equip action refuses when already best", function()
		local ok = Actions.equipBest(PlayerDefaults.new(0))
		expect.falsy(ok)
	end)
end
