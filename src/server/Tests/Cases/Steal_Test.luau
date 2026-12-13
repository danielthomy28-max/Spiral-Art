--!strict
-- Tests for Server/Steal/Steal: how much a steal takes and when a Vault can be robbed.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Steal = require(ServerScriptService.Server.Steal.Steal)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- A time well after account creation (created at 0), so the new-player rule does not apply.
	local NOW = 1000000

	-- A victim with a full Vault, old enough to be robbed, and no recent robberies.
	local function victim(vault: number)
		local data = PlayerDefaults.new(0)
		data.vaultCash = vault
		return data
	end

	-- The cap is the lower of 1000 and 5% of the Vault.
	t.test("large Vault takes the 1000 cap", function()
		expect.equal(Steal.amount(100000), 1000)
	end)

	-- Below 20000 cash the 5% share is the lower number, so it sets the take.
	t.test("mid Vault takes 5% of the Vault", function()
		expect.equal(Steal.amount(10000), 500)
	end)

	-- A tiny Vault still gives up whole cash, rounded down.
	t.test("tiny Vault rounds down", function()
		expect.equal(Steal.amount(20), 1)
		expect.equal(Steal.amount(0), 0)
	end)

	-- A normal, old, unprotected Vault can be robbed.
	t.test("old unprotected Vault can be robbed", function()
		local ok = Steal.canRob(victim(10000), NOW)
		expect.truthy(ok)
	end)

	-- A shielded player's Vault can't be robbed.
	t.test("shielded Vault is refused", function()
		local v = victim(10000)
		v.settings.shieldEnabled = true
		local ok, reason = Steal.canRob(v, NOW)
		expect.falsy(ok)
		expect.equal(reason, "shielded")
	end)

	-- A player in their first 30 minutes can't be robbed.
	t.test("new account is refused for 30 minutes", function()
		local v = victim(10000)
		v.createdUnix = NOW - 600
		local ok, reason = Steal.canRob(v, NOW)
		expect.falsy(ok)
		expect.equal(reason, "new_player")
	end)

	-- After 30 minutes the account is open to robbery.
	t.test("account is open after 30 minutes", function()
		local v = victim(10000)
		v.createdUnix = NOW - Steal.NEW_PLAYER_SECONDS
		expect.truthy(Steal.canRob(v, NOW))
	end)

	-- A Vault is safe for a window after each robbery.
	t.test("Vault is protected right after a robbery", function()
		local v = victim(10000)
		v.protectedUntil = NOW + 60
		local ok, reason = Steal.canRob(v, NOW)
		expect.falsy(ok)
		expect.equal(reason, "protected")
	end)

	-- Three robberies in a day use up the day's allowance.
	t.test("fourth robbery in a day is refused", function()
		local v = victim(10000)
		v.robbedAt = { NOW - 100, NOW - 200, NOW - 300 }
		local ok, reason = Steal.canRob(v, NOW)
		expect.falsy(ok)
		expect.equal(reason, "daily_limit")
	end)

	-- Robberies older than a day don't count against the limit.
	t.test("robberies older than a day don't count", function()
		local v = victim(10000)
		local old = NOW - Steal.DAY_SECONDS - 10
		v.robbedAt = { old, old, old }
		expect.truthy(Steal.canRob(v, NOW))
	end)

	-- An empty Vault has nothing to take.
	t.test("empty Vault is refused", function()
		local ok, reason = Steal.canRob(victim(0), NOW)
		expect.falsy(ok)
		expect.equal(reason, "empty_vault")
	end)

	-- A steal moves the cash, records the robbery, and starts the protection window.
	t.test("apply moves cash and records the robbery", function()
		local thief = PlayerDefaults.new(0)
		local v = victim(10000)
		local taken = Steal.apply(thief, v, NOW)
		expect.equal(taken, 500)
		expect.equal(thief.cash, 500)
		expect.equal(v.vaultCash, 9500)
		expect.equal(#v.robbedAt, 1)
		expect.equal(v.protectedUntil, NOW + Steal.PROTECT_SECONDS)
		expect.equal(thief.stats.steals, 1)
		expect.equal(v.stats.stolenFrom, 1)
	end)

	-- A refused steal must not be applied.
	t.test("apply refuses a protected Vault", function()
		local v = victim(10000)
		v.protectedUntil = NOW + 60
		expect.throws(function()
			Steal.apply(PlayerDefaults.new(0), v, NOW)
		end)
	end)
end
