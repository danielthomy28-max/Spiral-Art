--!strict
-- Tests for Server/Game/BossRoom: attacks, layer gating, respawn, and payout.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local BossRoom = require(ServerScriptService.Server.Game.BossRoom)
	local BossFight = require(ServerScriptService.Server.Bosses.BossFight)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- A player can hit only the boss at their deepest layer, so the layer 2 boss is refused.
	t.test("attack refuses a boss above or below the player's layer", function()
		local room = BossRoom.new()
		local ok = BossRoom.attack(room, PlayerDefaults.new(0), "1", "stone_warden", 0)
		expect.falsy(ok)
	end)

	-- One hit takes the player's attack damage off the boss.
	t.test("attack deals the server-side damage", function()
		local room = BossRoom.new()
		local data = PlayerDefaults.new(0)
		local ok = BossRoom.attack(room, data, "1", "mud_colossus", 0)
		expect.truthy(ok)
		local fight = BossRoom.fightFor(room, "mud_colossus", 0) :: BossFight.Fight
		expect.equal(fight.hp, 300 - BossFight.attackDamage(data))
	end)

	-- Hits keep landing until the boss falls, and the final hit reports the kill.
	t.test("attacks defeat the boss and report the kill", function()
		local room = BossRoom.new()
		local data = PlayerDefaults.new(0)
		local killed = false
		for _ = 1, 500 do
			local _, _, nowKilled = BossRoom.attack(room, data, "1", "mud_colossus", 0)
			if nowKilled then
				killed = true
				break
			end
		end
		expect.truthy(killed)
		local fight = BossRoom.fightFor(room, "mud_colossus", 0) :: BossFight.Fight
		expect.truthy(fight.defeated)
	end)

	-- A defeated boss stays down until the respawn time has passed.
	t.test("defeated boss stays down until the respawn time", function()
		local room = BossRoom.new()
		local data = PlayerDefaults.new(0)
		for _ = 1, 500 do
			local _, _, killed = BossRoom.attack(room, data, "1", "mud_colossus", 100)
			if killed then
				break
			end
		end
		local justBefore =
			BossRoom.fightFor(room, "mud_colossus", 100 + BossRoom.RESPAWN_SECONDS - 1) :: BossFight.Fight
		expect.truthy(justBefore.defeated)
		local respawned = BossRoom.fightFor(room, "mud_colossus", 100 + BossRoom.RESPAWN_SECONDS) :: BossFight.Fight
		expect.falsy(respawned.defeated)
		expect.equal(respawned.hp, 300)
	end)

	-- Unknown boss ids are refused.
	t.test("attack refuses an unknown boss", function()
		local ok = BossRoom.attack(BossRoom.new(), PlayerDefaults.new(0), "1", "nobody", 0)
		expect.falsy(ok)
	end)

	-- Two contributors split the bonus by damage. The one who dealt more gets more cash,
	-- and a player at the boss's layer who did no damage still moves on to the next layer.
	t.test("payout splits the bonus by damage and advances everyone at the layer", function()
		local room = BossRoom.new()
		local a = PlayerDefaults.new(0)
		local b = PlayerDefaults.new(0)
		local bystander = PlayerDefaults.new(0)
		BossRoom.attack(room, a, "1", "mud_colossus", 0)
		BossRoom.attack(room, b, "2", "mud_colossus", 0)
		local fight = BossRoom.fightFor(room, "mud_colossus", 0) :: BossFight.Fight
		BossFight.damage(fight, "2", fight.hp) -- finish the boss

		local uid = 0
		local paid = BossRoom.payout(fight, { ["1"] = a, ["2"] = b, ["3"] = bystander }, function()
			return 0.99
		end, function()
			uid += 1
			return "u" .. uid
		end)

		expect.equal(#paid, 2)
		expect.truthy(b.cash > a.cash)
		expect.truthy(a.cash > 0)
		expect.equal(bystander.cash, 0)
		expect.equal(a.layerUnlocked, 2)
		expect.equal(bystander.layerUnlocked, 2)
		expect.truthy(#a.drills >= 2)
	end)

	-- The Descent Drill is granted to every contributor.
	t.test("every contributor gets the Descent Drill", function()
		local room = BossRoom.new()
		local a = PlayerDefaults.new(0)
		BossRoom.attack(room, a, "1", "mud_colossus", 0)
		local fight = BossRoom.fightFor(room, "mud_colossus", 0) :: BossFight.Fight
		BossFight.damage(fight, "1", fight.hp)

		BossRoom.payout(fight, { ["1"] = a }, function()
			return 0.5
		end, function()
			return "descent_" .. tostring(#a.drills)
		end)

		local found = false
		for _, drill in a.drills do
			if drill.id == "Descent_mud_colossus" then
				found = true
			end
		end
		expect.truthy(found)
	end)

	-- The view lists every boss, even ones nobody has touched.
	t.test("view lists every boss at full HP", function()
		local view = BossRoom.view(BossRoom.new(), 0)
		expect.equal(view.mud_colossus.hp, 300)
		expect.equal(view.iron_sentinel.maxHp, 2000)
		expect.falsy(view.stone_warden.defeated)
	end)
end
