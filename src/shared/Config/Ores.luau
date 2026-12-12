--!strict
-- Ore data for MVP layers 1 to 3. Values follow docs/gdd.md sections 4 and 5.
-- Ore value = baseValue × rarity multiplier × layer multiplier, rounded down to a whole number.

local Ores = {}

export type Ore = {
	id: string,
	name: string,
	layer: number,
	rarity: string,
	baseValue: number,
	weight: number, -- relative chance within its layer
}

Ores.RARITY_MULTIPLIER = {
	Common = 1,
	Uncommon = 1.5,
	Rare = 3,
	Epic = 6,
	Legendary = 15,
	Mythic = 50,
} :: { [string]: number }

Ores.LAYER_MULTIPLIER = {
	[1] = 1,
	[2] = 2.5,
	[3] = 6,
} :: { [number]: number }

Ores.ALL = {
	{ id = "dirt", name = "Dirt", layer = 1, rarity = "Common", baseValue = 1, weight = 60 },
	{ id = "clay", name = "Clay", layer = 1, rarity = "Uncommon", baseValue = 2, weight = 25 },
	{ id = "pebble", name = "Pebble", layer = 1, rarity = "Rare", baseValue = 4, weight = 10 },
	{ id = "stone", name = "Stone", layer = 2, rarity = "Common", baseValue = 2, weight = 60 },
	{ id = "limestone", name = "Limestone", layer = 2, rarity = "Uncommon", baseValue = 3, weight = 25 },
	{ id = "flint", name = "Flint", layer = 2, rarity = "Rare", baseValue = 6, weight = 10 },
	{ id = "iron", name = "Iron", layer = 3, rarity = "Common", baseValue = 4, weight = 60 },
	{ id = "coal", name = "Coal", layer = 3, rarity = "Uncommon", baseValue = 5, weight = 25 },
	{ id = "tin", name = "Tin", layer = 3, rarity = "Rare", baseValue = 8, weight = 10 },
} :: { Ore }

local byId: { [string]: Ore } = {}
for _, ore in Ores.ALL do
	byId[ore.id] = ore
end

-- Returns the ore definition for an id, or nil if unknown.
function Ores.get(id: string): Ore?
	return byId[id]
end

-- Cash value of one ore, as a whole number.
function Ores.value(ore: Ore): number
	local rarity = Ores.RARITY_MULTIPLIER[ore.rarity]
	local layer = Ores.LAYER_MULTIPLIER[ore.layer]
	assert(rarity ~= nil, `unknown rarity {ore.rarity}`)
	assert(layer ~= nil, `no layer multiplier for layer {ore.layer}`)
	return math.floor(ore.baseValue * rarity * layer)
end

-- Ores that can be dug in a given layer.
function Ores.inLayer(layer: number): { Ore }
	local result = {}
	for _, ore in Ores.ALL do
		if ore.layer == layer then
			table.insert(result, ore)
		end
	end
	return result
end

return Ores
