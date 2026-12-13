--!strict
-- Tuning values for the Gunman visual: idle bob, aim sweep, recoil, and muzzle flash.
-- The Studio preview screen changes local copies while you play; it never writes this file.
-- When the numbers feel right, copy them here.

local GunmanTuning = {}

export type Values = {
	bobHeight: number, -- studs the body rises and falls
	bobSpeed: number, -- bob cycles per second
	aimSweep: number, -- degrees the body turns left and right
	aimSpeed: number, -- aim cycles per second
	recoilDistance: number, -- studs the gun is pushed back on a shot
	recoilTime: number, -- seconds for the gun to return after a shot
	fireInterval: number, -- seconds between shots on auto fire
	muzzleFlashTime: number, -- seconds the muzzle flash stays on
}

export type Range = { min: number, max: number, step: number }

-- Limits and step size for each value in the preview panel.
GunmanTuning.RANGES = {
	bobHeight = { min = 0, max = 0.6, step = 0.05 },
	bobSpeed = { min = 0, max = 4, step = 0.1 },
	aimSweep = { min = 0, max = 90, step = 5 },
	aimSpeed = { min = 0, max = 1, step = 0.05 },
	recoilDistance = { min = 0, max = 1, step = 0.05 },
	recoilTime = { min = 0.05, max = 1, step = 0.05 },
	fireInterval = { min = 0.1, max = 2, step = 0.1 },
	muzzleFlashTime = { min = 0.01, max = 0.3, step = 0.01 },
} :: { [string]: Range }

GunmanTuning.DEFAULTS = {
	bobHeight = 0.15,
	bobSpeed = 1.2,
	aimSweep = 35,
	aimSpeed = 0.2,
	recoilDistance = 0.25,
	recoilTime = 0.15,
	fireInterval = 0.6,
	muzzleFlashTime = 0.06,
} :: Values

-- Returns a copy of the values with one key moved by `dir` steps (+1 or -1), clamped to its range.
-- Errors if the key has no range, so a typo can't pass silently.
function GunmanTuning.adjust(values: Values, key: string, dir: number): Values
	local range = GunmanTuning.RANGES[key]
	assert(range ~= nil, `no range for {key}`)
	local copy = table.clone(values)
	local target: any = copy
	local current: number = target[key]
	local nextValue = math.clamp(current + dir * range.step, range.min, range.max)
	-- Snap to the step, so repeated presses don't drift (0.1 + 0.1 + ... is not exactly 0.2).
	nextValue = math.floor(nextValue / range.step + 0.5) * range.step
	target[key] = nextValue
	return copy
end

return GunmanTuning
