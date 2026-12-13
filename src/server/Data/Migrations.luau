--!strict
-- Upgrades saved player data to the current schema version, one step at a time.
-- To add version N+1: add a function under steps[N] that takes the version N
-- table and returns the version N+1 table, then bump CURRENT_VERSION.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDefaults = require(ReplicatedStorage.Shared.Config.PlayerDefaults)
local BaseConfig = require(ReplicatedStorage.Shared.Config.BaseConfig)

local Migrations = {}

local CURRENT_VERSION = PlayerDefaults.SCHEMA_VERSION

-- steps[v] upgrades a version-v save to version v+1.
local steps: { [number]: (any) -> any } = {
	-- v1 -> v2: add the base slot count. Existing players start with the default count.
	[1] = function(data: any): any
		data.slotCount = BaseConfig.START_SLOTS
		return data
	end,
	-- v2 -> v3: add the Hideout plot preference. Older players have none yet and get a plot on join.
	[2] = function(data: any): any
		return data
	end,
	-- v3 -> v4: add the steal fields. createdUnix is 0 for saves from before this version, so
	-- veterans are not treated as brand-new accounts and skip the new-player protection.
	[3] = function(data: any): any
		data.createdUnix = 0
		data.robbedAt = {}
		data.protectedUntil = 0
		return data
	end,
}

Migrations.CURRENT_VERSION = CURRENT_VERSION

-- Returns the save upgraded to CURRENT_VERSION.
-- Errors on a non-table, a missing or non-integer version, or a save from a newer version.
-- Errors are deliberate: loading a newer save with old code would silently drop fields.
function Migrations.migrate(data: any): any
	assert(type(data) == "table", "save data must be a table")
	local version = data.schemaVersion
	assert(type(version) == "number" and version >= 1 and version % 1 == 0, "save has no valid schemaVersion")
	assert(
		version <= CURRENT_VERSION,
		`save is from newer schema version {version}; this server runs {CURRENT_VERSION}`
	)

	while version < CURRENT_VERSION do
		local step = steps[version]
		assert(step, `no migration step from version {version}`)
		data = step(data)
		version += 1
		data.schemaVersion = version
	end
	return data
end

return Migrations
