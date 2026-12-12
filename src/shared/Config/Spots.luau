--!strict
-- Dig spots in the greybox mine. Each spot is one ProximityPrompt in the world.
-- The server accepts only these ids, so a client cannot name a spot that does not exist.

local Spots = {}

export type Spot = {
	id: string,
	layer: number,
}

Spots.ALL = {
	{ id = "L1_A", layer = 1 },
	{ id = "L1_B", layer = 1 },
	{ id = "L1_C", layer = 1 },
	{ id = "L2_A", layer = 2 },
	{ id = "L2_B", layer = 2 },
	{ id = "L2_C", layer = 2 },
	{ id = "L3_A", layer = 3 },
	{ id = "L3_B", layer = 3 },
	{ id = "L3_C", layer = 3 },
} :: { Spot }

local byId: { [string]: Spot } = {}
for _, spot in Spots.ALL do
	byId[spot.id] = spot
end

-- Returns the spot for an id, or nil if unknown.
function Spots.get(id: string): Spot?
	return byId[id]
end

return Spots
