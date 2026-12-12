--!strict
-- Tests for Server/Bosses/BossFight: damage, phases, attack gating, and kill rewards.
-- Uses a fixed random source and a counter for uids, so results repeat.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local BossFight = require(ServerScriptService.Server.Bosses.BossFight)
	local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
	local PlayerDefaults = require(ReplicatedStorage.Shared.Config.PlayerDefaults)
	local expect = t.expect

	local mud = Bosses.get("mud_colossus") :: Bosses.BossDef
	local iron = Bosses.get("iron_sentinel") :: Bosses.BossDef

	-- Returns a random source that always gives the same value.
	local function constantRng(value: number): () -> number
		return function()
			return value
		end
	end

	-- Returns a uid generator that counts up, so every uid is unique.
	local function counterUid(): () -> string
		local n = 0
		return function()
			n += 1
			return "uid" .. n
		end
	end

	-- A new fight starts at full HP and is not defeated.
	t.test("new fight starts at full HP and not defeated", function()
		local fight = BossFight.new(mud)
		expect.equal(fight.hp, 300)
		expect.falsy(fight.defeated)
	end)

	-- A hit lowers HP by the amount dealt.
	t.test("a hit lowers HP by the damage dealt", function()
		local fight = BossFight.new(mud)
		local applied = BossFight.damage(fight, "1", 100)
		expect.equal(applied, 100)
		expect.equal(fight.hp, 200)
	end)

	-- Damage stops at the remaining HP, so the boss cannot go negative.
	t.test("damage is capped at remaining HP", function()
		local fight = BossFight.new(mud)
		local applied = BossFight.damage(fight, "1", 500)
		expect.equal(applied, 300)
		expect.equal(fight.hp, 0)
		expect.truthy(fight.defeated)
	end)

	-- Once defeated, the boss takes no more damage.
	t.test("a defeated boss takes no more damage", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local applied, reason = BossFight.damage(fight, "2", 10)
		expect.equal(applied, 0)
		expect.equal(reason, "defeated")
	end)

	-- Zero damage is refused, so an empty hit cannot count as a contribution.
	t.test("zero damage is refused", function()
		local fight = BossFight.new(mud)
		local _, reason = BossFight.damage(fight, "1", 0)
		expect.equal(reason, "invalid_amount")
		expect.equal(fight.hp, 300)
	end)

	-- Negative damage would heal the boss, so it is refused.
	t.test("negative damage is refused", function()
		local fight = BossFight.new(mud)
		local _, reason = BossFight.damage(fight, "1", -5)
		expect.equal(reason, "invalid_amount")
	end)

	-- Fractional damage is refused; damage is whole numbers.
	t.test("fractional damage is refused", function()
		local fight = BossFight.new(mud)
		local _, reason = BossFight.damage(fight, "1", 1.5)
		expect.equal(reason, "invalid_amount")
	end)

	-- NaN is never a valid amount.
	t.test("NaN damage is refused", function()
		local fight = BossFight.new(mud)
		local _, reason = BossFight.damage(fight, "1", 0 / 0)
		expect.equal(reason, "invalid_amount")
	end)

	-- Each player's damage is tracked separately.
	t.test("contributions are tracked per player", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 40)
		BossFight.damage(fight, "2", 60)
		BossFight.damage(fight, "1", 10)
		expect.equal(fight.contributions["1"], 50)
		expect.equal(fight.contributions["2"], 60)
	end)

	-- Mud Colossus changes phase at half HP: 150 is the boundary.
	t.test("phase changes at the threshold", function()
		local fight = BossFight.new(mud)
		expect.equal(BossFight.phase(fight), 1)
		fight.hp = 151
		expect.equal(BossFight.phase(fight), 1)
		fight.hp = 150
		expect.equal(BossFight.phase(fight), 2)
	end)

	-- Iron Sentinel has two thresholds, so it reaches phase 3 at low HP.
	t.test("iron sentinel passes two phase thresholds", function()
		local fight = BossFight.new(iron)
		fight.hp = 1320
		expect.equal(BossFight.phase(fight), 2)
		fight.hp = 660
		expect.equal(BossFight.phase(fight), 3)
	end)

	-- With no drill damage, a hit deals the base amount.
	t.test("attack damage is the base when the drill has no Damage stat", function()
		local data = PlayerDefaults.new(0)
		expect.equal(BossFight.attackDamage(data), 5)
	end)

	-- Drill Damage adds to the base damage.
	t.test("attack damage adds the equipped drill's Damage stat", function()
		local data = PlayerDefaults.new(0)
		data.drills[1].stats.Damage = 7
		expect.equal(BossFight.attackDamage(data), 12)
	end)

	-- If the equipped id matches no drill, the player still gets the base damage.
	t.test("an unknown equipped drill gives base damage only", function()
		local data = PlayerDefaults.new(0)
		data.equippedDrillId = "missing"
		expect.equal(BossFight.attackDamage(data), 5)
	end)

	-- A player can attack the boss at their deepest unlocked layer.
	t.test("boss at the unlocked layer can be attacked", function()
		local data = PlayerDefaults.new(0)
		expect.truthy(BossFight.canAttack(data, BossFight.new(mud)))
	end)

	-- A boss one layer deeper than the player's unlock cannot be attacked yet.
	t.test("boss below the unlocked layer cannot be attacked", function()
		local data = PlayerDefaults.new(0)
		expect.falsy(BossFight.canAttack(data, BossFight.new(iron)))
	end)

	-- A defeated boss cannot be attacked again.
	t.test("defeated boss cannot be attacked", function()
		local data = PlayerDefaults.new(0)
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		expect.falsy(BossFight.canAttack(data, fight))
	end)

	-- Rewards are refused while the boss is alive.
	t.test("rewards are refused while the boss is alive", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 100)
		local rewards, reason = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		expect.falsy(rewards)
		expect.equal(reason, "boss_alive")
	end)

	-- Players who did no damage get no rewards.
	t.test("rewards are refused for a player who did no damage", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards, reason = BossFight.rewardsFor(fight, "2", constantRng(0), counterUid())
		expect.falsy(rewards)
		expect.equal(reason, "no_contribution")
	end)

	-- Bonus cash is split by damage share: 100 of 300 damage earns 33 of the 100 bonus, rounded down.
	t.test("bonus cash is split by damage share", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 100)
		BossFight.damage(fight, "2", 200)
		local a = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		local b = BossFight.rewardsFor(fight, "2", constantRng(0), counterUid())
		expect.equal(a.cash, 33)
		expect.equal(b.cash, 66)
	end)

	-- Every contributor gets a guaranteed Descent Drill for their boss.
	t.test("every contributor gets the Descent Drill", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		expect.equal(rewards.drills[1].id, "Descent_mud_colossus")
	end)

	-- A roll of 0 gives 0 on each drop roll, which is the None band, so nothing drops.
	t.test("low rolls give no drops beyond the Descent Drill", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		expect.equal(#rewards.drops, 0)
		expect.equal(#rewards.drills, 1)
	end)

	-- A roll of 0.5 lands on the Common band (45 to 75) on all three drop rolls.
	t.test("middle rolls give three Common gear drops", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0.5), counterUid())
		expect.equal(#rewards.drops, 3)
		expect.equal(rewards.drops[1], "Common")
		expect.equal(#rewards.drills, 4)
	end)

	-- A roll near 1 lands on the Mythic band on all three drop rolls.
	t.test("top rolls give three Mythic gear drops", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0.999), counterUid())
		expect.equal(rewards.drops[1], "Mythic")
		expect.equal(rewards.drops[3], "Mythic")
	end)

	-- Each drill gets its own uid, so no two drills collide.
	t.test("every granted drill has a unique uid", function()
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0.5), counterUid())
		local seen = {}
		for _, drill in rewards.drills do
			expect.falsy(seen[drill.uid])
			seen[drill.uid] = true
		end
	end)

	-- Applying a kill pays cash, adds the drills, counts the kill, and unlocks the next layer.
	t.test("apply pays cash, adds drills, and unlocks the next layer", function()
		local data = PlayerDefaults.new(0)
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		BossFight.apply(data, mud, rewards)
		expect.equal(data.cash, 100)
		expect.equal(data.bossesDefeated.mud_colossus, 1)
		expect.equal(data.layerUnlocked, 2)
		expect.equal(#data.drills, 2)
	end)

	-- A repeat kill of a shallower boss does not move the unlocked layer backwards.
	t.test("killing a shallower boss does not lower the unlocked layer", function()
		local data = PlayerDefaults.new(0)
		data.layerUnlocked = 3
		local fight = BossFight.new(mud)
		BossFight.damage(fight, "1", 300)
		local rewards = BossFight.rewardsFor(fight, "1", constantRng(0), counterUid())
		BossFight.apply(data, mud, rewards)
		expect.equal(data.layerUnlocked, 3)
	end)
end
