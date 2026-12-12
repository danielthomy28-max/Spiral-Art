--!strict
-- Built-in unit test runner. Finds every case module under this folder's Cases
-- folder and runs it. Run from Studio in Play mode, server side:
--   require(game.ServerScriptService.Server.Tests.TestRunner)(filter, timeout)
--   filter   optional string; runs only case modules whose name contains it
--   timeout  optional seconds per case (default 5)
-- Each case module returns function(t) ... end, and registers cases with
-- t.test(name, fn) and asserts with t.expect.

local expect = {}

local function fmt(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

function expect.equal(actual: any, expected: any)
	if actual ~= expected then
		error(string.format("expected %s, got %s", fmt(expected), fmt(actual)), 2)
	end
end

function expect.truthy(value: any)
	if not value then
		error(string.format("expected truthy, got %s", fmt(value)), 2)
	end
end

function expect.falsy(value: any)
	if value then
		error(string.format("expected falsy, got %s", fmt(value)), 2)
	end
end

function expect.near(actual: any, expected: number, tolerance: number?)
	local t = tolerance or 1e-6
	if type(actual) ~= "number" or math.abs(actual - expected) > t then
		error(string.format("expected %s within %s of %s", fmt(actual), fmt(t), fmt(expected)), 2)
	end
end

-- Asserts that fn raises an error. Returns the error message.
function expect.throws(fn: () -> ()): string
	local ok, err = pcall(fn)
	if ok then
		error("expected the function to throw, but it returned normally", 2)
	end
	return tostring(err)
end

function expect.deepEqual(actual: any, expected: any)
	local function eq(a: any, b: any): boolean
		if a == b then
			return true
		end
		if type(a) ~= "table" or type(b) ~= "table" then
			return false
		end
		for k, v in a do
			if not eq(v, b[k]) then
				return false
			end
		end
		for k in b do
			if a[k] == nil then
				return false
			end
		end
		return true
	end
	if not eq(actual, expected) then
		error("tables are not deeply equal", 2)
	end
end

-- Runs one case. A case that waits longer than `timeout` is reported as timed out.
-- A case that never yields cannot be stopped; the timeout only bounds waiting.
local function runOne(fn: () -> (), timeout: number): (string, number, string?)
	local done, ok, err = false, false, nil
	local startClock = os.clock()
	task.spawn(function()
		ok, err = pcall(fn)
		done = true
	end)
	local waited = 0
	while not done and waited < timeout do
		waited += task.wait()
	end
	local elapsed = os.clock() - startClock
	if not done then
		return "timeout", elapsed, string.format("exceeded %.1fs", timeout)
	elseif ok then
		return "pass", elapsed, nil
	else
		return "fail", elapsed, tostring(err)
	end
end

return function(filter: string?, timeout: number?)
	local limit = timeout or 5
	local totals = { run = 0, passed = 0, failed = 0 }
	local sessionStart = os.clock()

	local casesFolder = script.Parent:FindFirstChild("Cases")
	assert(casesFolder, "Tests/Cases folder is missing")

	for _, module in casesFolder:GetDescendants() do
		if module:IsA("ModuleScript") and (filter == nil or string.find(module.Name, filter, 1, true) ~= nil) then
			local okRequire, caseFn = pcall(require, module)
			if not okRequire or type(caseFn) ~= "function" then
				totals.run += 1
				totals.failed += 1
				warn(string.format("[FAIL] %s | case did not return a function: %s", module.Name, tostring(caseFn)))
			else
				local t = { expect = expect }
				function t.test(name: string, fn: () -> ())
					totals.run += 1
					local status, elapsed, message = runOne(fn, limit)
					if status == "pass" then
						totals.passed += 1
						print(string.format("[PASS] %s > %s (%.3fs)", module.Name, name, elapsed))
					else
						totals.failed += 1
						warn(
							string.format(
								"[%s] %s > %s (%.3fs) | %s",
								string.upper(status),
								module.Name,
								name,
								elapsed,
								tostring(message)
							)
						)
					end
				end
				local okBuild, buildErr = pcall(caseFn, t)
				if not okBuild then
					totals.run += 1
					totals.failed += 1
					warn(string.format("[FAIL] %s | error while building cases: %s", module.Name, tostring(buildErr)))
				end
			end
		end
	end

	print(
		string.format(
			"[SUMMARY] %d run, %d passed, %d failed, %.3fs",
			totals.run,
			totals.passed,
			totals.failed,
			os.clock() - sessionStart
		)
	)
	return totals
end
