--!strict
-- Boss fight rules: damage, phases, who may attack, and what a kill grants.
-- Pure: the caller provides the random source and the uid generator, so tests can repeat results.
-- Server only: the damage a player deals is computed here from their equipped drill, never from the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Drops = require(ReplicatedStorage.Shared.Config.Drops)
local Gear = require(ReplicatedStorage.Shared.Config.Gear)

export type Fight = {
	def: Bosses.BossDef,
	hp: number,
	contributions: { [string]: number }, -- userId string -> damage dealt
	defeated: boolean,
}

export type Rewards = {
	cash: number,
	drills: { Types.DrillInstance },
	drops: { string }, -- standard drop results rolled, excluding "None"
}

local BASE_DAMAGE = 5 -- every attack does at least this, before drill Damage
local MAX_HIT = 1e6 -- largest single hit accepted

local BossFight = {}

function BossFight.new(def: Bosses.BossDef): Fight
	return {
		def = def,
		hp = def.maxHp,
		contributions = {},
		defeated = false,
	}
end

-- Applies a hit from one player. Returns (damageApplied, nil) or (0, reason).
-- Reasons: "defeated", "invalid_amount". Damage never exceeds remaining HP.
function BossFight.damage(fight: Fight, userId: string, amount: number): (number, string?)
	if fight.defeated then
		return 0, "defeated"
	end
	if amount ~= amount or amount < 1 or amount > MAX_HIT or amount % 1 ~= 0 then
		return 0, "invalid_amount"
	end

	local applied = math.min(amount, fight.hp)
	fight.hp -= applied
	fight.contributions[userId] = (fight.contributions[userId] or 0) + applied
	if fight.hp <= 0 then
		fight.hp = 0
		fight.defeated = true
	end
	return applied, nil
end

-- Current phase: 1 at the start, and one more for each threshold the boss has fallen to.
function BossFight.phase(fight: Fight): number
	local fraction = fight.hp / fight.def.maxHp
	local phase = 1
	for _, p in fight.def.phases do
		if fraction <= p.atFraction then
			phase += 1
		end
	end
	return phase
end

-- Damage a player deals with one hit: base damage plus the equipped drill's Damage stat.
function BossFight.attackDamage(data: Types.PlayerData): number
	for _, drill in data.drills do
		if drill.uid == data.equippedDrillId then
			return BASE_DAMAGE + (drill.stats.Damage or 0)
		end
	end
	return BASE_DAMAGE
end

-- A player may attack only the boss at their deepest unlocked layer, and only while it lives.
function BossFight.canAttack(data: Types.PlayerData, fight: Fight): boolean
	return not fight.defeated and fight.def.layer == data.layerUnlocked
end

-- Rewards for one contributor after a kill. `rng` returns numbers in [0, 1).
-- Cash is the boss bonus times the player's share of total damage, rounded down.
-- Every contributor gets the guaranteed Descent Drill and three drop rolls.
-- Returns nil and a reason if the boss is alive or the player did no damage.
function BossFight.rewardsFor(
	fight: Fight,
	userId: string,
	rng: () -> number,
	newUid: () -> string
): (Rewards?, string?)
	if not fight.defeated then
		return nil, "boss_alive"
	end
	local dealt = fight.contributions[userId] or 0
	if dealt <= 0 then
		return nil, "no_contribution"
	end

	local totalDamage = 0
	for _, amount in fight.contributions do
		totalDamage += amount
	end
	local cash = math.floor(fight.def.bonusCash * dealt / totalDamage)

	local function rollFive(): { number }
		return { rng(), rng(), rng(), rng(), rng() }
	end

	local drills: { Types.DrillInstance } = {}
	table.insert(drills, {
		uid = newUid(),
		id = "Descent_" .. fight.def.id,
		rarity = "Uncommon",
		stats = Gear.rollStats("Uncommon", rollFive()),
	})

	local drops: { string } = {}
	for _ = 1, 3 do
		local result = Drops.pick(Drops.Standard, rng() * 100)
		if result ~= "None" then
			table.insert(drops, result)
			table.insert(drills, {
				uid = newUid(),
				id = "Gear_" .. fight.def.id .. "_" .. result,
				rarity = result,
				stats = Gear.rollStats(result, rollFive()),
			})
		end
	end

	return { cash = cash, drills = drills, drops = drops }, nil
end

-- Writes a kill's rewards into a player's save. Advances their deepest layer
-- to the layer after the boss, and counts the kill.
function BossFight.apply(data: Types.PlayerData, def: Bosses.BossDef, rewards: Rewards)
	data.cash += rewards.cash
	for _, drill in rewards.drills do
		table.insert(data.drills, drill)
	end
	data.bossesDefeated[def.id] = (data.bossesDefeated[def.id] or 0) + 1
	data.layerUnlocked = math.max(data.layerUnlocked, def.layer + 1)
end

return BossFight
