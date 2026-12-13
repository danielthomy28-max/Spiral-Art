--!strict
-- Tests for the Gunman tuning values and pose math (Shared/Gunman, Shared/Config/GunmanTuning).
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage.Shared
	local GunmanTuning = require(Shared.Config.GunmanTuning)
	local GunmanPose = require(Shared.Gunman.GunmanPose)
	local expect = t.expect

	-- Float comparison with a small tolerance, since sin() and step math are not exact.
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local values = GunmanTuning.DEFAULTS

	-- Default values are inside their ranges, so the panel starts somewhere valid.
	t.test("every default is inside its range", function()
		local current: any = values
		for key, range in GunmanTuning.RANGES do
			expect.truthy(current[key] >= range.min and current[key] <= range.max)
		end
	end)

	-- Stepping up moves one step.
	t.test("adjust moves a value up one step", function()
		local bumped = GunmanTuning.adjust(values, "bobHeight", 1)
		expect.truthy(near(bumped.bobHeight, values.bobHeight + 0.05))
	end)

	-- Stepping down moves one step.
	t.test("adjust moves a value down one step", function()
		local lowered = GunmanTuning.adjust(values, "aimSweep", -1)
		expect.truthy(near(lowered.aimSweep, values.aimSweep - 5))
	end)

	-- Repeated presses land exactly on the step, with no drift.
	t.test("ten presses of 0.05 land on 0.5", function()
		local current = table.clone(values)
		current.bobHeight = 0
		for _ = 1, 10 do
			current = GunmanTuning.adjust(current, "bobHeight", 1)
		end
		expect.truthy(near(current.bobHeight, 0.5))
	end)

	-- A value stops at its ceiling and floor.
	t.test("adjust clamps to the range", function()
		local maxed = values
		for _ = 1, 40 do
			maxed = GunmanTuning.adjust(maxed, "recoilTime", 1)
		end
		expect.truthy(near(maxed.recoilTime, GunmanTuning.RANGES.recoilTime.max))
		local floor = values
		for _ = 1, 40 do
			floor = GunmanTuning.adjust(floor, "recoilTime", -1)
		end
		expect.truthy(near(floor.recoilTime, GunmanTuning.RANGES.recoilTime.min))
	end)

	-- Changing one value leaves the others alone.
	t.test("adjust changes only the chosen key", function()
		local bumped = GunmanTuning.adjust(values, "bobSpeed", 1)
		expect.truthy(near(bumped.bobHeight, values.bobHeight))
		expect.truthy(near(bumped.aimSweep, values.aimSweep))
	end)

	-- adjust does not change the table it was given.
	t.test("adjust returns a copy", function()
		local before = values.bobSpeed
		GunmanTuning.adjust(values, "bobSpeed", 1)
		expect.truthy(near(values.bobSpeed, before))
	end)

	-- An unknown key is an error, so a typo can't silently do nothing.
	t.test("adjust rejects an unknown key", function()
		expect.throws(function()
			GunmanTuning.adjust(values, "bobHieght", 1)
		end)
	end)

	-- At the start of the cycle the body is centred, facing forward.
	t.test("at time zero the body is centred and not turned", function()
		local pose = GunmanPose.at(values, 0, math.huge)
		expect.truthy(near(pose.bobY, 0))
		expect.truthy(near(pose.yawDeg, 0))
	end)

	-- Bob reaches its full height a quarter of a cycle in.
	t.test("bob reaches its full height at a quarter cycle", function()
		local quick = table.clone(values)
		quick.bobSpeed = 1
		local pose = GunmanPose.at(quick, 0.25, math.huge)
		expect.truthy(near(pose.bobY, quick.bobHeight))
	end)

	-- The aim never turns the body past its sweep.
	t.test("yaw stays within the aim sweep", function()
		for step = 0, 100 do
			local pose = GunmanPose.at(values, step * 0.37, math.huge)
			expect.truthy(math.abs(pose.yawDeg) <= values.aimSweep + 1e-9)
		end
	end)

	-- With no shot yet there is no recoil and no flash.
	t.test("no shot means no recoil and no flash", function()
		local pose = GunmanPose.at(values, 3, math.huge)
		expect.truthy(near(pose.recoilZ, 0))
		expect.falsy(pose.flashing)
	end)

	-- The gun is at full recoil the moment it fires.
	t.test("a fresh shot gives full recoil", function()
		local pose = GunmanPose.at(values, 3, 0)
		expect.truthy(near(pose.recoilZ, values.recoilDistance))
	end)

	-- Recoil is gone once the recovery time has passed.
	t.test("recoil is gone after the recovery time", function()
		local pose = GunmanPose.at(values, 3, values.recoilTime)
		expect.truthy(near(pose.recoilZ, 0))
	end)

	-- The flash is on for its time and then goes off.
	t.test("muzzle flash is on only for its time", function()
		expect.truthy(GunmanPose.at(values, 3, 0).flashing)
		expect.falsy(GunmanPose.at(values, 3, values.muzzleFlashTime).flashing)
	end)

	-- A time before the shot (clock noise) doesn't give more than full recoil.
	t.test("a negative time since the shot is treated as zero", function()
		local pose = GunmanPose.at(values, 3, -0.5)
		expect.truthy(near(pose.recoilZ, values.recoilDistance))
	end)
end
