--!strict
-- Default save data for a brand-new player (schema version 1).
local Types = require(script.Parent.Parent.Types.PlayerData)

local PlayerDefaults = {}

PlayerDefaults.SCHEMA_VERSION = 1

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
		vaultCash = 0,
		layerUnlocked = 1,
		bossesDefeated = {},
		lastSeenUnix = nowUnix,
		stats = { steals = 0, stolenFrom = 0, mythicsFound = 0 },
		settings = { shieldEnabled = false },
	}
end

return PlayerDefaults
