--!strict
-- Tests for Server/Game/Actions: each player action, its success message, and its refusals.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Actions = require(ServerScriptService.Server.Game.Actions)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Digging an unknown spot is refused, and nothing is mined.
	t.test("dig refuses an unknown spot", function()
		local data = PlayerDefaults.new(0)
		local ok = Actions.dig(data, "L9_Z", 0)
		expect.falsy(ok)
		expect.equal(data.backpack.dirt, nil)
	end)

	-- A layer 1 spot yields one ore into the backpack.
	t.test("dig in an open layer adds one ore", function()
		local data = PlayerDefaults.new(0)
		local ok = Actions.dig(data, "L1_A", 0)
		expect.truthy(ok)
		expect.equal(require(game:GetService("ServerScriptService").Server.Mining.Mining).backpackCount(data), 1)
	end)

	-- Layer 2 stays closed until the layer 1 boss falls.
	t.test("dig refuses a locked layer", function()
		local data = PlayerDefaults.new(0)
		local ok, message = Actions.dig(data, "L2_A", 0)
		expect.falsy(ok)
		expect.truthy(string.find(message, "Defeat the boss", 1, true) ~= nil)
	end)

	-- A full backpack refuses the dig and tells the player to sell.
	t.test("dig refuses a full backpack", function()
		local data = PlayerDefaults.new(0)
		data.backpack.dirt = data.backpackCapacity
		local ok, message = Actions.dig(data, "L1_A", 0)
		expect.falsy(ok)
		expect.truthy(string.find(message, "Sell first", 1, true) ~= nil)
	end)

	-- Selling an empty backpack is refused.
	t.test("sell refuses an empty backpack", function()
		local ok = Actions.sell(PlayerDefaults.new(0))
		expect.falsy(ok)
	end)

	-- Two dirt sell for 2 cash total, and the backpack empties.
	t.test("sell turns the backpack into cash", function()
		local data = PlayerDefaults.new(0)
		data.backpack.dirt = 2
		local ok = Actions.sell(data)
		expect.truthy(ok)
		expect.equal(data.cash, 2)
		expect.equal(next(data.backpack), nil)
	end)

	-- The Mk I Auger costs 250, so 249 cash is not enough.
	t.test("buying a drill one cash short is refused", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2 -- the Auger is a layer 2 drill
		data.cash = 249
		local ok = Actions.buyDrill(data, "MkIAuger", "d1")
		expect.falsy(ok)
		expect.equal(data.cash, 249)
	end)

	-- Buying the Mk I Auger at 250 spends it and equips the new drill.
	t.test("buying a drill equips it", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 2 -- the Auger is a layer 2 drill
		data.cash = 250
		local ok = Actions.buyDrill(data, "MkIAuger", "d1")
		expect.truthy(ok)
		expect.equal(data.cash, 0)
		expect.equal(data.equippedDrillId, "d1")
	end)

	-- With every owned slot full, a Gunman is refused before any cash is spent.
	t.test("buying a Gunman with no free slot spends nothing", function()
		local data = PlayerDefaults.new(0)
		data.cash = 1000
		for slot = 1, data.slotCount do
			data.slots[slot] = "full" .. slot
		end
		local ok = Actions.buyGunman(data, "gunman_scout", "g1")
		expect.falsy(ok)
		expect.equal(data.cash, 1000)
		expect.equal(#data.gunmen, 0)
	end)

	-- A Gunman bought with a free slot is placed in the first empty slot.
	t.test("buying a Gunman places it in the first free slot", function()
		local data = PlayerDefaults.new(0)
		data.cash = 300
		data.slots[1] = "taken"
		local ok = Actions.buyGunman(data, "gunman_scout", "g1")
		expect.truthy(ok)
		expect.equal(data.slots[2], "g1")
	end)

	-- The 5th slot costs 500; with 499 the purchase is refused.
	t.test("buying a slot one cash short is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 499
		expect.falsy(Actions.buySlot(data))
		expect.equal(data.slotCount, 4)
	end)

	-- Depositing moves cash into the Vault and reports the amount.
	t.test("deposit moves cash into the Vault", function()
		local data = PlayerDefaults.new(0)
		data.cash = 50
		expect.truthy(Actions.deposit(data, 50))
		expect.equal(data.vaultCash, 50)
		expect.equal(data.cash, 0)
	end)

	-- Withdrawing more than the Vault holds is refused.
	t.test("withdraw refuses more than the Vault holds", function()
		local data = PlayerDefaults.new(0)
		data.vaultCash = 10
		expect.falsy(Actions.withdraw(data, 11))
		expect.equal(data.vaultCash, 10)
	end)
end
