--!strict
-- Fusion: merge three of the same item (same id and rarity) into one of the next rarity.
-- Drills get fresh stats rolled at the higher rarity's budget, so a fused drill has better stats.
-- Gunmen keep their id and take the higher rarity, which raises their income.
-- Mythic is the top rarity and cannot be fused. Pure: the rolls and new uid are passed in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Gear = require(ReplicatedStorage.Shared.Config.Gear)

local Fusion = {}

local ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
local COST = 3 -- items consumed per fusion

-- The rarity one step above, or nil for Mythic and unknown rarities.
function Fusion.nextRarity(rarity: string): string?
	for index, tier in ORDER do
		if tier == rarity then
			return ORDER[index + 1]
		end
	end
	return nil
end

-- Returns the uids of the first three items that share an id and rarity and can be fused, or nil.
function Fusion.findTriple(items: { any }): { string }?
	local groups: { [string]: { string } } = {}
	for _, item in items do
		if Fusion.nextRarity(item.rarity) ~= nil then
			local key = item.id .. "|" .. item.rarity
			local group = groups[key] or {}
			groups[key] = group
			table.insert(group, item.uid)
			if #group == COST then
				return group
			end
		end
	end
	return nil
end

-- Checks that the uids name exactly three distinct owned items of one id and one fusable rarity.
-- Returns the items, or (nil, reason). Reasons: "wrong_count", "duplicate_uid", "not_owned", "mismatch", "max_rarity".
local function check(items: { any }, uids: { string }): ({ any }?, string?)
	if #uids ~= COST then
		return nil, "wrong_count"
	end

	local picked: { any } = {}
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		if seen[uid] then
			return nil, "duplicate_uid"
		end
		seen[uid] = true
		local found = nil
		for _, item in items do
			if item.uid == uid then
				found = item
				break
			end
		end
		if found == nil then
			return nil, "not_owned"
		end
		table.insert(picked, found)
	end

	local first = picked[1]
	for _, item in picked do
		if item.id ~= first.id or item.rarity ~= first.rarity then
			return nil, "mismatch"
		end
	end
	if Fusion.nextRarity(first.rarity) == nil then
		return nil, "max_rarity"
	end
	return picked, nil
end

-- Removes the named uids from a list, keeping order.
local function without(items: { any }, uids: { string }): { any }
	local drop: { [string]: boolean } = {}
	for _, uid in uids do
		drop[uid] = true
	end
	local kept = {}
	for _, item in items do
		if not drop[item.uid] then
			table.insert(kept, item)
		end
	end
	return kept
end

-- Fuses three drills into one drill of the next rarity with newly rolled stats.
-- If an equipped drill is consumed, the new drill takes its place.
-- `rng` must return numbers in [0, 1). Returns (true, nil) or (false, reason).
function Fusion.fuseDrills(
	data: Types.PlayerData,
	uids: { string },
	newUid: string,
	rng: () -> number
): (boolean, string?)
	local picked, reason = check(data.drills, uids)
	if picked == nil then
		return false, reason
	end

	local rarity = Fusion.nextRarity(picked[1].rarity)
	assert(rarity, "check guarantees a next rarity")
	local rolls = { rng(), rng(), rng(), rng(), rng() }
	local result: Types.DrillInstance = {
		uid = newUid,
		id = picked[1].id,
		rarity = rarity,
		stats = Gear.rollStats(rarity, rolls),
	}

	local consumedEquipped = false
	for _, uid in uids do
		if uid == data.equippedDrillId then
			consumedEquipped = true
		end
	end

	data.drills = without(data.drills, uids)
	table.insert(data.drills, result)
	if consumedEquipped then
		data.equippedDrillId = newUid
	end
	return true, nil
end

-- Fuses three Gunmen into one Gunman of the next rarity, so its income rises.
-- If one of them was placed, the result takes the first placed slot and the others are cleared.
-- Returns (true, nil) or (false, reason).
function Fusion.fuseGunmen(data: Types.PlayerData, uids: { string }, newUid: string): (boolean, string?)
	local picked, reason = check(data.gunmen, uids)
	if picked == nil then
		return false, reason
	end

	local rarity = Fusion.nextRarity(picked[1].rarity)
	assert(rarity, "check guarantees a next rarity")
	local result: Types.GunmanInstance = { uid = newUid, id = picked[1].id, rarity = rarity }

	local consumed: { [string]: boolean } = {}
	for _, uid in uids do
		consumed[uid] = true
	end

	local placedSlot: number? = nil
	for slot = 1, data.slotCount do
		local uid = data.slots[slot]
		if uid ~= nil and consumed[uid] then
			if placedSlot == nil then
				placedSlot = slot
			end
			data.slots[slot] = nil
		end
	end

	data.gunmen = without(data.gunmen, uids)
	table.insert(data.gunmen, result)
	if placedSlot ~= nil then
		data.slots[placedSlot] = newUid
	end
	return true, nil
end

return Fusion
