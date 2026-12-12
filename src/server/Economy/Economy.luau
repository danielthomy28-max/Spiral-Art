--!strict
-- Cash rules: selling ore and buying drills. Pure functions on a PlayerData table.
-- Every cash change goes through here so it can be logged and audited later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Ores = require(ReplicatedStorage.Shared.Config.Ores)
local Drills = require(ReplicatedStorage.Shared.Config.Drills)

local Economy = {}

-- Sells the whole backpack. Adds the total to cash, empties the backpack,
-- and returns the amount earned.
function Economy.sell(data: Types.PlayerData): number
	local total = 0
	for oreId, count in data.backpack do
		local ore = Ores.get(oreId)
		assert(ore, `backpack holds unknown ore {oreId}`)
		total += Ores.value(ore) * count
	end
	data.cash += total
	data.backpack = {}
	return total
end

-- Buys a drill type and equips it. Returns (true, nil) or (false, reason).
-- Reasons: "unknown_drill", "already_owned", "layer_locked", "insufficient_cash", "duplicate_uid".
function Economy.buyDrill(data: Types.PlayerData, drillId: string, uid: string): (boolean, string?)
	local def = Drills.get(drillId)
	if def == nil then
		return false, "unknown_drill"
	end
	for _, owned in data.drills do
		if owned.id == drillId then
			return false, "already_owned"
		end
		if owned.uid == uid then
			return false, "duplicate_uid"
		end
	end
	if def.layer > data.layerUnlocked then
		return false, "layer_locked"
	end
	if data.cash < def.price then
		return false, "insufficient_cash"
	end

	data.cash -= def.price
	table.insert(data.drills, { uid = uid, id = drillId, rarity = "Common", stats = {} })
	data.equippedDrillId = uid
	return true, nil
end

-- Equips the owned drill with the highest Damage stat. A tie goes to the newer drill,
-- so a drill that was just granted is equipped over an older one with the same Damage.
-- Returns (true, nil) when the equipped drill changes, or (false, reason).
-- Reasons: "no_drills", "already_best".
function Economy.equipBest(data: Types.PlayerData): (boolean, string?)
	local bestUid: string? = nil
	local bestDamage = -1
	for _, drill in data.drills do
		local damage = drill.stats.Damage or 0
		if damage >= bestDamage then
			bestUid = drill.uid
			bestDamage = damage
		end
	end

	if bestUid == nil then
		return false, "no_drills"
	end
	if bestUid == data.equippedDrillId then
		return false, "already_best"
	end
	data.equippedDrillId = bestUid
	return true, nil
end

return Economy
