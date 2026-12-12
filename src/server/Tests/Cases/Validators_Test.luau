--!strict
-- Tests for Shared/Remotes/Validators: accepts good payloads, rejects bad ones.
return function(t)
	local Validators = require(game:GetService("ReplicatedStorage").Shared.Remotes.Validators)
	local expect = t.expect

	local function valid(name: string, payload: any): boolean
		local ok = (Validators :: any)[name](payload)
		return ok == true
	end

	-- Sell needs no payload; a nil payload is the correct request.
	t.test("sell accepts a nil payload", function()
		expect.truthy(valid("RequestSell", nil))
	end)

	-- Sell with a payload is rejected, since it has no fields to read.
	t.test("sell rejects a payload", function()
		expect.falsy(valid("RequestSell", {}))
	end)

	-- A normal dig target is accepted.
	t.test("dig accepts a normal target id", function()
		expect.truthy(valid("RequestDig", { targetId = "ore_1" }))
	end)

	-- Dig with no table payload is rejected before any field access.
	t.test("dig rejects a non-table payload", function()
		expect.falsy(valid("RequestDig", "ore_1"))
	end)

	-- Empty ids are rejected.
	t.test("dig rejects an empty target id", function()
		expect.falsy(valid("RequestDig", { targetId = "" }))
	end)

	-- Boundary: 64 characters is the longest accepted id.
	t.test("buy accepts an id of exactly 64 characters", function()
		expect.truthy(valid("RequestBuy", { itemId = string.rep("a", 64) }))
	end)

	-- Boundary: 65 characters is rejected.
	t.test("buy rejects an id of 65 characters", function()
		expect.falsy(valid("RequestBuy", { itemId = string.rep("a", 65) }))
	end)

	-- Amounts must be whole numbers; a fraction is rejected.
	t.test("deposit rejects a fractional amount", function()
		expect.falsy(valid("RequestDeposit", { amount = 1.5 }))
	end)

	-- Zero is not a deposit.
	t.test("deposit rejects zero", function()
		expect.falsy(valid("RequestDeposit", { amount = 0 }))
	end)

	-- Negative amounts would let a client move cash the wrong way.
	t.test("withdraw rejects a negative amount", function()
		expect.falsy(valid("RequestWithdraw", { amount = -5 }))
	end)

	-- NaN fails every comparison, so it must be rejected explicitly.
	t.test("deposit rejects NaN", function()
		expect.falsy(valid("RequestDeposit", { amount = 0 / 0 }))
	end)

	-- Infinity is not a whole number in range.
	t.test("deposit rejects infinity", function()
		expect.falsy(valid("RequestDeposit", { amount = math.huge }))
	end)

	-- Boundary: the largest accepted amount is 1e12.
	t.test("deposit accepts the maximum amount", function()
		expect.truthy(valid("RequestDeposit", { amount = 1e12 }))
	end)

	-- Boundary: one above the maximum is rejected.
	t.test("deposit rejects an amount above the maximum", function()
		expect.falsy(valid("RequestDeposit", { amount = 1e12 + 1 }))
	end)

	-- Slot 1 is the first valid slot.
	t.test("place gunman accepts slot 1", function()
		expect.truthy(valid("RequestPlaceGunman", { gunmanUid = "g1", slot = 1 }))
	end)

	-- Slot 13 is past the 12-slot cap.
	t.test("place gunman rejects slot 13", function()
		expect.falsy(valid("RequestPlaceGunman", { gunmanUid = "g1", slot = 13 }))
	end)

	-- Slot 0 is not a slot index.
	t.test("place gunman rejects slot 0", function()
		expect.falsy(valid("RequestPlaceGunman", { gunmanUid = "g1", slot = 0 }))
	end)

	-- A steal target must be a positive user id.
	t.test("steal start rejects a zero user id", function()
		expect.falsy(valid("RequestStealStart", { targetUserId = 0 }))
	end)

	-- A valid user id is accepted.
	t.test("steal start accepts a positive user id", function()
		expect.truthy(valid("RequestStealStart", { targetUserId = 123456 }))
	end)

	-- Get returns the validator for a known name and nil for an unknown one.
	t.test("get returns nil for an unknown request name", function()
		expect.falsy(Validators.get("RequestTeleport"))
	end)

	-- Every request name in Names has a validator, so nothing is accepted unchecked.
	t.test("every request name has a validator", function()
		local Names = require(game:GetService("ReplicatedStorage").Shared.Remotes.Names)
		for _, name in Names.requests do
			expect.truthy(Validators.get(name))
		end
	end)
end
