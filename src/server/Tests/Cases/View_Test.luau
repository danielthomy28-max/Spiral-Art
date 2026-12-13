--!strict
-- Tests for Server/Game/View: the state the client is shown.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local View = require(ServerScriptService.Server.Game.View)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- A new save shows the starter state: layer 1, four slots, no income, the Rookie Drill.
	t.test("new save shows the starter state", function()
		local view = View.of(PlayerDefaults.new(0))
		expect.equal(view.cash, 0)
		expect.equal(view.layerUnlocked, 1)
		expect.equal(view.slotCount, 4)
		expect.equal(view.placedCount, 0)
		expect.equal(view.drillName, "Rookie Drill")
	end)

	-- A fused drill shows its rarity in front of its name.
	t.test("equipped drill shows its rarity", function()
		local data = PlayerDefaults.new(0)
		data.drills[1].rarity = "Rare"
		expect.equal(View.of(data).drillName, "Rare Rookie Drill")
	end)

	-- The view holds a copy of the backpack, so changing the copy does not change the save.
	t.test("view copies the backpack", function()
		local data = PlayerDefaults.new(0)
		data.backpack.dirt = 3
		local view = View.of(data)
		view.backpack.dirt = 99
		expect.equal(data.backpack.dirt, 3)
		expect.equal(view.backpackCount, 3)
	end)
end
