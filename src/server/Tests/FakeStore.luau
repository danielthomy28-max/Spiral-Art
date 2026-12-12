--!strict
-- In-memory stand-in for a DataStore, for tests. Same UpdateAsync shape as the real one.
-- Set `failNext = true` to make the next call error, for error-path tests.
local FakeStore = {}
FakeStore.__index = FakeStore

export type FakeStore = {
	data: { [string]: any },
	failNext: boolean,
	writes: number,
	UpdateAsync: (self: FakeStore, key: string, transform: (any) -> (any?, { number }?)) -> any?,
}

function FakeStore.new(initial: { [string]: any }?): FakeStore
	local self = setmetatable({}, FakeStore)
	self.data = initial or {}
	self.failNext = false
	self.writes = 0
	return self
end

-- Copies tables deeply, the way a real DataStore serializes values, so callers
-- never share references with what is stored.
local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[deepCopy(k)] = deepCopy(v)
	end
	return copy
end

function FakeStore:UpdateAsync(key: string, transform: (any) -> (any?, { number }?)): any?
	if self.failNext then
		self.failNext = false
		error("simulated store failure")
	end
	local newValue = transform(deepCopy(self.data[key]))
	if newValue ~= nil then
		self.data[key] = deepCopy(newValue)
		self.writes += 1
	end
	return newValue
end

return FakeStore
