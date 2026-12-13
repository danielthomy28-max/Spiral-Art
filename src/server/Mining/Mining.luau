--!strict
-- Dig rules: which ore a dig yields, and when a dig is refused. Pure, so the
-- caller supplies the roll. The remote handler provides a fresh random number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Ores = require(ReplicatedStorage.Shared.Config.Ores)
local Weighted = require(ReplicatedStorage.Shared.Util.Weighted)

local Mining = {}

-- Seconds a player must wait between digs. Without it, digs are limited only by how fast
-- a player can tap, so the economy pace would depend on the player's hands.
Mining.DIG_COOLDOWN = 1

-- True when a dig is allowed at time `now`, given the time of the last accepted dig.
-- `lastAt` is nil before the first dig.
function Mining.digReady(lastAt: number?, now: number): boolean
	return lastAt == nil or now - lastAt >= Mining.DIG_COOLDOWN
end

-- Number of items currently in the backpack.
function Mining.backpackCount(data: Types.PlayerData): number
	local total = 0
	for _, count in data.backpack do
		total += count
	end
	return total
end

-- Digs once in `layer`. Returns (oreId, nil) on success, or (nil, reason).
-- Reasons: "layer_locked", "backpack_full", "no_ore".
-- `roll` must be in [0, 1).
function Mining.dig(data: Types.PlayerData, layer: number, roll: number): (string?, string?)
	if layer < 1 or layer > data.layerUnlocked then
		return nil, "layer_locked"
	end
	if Mining.backpackCount(data) >= data.backpackCapacity then
		return nil, "backpack_full"
	end

	local candidates = Ores.inLayer(layer)
	if #candidates == 0 then
		return nil, "no_ore"
	end

	local entries = {}
	for _, ore in candidates do
		table.insert(entries, { id = ore.id, weight = ore.weight })
	end
	local oreId = Weighted.pick(entries, roll)

	data.backpack[oreId] = (data.backpack[oreId] or 0) + 1
	return oreId, nil
end

return Mining
