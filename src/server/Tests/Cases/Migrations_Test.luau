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
		expect.equal(out.schemaVersion, 2)
		expect.equal(out.slotCount, 4)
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
