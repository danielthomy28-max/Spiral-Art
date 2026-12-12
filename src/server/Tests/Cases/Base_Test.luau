--!strict
-- Tests for Server/Base/Base: income, the offline cap, slots, shop purchases, and the Vault.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Base = require(ServerScriptService.Server.Base.Base)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- Adds an owned Gunman to a fresh save. Returns the save.
	local function withGunman(data: any, id: string, uid: string, rarity: string)
		table.insert(data.gunmen, { uid = uid, id = id, rarity = rarity })
		return data
	end

	-- With no Gunmen placed, the base earns nothing.
	t.test("income is zero with no placed Gunmen", function()
		expect.equal(Base.incomePerSecond(PlayerDefaults.new(0)), 0)
	end)

	-- A Gunman that is owned but not placed earns nothing.
	t.test("unplaced Gunmen earn nothing", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		expect.equal(Base.incomePerSecond(data), 0)
	end)

	-- Scout (2 per second) plus Brawler on layer 2 (7 per second) is 9 per second.
	t.test("income adds up over placed Gunmen", function()
		local data = PlayerDefaults.new(0)
		withGunman(data, "gunman_scout", "g1", "Common")
		withGunman(data, "gunman_brawler", "g2", "Common")
		data.slots[1] = "g1"
		data.slots[2] = "g2"
		expect.equal(Base.incomePerSecond(data), 9)
	end)

	-- Ten seconds of a 2-per-second Scout banks 20 into the Vault.
	t.test("accrue banks income into the Vault", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		data.slots[1] = "g1"
		expect.equal(Base.accrue(data, 10, 7200), 20)
		expect.equal(data.vaultCash, 20)
		expect.equal(data.lastSeenUnix, 10)
	end)

	-- Time past the offline cap is lost: 10000 seconds banks only 7200 seconds of income.
	t.test("accrue caps the time it counts", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		data.slots[1] = "g1"
		expect.equal(Base.accrue(data, 10000, 7200), 14400)
		expect.equal(data.lastSeenUnix, 10000)
	end)

	-- Partial seconds are not counted: 10.9 seconds counts as 10.
	t.test("accrue counts whole seconds only", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		data.slots[1] = "g1"
		expect.equal(Base.accrue(data, 10.9, 7200), 20)
	end)

	-- No time passed means nothing is banked.
	t.test("accrue with no elapsed time banks nothing", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		data.slots[1] = "g1"
		expect.equal(Base.accrue(data, 0, 7200), 0)
		expect.equal(data.vaultCash, 0)
	end)

	-- A clock that reads earlier than the last visit must not bank negative income or move the timestamp back.
	t.test("accrue with a clock behind the last visit banks nothing", function()
		local data = withGunman(PlayerDefaults.new(100), "gunman_scout", "g1", "Common")
		data.slots[1] = "g1"
		expect.equal(Base.accrue(data, 50, 7200), 0)
		expect.equal(data.lastSeenUnix, 100)
	end)

	-- The first free slot is the lowest owned slot with nothing in it.
	t.test("firstFreeSlot skips filled slots", function()
		local data = PlayerDefaults.new(0)
		data.slots[1] = "g1"
		data.slots[3] = "g2"
		expect.equal(Base.firstFreeSlot(data), 2)
	end)

	-- When every owned slot is full there is no free slot.
	t.test("firstFreeSlot is nil when all owned slots are full", function()
		local data = PlayerDefaults.new(0)
		for slot = 1, data.slotCount do
			data.slots[slot] = "g" .. slot
		end
		expect.falsy(Base.firstFreeSlot(data))
	end)

	-- A placed Gunman takes the slot and is recorded as placed.
	t.test("place Gunman fills the slot", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		local ok, reason = Base.placeGunman(data, "g1", 1)
		expect.truthy(ok)
		expect.falsy(reason)
		expect.equal(data.slots[1], "g1")
	end)

	-- A Gunman the player does not own cannot be placed.
	t.test("place refuses a Gunman the player does not own", function()
		local data = PlayerDefaults.new(0)
		local ok, reason = Base.placeGunman(data, "ghost", 1)
		expect.falsy(ok)
		expect.equal(reason, "unknown_gunman")
	end)

	-- One Gunman cannot be in two slots at once.
	t.test("place refuses a Gunman already in a slot", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		Base.placeGunman(data, "g1", 1)
		local ok, reason = Base.placeGunman(data, "g1", 2)
		expect.falsy(ok)
		expect.equal(reason, "already_placed")
	end)

	-- Slots start at 4, so slot 5 is not yet owned.
	t.test("place refuses a slot the player does not own", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		local ok, reason = Base.placeGunman(data, "g1", 5)
		expect.falsy(ok)
		expect.equal(reason, "slot_out_of_range")
	end)

	-- Slot 0 does not exist.
	t.test("place refuses slot 0", function()
		local data = withGunman(PlayerDefaults.new(0), "gunman_scout", "g1", "Common")
		local ok, reason = Base.placeGunman(data, "g1", 0)
		expect.falsy(ok)
		expect.equal(reason, "slot_out_of_range")
	end)

	-- A slot that already holds a Gunman cannot take another.
	t.test("place refuses an occupied slot", function()
		local data = PlayerDefaults.new(0)
		withGunman(data, "gunman_scout", "g1", "Common")
		withGunman(data, "gunman_scout", "g2", "Common")
		Base.placeGunman(data, "g1", 1)
		local ok, reason = Base.placeGunman(data, "g2", 1)
		expect.falsy(ok)
		expect.equal(reason, "slot_occupied")
	end)

	-- Buying a Scout for exactly its 300 price spends the cash and adds the Gunman.
	t.test("buying a Scout spends its price and adds it", function()
		local data = PlayerDefaults.new(0)
		data.cash = 300
		local ok, reason = Base.buyGunman(data, "gunman_scout", "g1")
		expect.truthy(ok)
		expect.falsy(reason)
		expect.equal(data.cash, 0)
		expect.equal(#data.gunmen, 1)
		expect.equal(data.gunmen[1].rarity, "Common")
	end)

	-- One cash short is refused and nothing changes.
	t.test("buying a Gunman one cash short is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 299
		local ok, reason = Base.buyGunman(data, "gunman_scout", "g1")
		expect.falsy(ok)
		expect.equal(reason, "insufficient_cash")
		expect.equal(data.cash, 299)
		expect.equal(#data.gunmen, 0)
	end)

	-- The Brawler is on layer 2, so it is locked until the player reaches it.
	t.test("buying a Gunman from a locked layer is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 10000
		local ok, reason = Base.buyGunman(data, "gunman_brawler", "g1")
		expect.falsy(ok)
		expect.equal(reason, "layer_locked")
	end)

	-- An unknown Gunman id is refused.
	t.test("buying an unknown Gunman is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 10000
		local ok, reason = Base.buyGunman(data, "gunman_mystery", "g1")
		expect.falsy(ok)
		expect.equal(reason, "unknown_gunman_def")
	end)

	-- A uid already in use cannot be given to a new Gunman.
	t.test("buying with a duplicate uid is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 1000
		withGunman(data, "gunman_scout", "g1", "Common")
		local ok, reason = Base.buyGunman(data, "gunman_scout", "g1")
		expect.falsy(ok)
		expect.equal(reason, "duplicate_uid")
	end)

	-- The 5th slot costs 500, and buying it adds one slot.
	t.test("buying a slot spends its cost and adds one", function()
		local data = PlayerDefaults.new(0)
		data.cash = 500
		local ok, reason = Base.buySlot(data)
		expect.truthy(ok)
		expect.falsy(reason)
		expect.equal(data.cash, 0)
		expect.equal(data.slotCount, 5)
	end)

	-- One cash short of the 5th slot's 500 is refused.
	t.test("buying a slot one cash short is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 499
		local ok, reason = Base.buySlot(data)
		expect.falsy(ok)
		expect.equal(reason, "insufficient_cash")
		expect.equal(data.slotCount, 4)
	end)

	-- At 12 slots, no more can be bought.
	t.test("buying a slot past the maximum is refused", function()
		local data = PlayerDefaults.new(0)
		data.slotCount = 12
		data.cash = 1000000
		local ok, reason = Base.buySlot(data)
		expect.falsy(ok)
		expect.equal(reason, "max_slots")
	end)

	-- Depositing moves cash into the Vault.
	t.test("deposit moves cash into the Vault", function()
		local data = PlayerDefaults.new(0)
		data.cash = 100
		expect.truthy(Base.deposit(data, 40))
		expect.equal(data.cash, 60)
		expect.equal(data.vaultCash, 40)
	end)

	-- A deposit larger than the wallet is refused.
	t.test("deposit more than the wallet is refused", function()
		local data = PlayerDefaults.new(0)
		data.cash = 60
		local ok, reason = Base.deposit(data, 61)
		expect.falsy(ok)
		expect.equal(reason, "insufficient_cash")
		expect.equal(data.cash, 60)
	end)

	-- Zero is not a deposit.
	t.test("deposit of zero is refused", function()
		local ok, reason = Base.deposit(PlayerDefaults.new(0), 0)
		expect.falsy(ok)
		expect.equal(reason, "invalid_amount")
	end)

	-- Fractional amounts are refused; cash is whole numbers.
	t.test("deposit of a fraction is refused", function()
		local ok, reason = Base.deposit(PlayerDefaults.new(0), 1.5)
		expect.falsy(ok)
		expect.equal(reason, "invalid_amount")
	end)

	-- Withdrawing moves cash out of the Vault.
	t.test("withdraw moves cash out of the Vault", function()
		local data = PlayerDefaults.new(0)
		data.vaultCash = 50
		expect.truthy(Base.withdraw(data, 20))
		expect.equal(data.vaultCash, 30)
		expect.equal(data.cash, 20)
	end)

	-- Withdrawing more than the Vault holds is refused.
	t.test("withdraw more than the Vault is refused", function()
		local data = PlayerDefaults.new(0)
		data.vaultCash = 50
		local ok, reason = Base.withdraw(data, 51)
		expect.falsy(ok)
		expect.equal(reason, "insufficient_vault")
		expect.equal(data.vaultCash, 50)
	end)
end
