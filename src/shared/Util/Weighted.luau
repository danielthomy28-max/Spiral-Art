--!strict
-- Weighted random choice. Pure: the caller supplies the roll, so results are repeatable.

export type Entry = { id: string, weight: number }

local Weighted = {}

-- Returns the id whose weight band contains `roll`.
-- `roll` must be in [0, 1). Weights must be positive and the list non-empty.
function Weighted.pick(entries: { Entry }, roll: number): string
	assert(#entries > 0, "no entries to pick from")
	assert(roll >= 0 and roll < 1, "roll must be in [0, 1)")

	local total = 0
	for _, entry in entries do
		assert(entry.weight > 0, `weight for {entry.id} must be positive`)
		total += entry.weight
	end

	local target = roll * total
	local cumulative = 0
	for _, entry in entries do
		cumulative += entry.weight
		if target < cumulative then
			return entry.id
		end
	end
	-- Floating point can leave the last band just short of the total.
	return entries[#entries].id
end

return Weighted
