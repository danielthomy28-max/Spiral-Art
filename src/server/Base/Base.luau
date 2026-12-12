--!strict
-- Base rules: the Vault, Base Slots, Gunmen income, and the offline cap.
-- Pure functions on a PlayerData table. Income goes into the Vault, which is the
-- only cash a thief can reach later (see docs/architecture.md section 4.6).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Gunmen = require(ReplicatedStorage.Shared.Config.Gunmen)
local BaseConfig = require(ReplicatedStorage.Shared.Config.BaseConfig)

local Base = {}

local function findGunman(data: Types.PlayerData, uid: string): Types.GunmanInstance?
	for _, gunman in data.gunmen do
		if gunman.uid == uid then
			return gunman
		end
	end
	return nil
end

local function isWholeAmount(amount: number): boolean
	return amount == amount and amount >= 1 and amount % 1 == 0
end

-- Total cash per second from every placed Gunman.
function Base.incomePerSecond(data: Types.PlayerData): number
	local total = 0
	for _, uid in data.slots do
		local gunman = findGunman(data, uid)
		if gunman then
			local def = Gunmen.get(gunman.id)
			if def then
				total += Gunmen.income(def, gunman.rarity)
			end
		end
	end
	return total
end

-- Banks income since the last visit into the Vault. Time counts in whole seconds,
-- and each call is capped at `capSeconds`; time over the cap is lost on purpose.
-- Returns the amount banked.
function Base.accrue(data: Types.PlayerData, now: number, capSeconds: number): number
	assert(capSeconds >= 0, "cap must not be negative")
	if now <= data.lastSeenUnix then
		return 0
	end

	local elapsed = math.min(math.floor(now - data.lastSeenUnix), capSeconds)
	local earned = Base.incomePerSecond(data) * elapsed
	data.vaultCash += earned
	data.lastSeenUnix = now
	return earned
end

-- The lowest owned slot with no Gunman in it, or nil if every owned slot is full.
function Base.firstFreeSlot(data: Types.PlayerData): number?
	for slot = 1, data.slotCount do
		if data.slots[slot] == nil then
			return slot
		end
	end
	return nil
end

-- Puts an owned Gunman into a slot. Returns (true, nil) or (false, reason).
-- Reasons: "unknown_gunman", "already_placed", "slot_out_of_range", "slot_occupied".
function Base.placeGunman(data: Types.PlayerData, uid: string, slot: number): (boolean, string?)
	if findGunman(data, uid) == nil then
		return false, "unknown_gunman"
	end
	for _, placed in data.slots do
		if placed == uid then
			return false, "already_placed"
		end
	end
	if slot < 1 or slot > data.slotCount or slot % 1 ~= 0 then
		return false, "slot_out_of_range"
	end
	if data.slots[slot] ~= nil then
		return false, "slot_occupied"
	end

	data.slots[slot] = uid
	return true, nil
end

-- Buys a shop Gunman for its fixed price. Returns (true, nil) or (false, reason).
-- Reasons: "unknown_gunman_def", "not_for_sale", "layer_locked", "duplicate_uid", "insufficient_cash".
function Base.buyGunman(data: Types.PlayerData, gunmanId: string, uid: string): (boolean, string?)
	local def = Gunmen.get(gunmanId)
	if def == nil then
		return false, "unknown_gunman_def"
	end
	if not def.shop then
		return false, "not_for_sale"
	end
	if def.layer > data.layerUnlocked then
		return false, "layer_locked"
	end
	if findGunman(data, uid) ~= nil then
		return false, "duplicate_uid"
	end
	if data.cash < def.price then
		return false, "insufficient_cash"
	end

	data.cash -= def.price
	table.insert(data.gunmen, { uid = uid, id = gunmanId, rarity = "Common" })
	return true, nil
end

-- Buys one more Base Slot. Returns (true, nil) or (false, reason).
-- Reasons: "max_slots", "insufficient_cash".
function Base.buySlot(data: Types.PlayerData): (boolean, string?)
	if data.slotCount >= BaseConfig.MAX_SLOTS then
		return false, "max_slots"
	end
	local cost = BaseConfig.slotCost(data.slotCount + 1)
	if data.cash < cost then
		return false, "insufficient_cash"
	end

	data.cash -= cost
	data.slotCount += 1
	return true, nil
end

-- Moves cash from the wallet into the Vault. Returns (true, nil) or (false, reason).
-- Reasons: "invalid_amount", "insufficient_cash".
function Base.deposit(data: Types.PlayerData, amount: number): (boolean, string?)
	if not isWholeAmount(amount) then
		return false, "invalid_amount"
	end
	if data.cash < amount then
		return false, "insufficient_cash"
	end

	data.cash -= amount
	data.vaultCash += amount
	return true, nil
end

-- Moves cash from the Vault into the wallet. Returns (true, nil) or (false, reason).
-- Reasons: "invalid_amount", "insufficient_vault".
function Base.withdraw(data: Types.PlayerData, amount: number): (boolean, string?)
	if not isWholeAmount(amount) then
		return false, "invalid_amount"
	end
	if data.vaultCash < amount then
		return false, "insufficient_vault"
	end

	data.vaultCash -= amount
	data.cash += amount
	return true, nil
end

return Base
