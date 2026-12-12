--!strict
-- Upgrades saved player data to the current schema version, one step at a time.
-- To add version N+1: add a function under steps[N] that takes the version N
-- table and returns the version N+1 table, then bump CURRENT_VERSION.
local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)

local Migrations = {}

local CURRENT_VERSION = PlayerDefaults.SCHEMA_VERSION

-- steps[v] upgrades a version-v save to version v+1. Empty until v2 exists.
local steps: { [number]: (any) -> any } = {}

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
