--!strict
-- Drill shop data for MVP layers 1 to 3. See docs/gdd.md section 6.
-- Prices are cash. `layer` is the first layer a drill can be used in.

local Drills = {}

export type DrillDef = {
	id: string,
	name: string,
	layer: number,
	price: number,
}

Drills.ALL = {
	{ id = "RookieDrill", name = "Rookie Drill", layer = 1, price = 0 },
	{ id = "MkIAuger", name = "Mk I Auger", layer = 2, price = 250 },
	{ id = "MkIISpiralBore", name = "Mk II Spiral Bore", layer = 3, price = 2000 },
} :: { DrillDef }

local byId: { [string]: DrillDef } = {}
for _, drill in Drills.ALL do
	byId[drill.id] = drill
end

-- Returns the drill definition for an id, or nil if unknown.
function Drills.get(id: string): DrillDef?
	return byId[id]
end

return Drills
