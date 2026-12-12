--!strict
-- Base tuning: slot counts, slot prices, and the offline income cap.
-- See docs/gdd.md section 8. Live tuning values can move to ConfigService later.

local BaseConfig = {}

BaseConfig.START_SLOTS = 4
BaseConfig.MAX_SLOTS = 12

-- Price of growing the slot count to `newCount`: 500 for the 5th slot, 750 for the 6th, and so on.
BaseConfig.SLOT_COST_STEP = 250

-- Most seconds of Gunmen income banked while a player is away.
BaseConfig.OFFLINE_CAP_SECONDS = 7200

function BaseConfig.slotCost(newCount: number): number
	return BaseConfig.SLOT_COST_STEP * (newCount - 3)
end

return BaseConfig
