--!strict
-- Boss drop tables. Chances are percentages and must total 100.
-- See docs/gdd.md section 7 for the design numbers.

export type Outcome = { result: string, chance: number }

local Drops = {}

Drops.Standard = {
	{ result = "None", chance = 45 },
	{ result = "Common", chance = 30 },
	{ result = "Rare", chance = 15 },
	{ result = "Epic", chance = 7 },
	{ result = "Legendary", chance = 2.5 },
	{ result = "Mythic", chance = 0.5 },
}

function Drops.totalChance(table_: { Outcome }): number
	local total = 0
	for _, outcome in table_ do
		total += outcome.chance
	end
	return total
end

-- Picks one outcome. `roll` must return a number in [0, 100).
-- Errors if the table is empty or the roll is outside [0, 100).
function Drops.pick(table_: { Outcome }, roll: number): string
	assert(#table_ > 0, "drop table is empty")
	assert(roll >= 0 and roll < 100, "roll must be in [0, 100)")
	local cumulative = 0
	for _, outcome in table_ do
		cumulative += outcome.chance
		if roll < cumulative then
			return outcome.result
		end
	end
	-- Only reachable if the table does not total 100.
	error("drop table does not cover the roll; totals " .. tostring(cumulative))
end

return Drops
