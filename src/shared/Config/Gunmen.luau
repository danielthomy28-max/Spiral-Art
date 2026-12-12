--!strict
-- Gunmen data for MVP layers 1 to 3. See docs/gdd.md section 8.
-- A Gunman's income per second = baseIncome × layer multiplier × rarity multiplier,
-- rounded down. Shop Gunmen are fixed-price Common units; others come from bosses later.

local Ores = require(script.Parent.Ores)

local Gunmen = {}

export type GunmanDef = {
	id: string,
	name: string,
	layer: number,
	baseIncome: number,
	price: number,
	shop: boolean,
}

Gunmen.ALL = {
	{ id = "gunman_scout", name = "Gunman Scout", layer = 1, baseIncome = 2, price = 300, shop = true },
	{ id = "gunman_brawler", name = "Gunman Brawler", layer = 2, baseIncome = 3, price = 1500, shop = true },
} :: { GunmanDef }

local byId: { [string]: GunmanDef } = {}
for _, def in Gunmen.ALL do
	byId[def.id] = def
end

-- Returns the Gunman definition for an id, or nil if unknown.
function Gunmen.get(id: string): GunmanDef?
	return byId[id]
end

-- Cash per second this Gunman earns at a given rarity. Whole number.
function Gunmen.income(def: GunmanDef, rarity: string): number
	local layer = Ores.LAYER_MULTIPLIER[def.layer]
	local tier = Ores.RARITY_MULTIPLIER[rarity]
	assert(layer ~= nil, `no layer multiplier for layer {def.layer}`)
	assert(tier ~= nil, `unknown rarity {rarity}`)
	return math.floor(def.baseIncome * layer * tier)
end

return Gunmen
