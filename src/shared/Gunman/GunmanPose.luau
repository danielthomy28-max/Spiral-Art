--!strict
-- Pose math for the Gunman: where the body and gun are at a given time. No Roblox objects,
-- so it can be unit tested. The visual (GunmanModel) applies these numbers to parts.

local GunmanTuning = require(script.Parent.Parent.Config.GunmanTuning)

local GunmanPose = {}

export type Pose = {
	bobY: number, -- studs above the base position
	yawDeg: number, -- degrees the body turns, left or right
	recoilZ: number, -- studs the gun is pushed back, 0 when not recoiling
	flashing: boolean, -- muzzle flash is on
}

-- The pose at time `t` in seconds. `sinceShot` is the seconds since the last shot,
-- or math.huge when the gun has not fired.
function GunmanPose.at(values: GunmanTuning.Values, t: number, sinceShot: number): Pose
	local bobY = math.sin(t * values.bobSpeed * 2 * math.pi) * values.bobHeight
	local yawDeg = math.sin(t * values.aimSpeed * 2 * math.pi) * values.aimSweep
	local since = math.max(0, sinceShot)
	local recoilZ = 0
	if since < values.recoilTime then
		recoilZ = (1 - since / values.recoilTime) * values.recoilDistance
	end
	return {
		bobY = bobY,
		yawDeg = yawDeg,
		recoilZ = recoilZ,
		flashing = since < values.muzzleFlashTime,
	}
end

return GunmanPose
