--!strict
-- Payload checks for every client request. The server runs these before it
-- trusts anything a client sent. Each validator returns (true) or (false, reason).
-- Pure functions, so they are unit tested without a Player.

local Validators = {}

local MAX_ID_LENGTH = 64
local MAX_AMOUNT = 1e12 -- largest cash amount accepted in one request
local MAX_SLOTS = 12 -- matches the Base Slot cap in the GDD
local MAX_USER_ID = 2 ^ 53

-- Accepts only whole numbers in a safe range. Rejects NaN, inf, and fractions.
local function isInteger(value: any, min: number, max: number): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and value >= min and value <= max
end

local function isId(value: any): boolean
	return type(value) == "string" and #value >= 1 and #value <= MAX_ID_LENGTH
end

local function requireTable(payload: any): (boolean, string?)
	if type(payload) ~= "table" then
		return false, "payload must be a table"
	end
	return true, nil
end

-- Each validator takes the raw payload from the client.
Validators.RequestDig = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isId(payload.targetId) then
		return false, "targetId must be a string of 1 to 64 characters"
	end
	return true, nil
end

-- Sell takes no payload; it sells the whole backpack.
Validators.RequestSell = function(payload: any): (boolean, string?)
	if payload ~= nil then
		return false, "RequestSell takes no payload"
	end
	return true, nil
end

Validators.RequestBuy = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isId(payload.itemId) then
		return false, "itemId must be a string of 1 to 64 characters"
	end
	return true, nil
end

local function validateAmount(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isInteger(payload.amount, 1, MAX_AMOUNT) then
		return false, "amount must be a whole number from 1 to 1e12"
	end
	return true, nil
end

Validators.RequestDeposit = validateAmount
Validators.RequestWithdraw = validateAmount

Validators.RequestPlaceGunman = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isId(payload.gunmanUid) then
		return false, "gunmanUid must be a string of 1 to 64 characters"
	end
	if not isInteger(payload.slot, 1, MAX_SLOTS) then
		return false, "slot must be a whole number from 1 to 12"
	end
	return true, nil
end

Validators.RequestAttackBoss = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isId(payload.bossId) then
		return false, "bossId must be a string of 1 to 64 characters"
	end
	return true, nil
end

local function validateTargetUser(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isInteger(payload.targetUserId, 1, MAX_USER_ID) then
		return false, "targetUserId must be a positive whole number"
	end
	return true, nil
end

Validators.RequestStealStart = validateTargetUser
Validators.RequestStealCancel = validateTargetUser

Validators.RequestBuyGunman = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if not isId(payload.gunmanId) then
		return false, "gunmanId must be a string of 1 to 64 characters"
	end
	return true, nil
end

-- Buying a slot takes no payload.
Validators.RequestBuySlot = function(payload: any): (boolean, string?)
	if payload ~= nil then
		return false, "RequestBuySlot takes no payload"
	end
	return true, nil
end

-- Equipping the best drill takes no payload; the server picks the drill.
Validators.RequestEquip = function(payload: any): (boolean, string?)
	if payload ~= nil then
		return false, "RequestEquip takes no payload"
	end
	return true, nil
end

-- Fusion names the kind of item to fuse. The server picks which three items.
Validators.RequestFuse = function(payload: any): (boolean, string?)
	local ok, reason = requireTable(payload)
	if not ok then
		return false, reason
	end
	if payload.kind ~= "drill" and payload.kind ~= "gunman" then
		return false, "kind must be drill or gunman"
	end
	return true, nil
end

-- Asking for the current state takes no payload.
Validators.RequestState = function(payload: any): (boolean, string?)
	if payload ~= nil then
		return false, "RequestState takes no payload"
	end
	return true, nil
end

-- Returns the validator for a request name, or nil if the name is unknown.
function Validators.get(name: string): ((any) -> (boolean, string?))?
	local fn = (Validators :: any)[name]
	if type(fn) == "function" then
		return fn
	end
	return nil
end

return Validators
