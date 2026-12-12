--!strict
-- Boss data for MVP layers 1 to 3. See docs/gdd.md section 7.
-- Each boss guards the bottom of its layer. `phases` lists HP fractions at which
-- the boss changes phase, from highest to lowest.

local Bosses = {}

export type Phase = { atFraction: number, name: string }

export type BossDef = {
	id: string,
	name: string,
	layer: number,
	maxHp: number,
	bonusCash: number, -- shared between contributors by damage share
	phases: { Phase },
}

Bosses.ALL = {
	{
		id = "mud_colossus",
		name = "Mud Colossus",
		layer = 1,
		maxHp = 300,
		bonusCash = 100,
		phases = { { atFraction = 0.5, name = "Enraged" } },
	},
	{
		id = "stone_warden",
		name = "Stone Warden",
		layer = 2,
		maxHp = 900,
		bonusCash = 400,
		phases = { { atFraction = 0.5, name = "Enraged" } },
	},
	{
		id = "iron_sentinel",
		name = "Iron Sentinel",
		layer = 3,
		maxHp = 2000,
		bonusCash = 1500,
		phases = { { atFraction = 0.66, name = "Shielded" }, { atFraction = 0.33, name = "Overdrive" } },
	},
} :: { BossDef }

local byId: { [string]: BossDef } = {}
for _, boss in Bosses.ALL do
	byId[boss.id] = boss
end

-- Returns the boss definition for an id, or nil if unknown.
function Bosses.get(id: string): BossDef?
	return byId[id]
end

-- Returns the boss guarding a layer, or nil if none is defined.
function Bosses.forLayer(layer: number): BossDef?
	for _, boss in Bosses.ALL do
		if boss.layer == layer then
			return boss
		end
	end
	return nil
end

return Bosses
