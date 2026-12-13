--!strict
-- Tests for Data/Migrations: current saves pass through, bad versions fail loudly.
return function(t)
	local Migrations = require(game:GetService("ServerScriptService").Server.Data.Migrations)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- A save already at the current version comes back unchanged.
	t.test("current-version save is returned unchanged", function()
		local save = PlayerDefaults.new(0)
		local out = Migrations.migrate(save)
		expect.equal(out.schemaVersion, Migrations.CURRENT_VERSION)
		expect.equal(out.cash, 0)
	end)

	-- A version 1 save gets the base slot count when it is migrated.
	t.test("version 1 save gains the default slot count", function()
		local save = PlayerDefaults.new(0)
		save.schemaVersion = 1
		save.slotCount = nil
		local out = Migrations.migrate(save)
		expect.equal(out.schemaVersion, Migrations.CURRENT_VERSION)
		expect.equal(out.slotCount, 4)
	end)

	-- A version 2 save keeps its fields and comes out at the current version without a Hideout.
	t.test("version 2 save keeps its fields and has no Hideout yet", function()
		local save = PlayerDefaults.new(0)
		save.schemaVersion = 2
		save.cash = 42
		local out = Migrations.migrate(save)
		expect.equal(out.schemaVersion, Migrations.CURRENT_VERSION)
		expect.equal(out.cash, 42)
		expect.falsy(out.hideout)
	end)

	-- A version 3 save gets the steal fields, and createdUnix 0 keeps it out of the new-player rule.
	t.test("version 3 save gains the steal fields", function()
		local save = PlayerDefaults.new(0)
		save.schemaVersion = 3
		save.createdUnix = nil
		save.robbedAt = nil
		save.protectedUntil = nil
		local out = Migrations.migrate(save)
		expect.equal(out.schemaVersion, Migrations.CURRENT_VERSION)
		expect.equal(out.createdUnix, 0)
		expect.equal(#out.robbedAt, 0)
		expect.equal(out.protectedUntil, 0)
	end)

	-- A save from a newer server must not be loaded: fields would be dropped.
	t.test("save from a newer schema version is rejected", function()
		local save = PlayerDefaults.new(0)
		save.schemaVersion = Migrations.CURRENT_VERSION + 1
		expect.throws(function()
			Migrations.migrate(save)
		end)
	end)

	-- A save with no version cannot be trusted.
	t.test("save without schemaVersion is rejected", function()
		expect.throws(function()
			Migrations.migrate({ cash = 5 })
		end)
	end)

	-- A non-integer version is malformed.
	t.test("fractional schemaVersion is rejected", function()
		expect.throws(function()
			Migrations.migrate({ schemaVersion = 1.5 })
		end)
	end)

	-- Non-table input is rejected before anything else runs.
	t.test("non-table input is rejected", function()
		expect.throws(function()
			Migrations.migrate("not a save")
		end)
	end)
end
