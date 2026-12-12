--!strict
-- Loads and saves player data with a session lock, so two servers never
-- write the same player at once. See docs/architecture.md section 4.1.
--
-- `store` needs one method: UpdateAsync(key, transform). transform receives the
-- old value and returns (newValue, userIds). Returning nil cancels the write.
-- A real GlobalDataStore satisfies this directly.

local Types = require(game:GetService("ReplicatedStorage").Shared.Types.PlayerData)
local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
local Migrations = require(script.Parent.Migrations)

export type Store = {
	UpdateAsync: (self: any, key: string, transform: (any) -> (any?, { number }?)) -> any?,
}

export type LoadStatus = "loaded" | "locked" | "error"
export type SaveStatus = "saved" | "lost_lock" | "error"

export type Options = {
	store: Store,
	serverId: string,
	now: () -> number, -- injected so tests control time
	lockTimeoutSeconds: number?,
}

export type DataService = {
	load: (self: DataService, userId: number) -> (LoadStatus, Types.PlayerData?),
	save: (self: DataService, userId: number, data: Types.PlayerData) -> SaveStatus,
	release: (self: DataService, userId: number, data: Types.PlayerData) -> SaveStatus,
	keyFor: (self: DataService, userId: number) -> string,
}

local DEFAULT_LOCK_TIMEOUT = 1800 -- seconds; a lock older than this can be taken over

local DataService = {}
DataService.__index = DataService

function DataService.new(options: Options): DataService
	assert(options.serverId ~= "", "serverId must not be empty")
	local self = setmetatable({}, DataService)
	self._store = options.store
	self._serverId = options.serverId
	self._now = options.now
	self._lockTimeout = options.lockTimeoutSeconds or DEFAULT_LOCK_TIMEOUT
	return self
end

-- Fixed key pattern, so right-to-be-forgotten requests can find it.
function DataService:keyFor(userId: number): string
	return "User_" .. tostring(userId)
end

local function lockIsHeldElsewhere(self: any, existing: Types.PlayerData): boolean
	local lock = existing.sessionLock
	if lock == nil then
		return false
	end
	if lock.serverId == self._serverId then
		return false
	end
	-- Held while the lock is no older than the timeout; older than that is abandoned.
	return self._now() - lock.lockedAt <= self._lockTimeout
end

-- Takes the session lock and returns the player's data.
-- "locked" means another live server holds the lock; nothing is written.
-- "error" means the store failed; the caller must not save this session.
function DataService:load(userId: number): (LoadStatus, Types.PlayerData?)
	local key = self:keyFor(userId)
	local loaded: Types.PlayerData? = nil
	local outcome: LoadStatus = "error"

	local ok = pcall(function()
		self._store:UpdateAsync(key, function(old: any)
			if old == nil then
				local fresh = PlayerDefaults.new(self._now())
				fresh.sessionLock = { serverId = self._serverId, lockedAt = self._now() }
				loaded = fresh
				outcome = "loaded"
				return fresh, { userId }
			end

			local migrated = Migrations.migrate(old)
			if lockIsHeldElsewhere(self, migrated) then
				outcome = "locked"
				return nil -- cancel the write; leave the other server's lock alone
			end

			migrated.sessionLock = { serverId = self._serverId, lockedAt = self._now() }
			loaded = migrated
			outcome = "loaded"
			return migrated, { userId }
		end)
	end)

	if not ok then
		return "error", nil
	end
	if outcome == "loaded" then
		return "loaded", loaded
	end
	return outcome, nil
end

-- Writes data while this server still holds the lock. Keeps the lock.
function DataService:save(userId: number, data: Types.PlayerData): SaveStatus
	return self:_write(userId, data, true)
end

-- Writes data and drops this server's lock. Call on player leave.
function DataService:release(userId: number, data: Types.PlayerData): SaveStatus
	return self:_write(userId, data, false)
end

function DataService:_write(userId: number, data: Types.PlayerData, keepLock: boolean): SaveStatus
	local key = self:keyFor(userId)
	local outcome: SaveStatus = "error"

	local ok = pcall(function()
		self._store:UpdateAsync(key, function(old: any)
			if old ~= nil and old.sessionLock ~= nil and old.sessionLock.serverId ~= self._serverId then
				outcome = "lost_lock"
				return nil
			end

			local toWrite = table.clone(data)
			if keepLock then
				toWrite.sessionLock = { serverId = self._serverId, lockedAt = self._now() }
			else
				toWrite.sessionLock = nil
			end
			outcome = "saved"
			return toWrite, { userId }
		end)
	end)

	if not ok then
		return "error"
	end
	return outcome
end

return DataService
