--!strict
-- Default save data for a brand-new player (current schema version).
local Types = require(script.Parent.Parent.Types.PlayerData)
local BaseConfig = require(script.Parent.BaseConfig)

local PlayerDefaults = {}

PlayerDefaults.SCHEMA_VERSION = 4

-- Returns a fresh table every call, so callers can never share state.
function PlayerDefaults.new(nowUnix: number): Types.PlayerData
	return {
		schemaVersion = PlayerDefaults.SCHEMA_VERSION,
		cash = 0,
		backpack = {},
		backpackCapacity = 20,
		drills = {
			{ uid = "starter", id = "RookieDrill", rarity = "Common", stats = {} },
		},
		equippedDrillId = "starter",
		gunmen = {},
		slots = {},
		slotCount = BaseConfig.START_SLOTS,
		vaultCash = 0,
		layerUnlocked = 1,
		bossesDefeated = {},
		lastSeenUnix = nowUnix,
		createdUnix = nowUnix,
		robbedAt = {},
		protectedUntil = 0,
		stats = { steals = 0, stolenFrom = 0, mythicsFound = 0 },
		settings = { shieldEnabled = false },
	}
end

return PlayerDefaults
