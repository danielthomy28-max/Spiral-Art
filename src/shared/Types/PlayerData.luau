--!strict
-- Player save data, schema version 4. See docs/architecture.md section 8.

export type DrillInstance = {
	uid: string, -- unique per drill, so two drills of one type can differ
	id: string, -- drill type id from Config/Drills
	rarity: string, -- "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic"
	stats: { [string]: number },
}

export type GunmanInstance = {
	uid: string,
	id: string,
	rarity: string,
}

export type PlayerData = {
	schemaVersion: number,
	cash: number, -- integer
	backpack: { [string]: number }, -- ore id -> count
	backpackCapacity: number,
	drills: { DrillInstance },
	equippedDrillId: string, -- uid of the equipped drill
	gunmen: { GunmanInstance },
	slots: { [number]: string }, -- slot index -> gunman uid (empty slots absent)
	slotCount: number, -- slots the player owns, from BaseConfig.START_SLOTS up to MAX_SLOTS
	hideout: number?, -- the Hideout plot the player last held; reused on join when it is free
	vaultCash: number,
	layerUnlocked: number, -- deepest layer reached
	bossesDefeated: { [string]: number },
	lastSeenUnix: number,
	createdUnix: number, -- when the account first got a save; 0 for saves older than schema v4
	robbedAt: { number }, -- unix times this Vault was robbed; only the last day is kept
	protectedUntil: number, -- unix time until which this Vault can't be robbed
	stats: { steals: number, stolenFrom: number, mythicsFound: number },
	settings: { shieldEnabled: boolean },
	sessionLock: { serverId: string, lockedAt: number }?,
}

return {}
