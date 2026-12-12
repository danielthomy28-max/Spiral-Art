--!strict
-- Player actions for the greybox slice: dig, sell, shop, base, and Vault.
-- Each action returns (ok, message), and the message is shown to the player.
-- Pure: the caller supplies the random roll and new uids, so tests can repeat results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Spots = require(ReplicatedStorage.Shared.Config.Spots)
local Ores = require(ReplicatedStorage.Shared.Config.Ores)
local Drills = require(ReplicatedStorage.Shared.Config.Drills)
local Server = script.Parent.Parent
local Mining = require(Server.Mining.Mining)
local Economy = require(Server.Economy.Economy)
local Base = require(Server.Base.Base)
local View = require(script.Parent.View)
local Fusion = require(Server.Economy.Fusion)

local Actions = {}

local DIG_REASONS: { [string]: string } = {
	layer_locked = "Defeat the boss above to open this layer",
	backpack_full = "Backpack full. Sell first",
	no_ore = "Nothing to dig here",
}

local DRILL_REASONS: { [string]: string } = {
	unknown_drill = "Unknown drill",
	already_owned = "You already own that drill",
	layer_locked = "Reach that layer first",
	insufficient_cash = "Not enough cash",
	duplicate_uid = "Try again",
}

local GUNMAN_REASONS: { [string]: string } = {
	unknown_gunman_def = "Unknown Gunman",
	not_for_sale = "That Gunman is not for sale",
	layer_locked = "Reach that layer first",
	duplicate_uid = "Try again",
	insufficient_cash = "Not enough cash",
}

local VAULT_REASONS: { [string]: string } = {
	invalid_amount = "Nothing to move",
	insufficient_cash = "Not enough cash",
	insufficient_vault = "Not enough in the Vault",
}

-- Digs one spot. `roll` must be in [0, 1).
function Actions.dig(data: Types.PlayerData, spotId: string, roll: number): (boolean, string)
	local spot = Spots.get(spotId)
	if spot == nil then
		return false, "Unknown dig spot"
	end

	local oreId, reason = Mining.dig(data, spot.layer, roll)
	if oreId == nil then
		return false, DIG_REASONS[reason or ""] or "Can't dig here"
	end
	local ore = Ores.get(oreId)
	return true, "Dug up " .. (if ore then ore.name else oreId)
end

-- Sells the whole backpack.
function Actions.sell(data: Types.PlayerData): (boolean, string)
	local total = Economy.sell(data)
	if total == 0 then
		return false, "Backpack is empty"
	end
	return true, "Sold for $" .. tostring(total)
end

-- Buys and equips a drill. `uid` must be new.
function Actions.buyDrill(data: Types.PlayerData, drillId: string, uid: string): (boolean, string)
	local ok, reason = Economy.buyDrill(data, drillId, uid)
	if not ok then
		return false, DRILL_REASONS[reason or ""] or "Can't buy that"
	end
	local def = Drills.get(drillId)
	return true, "Equipped " .. (if def then def.name else drillId)
end

-- Buys a shop Gunman and places it in the first free slot. Refuses before spending
-- anything when every owned slot is full, so cash is never taken for an unplaced Gunman.
function Actions.buyGunman(data: Types.PlayerData, gunmanId: string, uid: string): (boolean, string)
	local slot = Base.firstFreeSlot(data)
	if slot == nil then
		return false, "No free Base Slot. Buy a slot first"
	end

	local ok, reason = Base.buyGunman(data, gunmanId, uid)
	if not ok then
		return false, GUNMAN_REASONS[reason or ""] or "Can't buy that"
	end
	local placed = Base.placeGunman(data, uid, slot)
	assert(placed, "free slot was checked before buying")
	return true, "Gunman placed in slot " .. tostring(slot)
end

-- Buys one more Base Slot.
function Actions.buySlot(data: Types.PlayerData): (boolean, string)
	local ok, reason = Base.buySlot(data)
	if not ok then
		if reason == "max_slots" then
			return false, "All slots owned"
		end
		return false, "Not enough cash"
	end
	return true, "Slot " .. tostring(data.slotCount) .. " unlocked"
end

function Actions.deposit(data: Types.PlayerData, amount: number): (boolean, string)
	local ok, reason = Base.deposit(data, amount)
	if not ok then
		return false, VAULT_REASONS[reason or ""] or "Can't deposit"
	end
	return true, "Deposited $" .. tostring(amount)
end

function Actions.withdraw(data: Types.PlayerData, amount: number): (boolean, string)
	local ok, reason = Base.withdraw(data, amount)
	if not ok then
		return false, VAULT_REASONS[reason or ""] or "Can't withdraw"
	end
	return true, "Withdrew $" .. tostring(amount)
end

local EQUIP_REASONS: { [string]: string } = {
	no_drills = "You have no drills",
	already_best = "Your best drill is already equipped",
}

-- Equips the owned drill with the highest Damage stat.
function Actions.equipBest(data: Types.PlayerData): (boolean, string)
	local ok, reason = Economy.equipBest(data)
	if not ok then
		return false, EQUIP_REASONS[reason or ""] or "Can't equip"
	end
	return true, "Equipped " .. View.of(data).drillName
end

-- Fuses the first three matching drills it finds (same id and rarity, not Mythic).
-- `newUid` is the uid for the result and `rng` supplies the stat rolls.
function Actions.fuseDrills(data: Types.PlayerData, newUid: string, rng: () -> number): (boolean, string)
	local uids = Fusion.findTriple(data.drills)
	if uids == nil then
		return false, "Fuse needs 3 matching drills (Mythic can't be fused)"
	end
	local ok, reason = Fusion.fuseDrills(data, uids, newUid, rng)
	if not ok then
		return false, "Fuse failed (" .. tostring(reason) .. ")"
	end
	return true, "Fused 3 drills into one a rarity higher"
end

-- Fuses the first three matching Gunmen it finds. Their income rises with the new rarity.
function Actions.fuseGunmen(data: Types.PlayerData, newUid: string): (boolean, string)
	local uids = Fusion.findTriple(data.gunmen)
	if uids == nil then
		return false, "Fuse needs 3 matching Gunmen (Mythic can't be fused)"
	end
	local ok, reason = Fusion.fuseGunmen(data, uids, newUid)
	if not ok then
		return false, "Fuse failed (" .. tostring(reason) .. ")"
	end
	return true, "Fused 3 Gunmen into one a rarity higher"
end

return Actions
