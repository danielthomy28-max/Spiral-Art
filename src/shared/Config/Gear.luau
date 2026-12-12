--!strict
-- Gear stat budgets by rarity, and how a budget is split across stats.
-- See docs/gdd.md section 6: rarer gear has a bigger budget.

local Gear = {}

-- Stat names. Gear and drills use the same five.
Gear.STATS = { "DigPower", "DrillTime", "Stamina", "Damage", "Luck" } :: { string }

Gear.BUDGET = {
	Common = 10,
	Uncommon = 15,
	Rare = 22,
	Epic = 32,
	Legendary = 45,
	Mythic = 60,
} :: { [string]: number }

-- Splits the rarity budget across the five stats.
-- `rolls` must hold five numbers in [0, 1), one per stat. Each stat's weight is 0.1 plus its
-- roll, so a low roll still gets a small share. Stats are rounded down, so a small budget can
-- give a stat zero and the total can fall a few points under the budget.
function Gear.rollStats(rarity: string, rolls: { number }): { [string]: number }
	local budget = Gear.BUDGET[rarity]
	assert(budget ~= nil, `unknown gear rarity {rarity}`)
	assert(#rolls == #Gear.STATS, "rollStats needs one roll per stat")

	local weights = {}
	local total = 0
	for i, roll in rolls do
		assert(roll >= 0 and roll < 1, "each roll must be in [0, 1)")
		local weight = 0.1 + roll
		weights[i] = weight
		total += weight
	end

	local stats: { [string]: number } = {}
	for i, name in Gear.STATS do
		stats[name] = math.floor(budget * weights[i] / total)
	end
	return stats
end

return Gear
