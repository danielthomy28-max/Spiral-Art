--!strict
-- Tests for Data/DataService: loading, session locks, saving, and store failures.
-- Uses FakeStore and an injected clock, so the results are deterministic.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local DataService = require(ServerScriptService.Server.Data.DataService)
	local FakeStore = require(ServerScriptService.Server.Tests.FakeStore)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	local USER = 42
	local KEY = "User_42"

	-- Builds a service with a fresh store and a clock the test controls.
	local function makeService(serverId: string, store, clock: { now: number })
		return DataService.new({
			store = store,
			serverId = serverId,
			now = function()
				return clock.now
			end,
			lockTimeoutSeconds = 1800,
		})
	end

	-- A stored record that is still locked by another live server.
	local function lockedByOther(clockNow: number)
		local record = PlayerDefaults.new(clockNow)
		record.cash = 999
		record.sessionLock = { serverId = "other", lockedAt = clockNow }
		return record
	end

	-- Keys follow the fixed User_<UserId> pattern used for right-to-be-forgotten.
	t.test("key is User_ followed by the user id", function()
		local svc = makeService("A", FakeStore.new(), { now = 1000 })
		expect.equal(svc:keyFor(USER), KEY)
	end)

	-- Empty server ids would make every lock look like our own.
	t.test("empty serverId is rejected", function()
		expect.throws(function()
			makeService("", FakeStore.new(), { now = 1000 })
		end)
	end)

	-- A brand-new player gets default data and this server's lock.
	t.test("new player receives defaults and a lock", function()
		local clock = { now = 1000 }
		local svc = makeService("A", FakeStore.new(), clock)
		local status, data = svc:load(USER)
		expect.equal(status, "loaded")
		expect.equal(data.cash, 0)
		expect.equal(data.sessionLock.serverId, "A")
	end)

	-- A returning player with no lock loads their saved data.
	t.test("returning player loads saved cash", function()
		local saved = PlayerDefaults.new(1000)
		saved.cash = 50
		local svc = makeService("A", FakeStore.new({ [KEY] = saved }), { now = 1000 })
		local status, data = svc:load(USER)
		expect.equal(status, "loaded")
		expect.equal(data.cash, 50)
	end)

	-- A live lock from another server blocks the load and leaves that record untouched.
	t.test("live lock from another server blocks load", function()
		local store = FakeStore.new({ [KEY] = lockedByOther(1000) })
		local svc = makeService("A", store, { now = 1000 })
		local status, data = svc:load(USER)
		expect.equal(status, "locked")
		expect.falsy(data)
		expect.equal(store.writes, 0)
	end)

	-- A lock older than the timeout is treated as abandoned and can be taken over.
	t.test("stale lock from another server is taken over", function()
		local store = FakeStore.new({ [KEY] = lockedByOther(1000) })
		local svc = makeService("A", store, { now = 1000 + 1801 })
		local status, data = svc:load(USER)
		expect.equal(status, "loaded")
		expect.equal(data.sessionLock.serverId, "A")
	end)

	-- A lock exactly at the timeout boundary is still held (strictly older is stale).
	t.test("lock at exactly the timeout is still held", function()
		local store = FakeStore.new({ [KEY] = lockedByOther(1000) })
		local svc = makeService("A", store, { now = 1000 + 1800 })
		local status = svc:load(USER)
		expect.equal(status, "locked")
	end)

	-- A store failure during load reports "error" and returns no data.
	t.test("store failure on load reports error", function()
		local store = FakeStore.new()
		store.failNext = true
		local svc = makeService("A", store, { now = 1000 })
		local status, data = svc:load(USER)
		expect.equal(status, "error")
		expect.falsy(data)
	end)

	-- Saving while holding the lock writes the new cash and keeps the lock.
	t.test("save with our lock writes new data and keeps the lock", function()
		local store = FakeStore.new()
		local svc = makeService("A", store, { now = 1000 })
		local _, data = svc:load(USER)
		data.cash = 10
		expect.equal(svc:save(USER, data), "saved")
		expect.equal(store.data[KEY].cash, 10)
		expect.equal(store.data[KEY].sessionLock.serverId, "A")
	end)

	-- If another server took the lock after we loaded, our save is refused.
	t.test("save after losing the lock is refused", function()
		local store = FakeStore.new()
		local svc = makeService("A", store, { now = 1000 })
		local _, data = svc:load(USER)
		store.data[KEY].sessionLock = { serverId = "B", lockedAt = 1000 }
		data.cash = 10
		expect.equal(svc:save(USER, data), "lost_lock")
		expect.equal(store.data[KEY].sessionLock.serverId, "B")
		expect.equal(store.data[KEY].cash, 0)
	end)

	-- Release writes the data and removes our lock so the next server can load.
	t.test("release writes data and clears the lock", function()
		local store = FakeStore.new()
		local svc = makeService("A", store, { now = 1000 })
		local _, data = svc:load(USER)
		data.cash = 25
		expect.equal(svc:release(USER, data), "saved")
		expect.equal(store.data[KEY].cash, 25)
		expect.falsy(store.data[KEY].sessionLock)
	end)

	-- A store failure during save reports "error" and does not throw.
	t.test("store failure on save reports error", function()
		local store = FakeStore.new()
		local svc = makeService("A", store, { now = 1000 })
		local _, data = svc:load(USER)
		store.failNext = true
		expect.equal(svc:save(USER, data), "error")
	end)
end
