--!strict
-- The greybox Gunman: two legs, a body, a head, an arm, a gun, and a muzzle flash.
-- Every part sits at an offset from a root point on the ground, facing -Z. A pose only moves
-- the root and the gun, so a real model can replace these parts later as long as the names
-- Body, Gun, and Flash stay the same.

local GunmanPose = require(script.Parent.GunmanPose)

local GunmanModel = {}

export type Rig = {
	model: Model,
	parts: { [string]: BasePart },
}

local SKIN = Color3.fromRGB(230, 190, 150)
local CLOTH = Color3.fromRGB(70, 90, 60)
local DARK = Color3.fromRGB(50, 50, 60)
local METAL = Color3.fromRGB(40, 40, 46)
local FLASH = Color3.fromRGB(255, 200, 80)

local OFFSETS: { [string]: CFrame } = {
	LeftLeg = CFrame.new(-0.5, 1, 0),
	RightLeg = CFrame.new(0.5, 1, 0),
	Body = CFrame.new(0, 3.1, 0),
	Head = CFrame.new(0, 5.1, 0),
	LeftArm = CFrame.new(-1.4, 3.1, 0),
	RightArm = CFrame.new(1.4, 3.1, -0.4),
	Gun = CFrame.new(1.2, 3, -1.1),
	Flash = CFrame.new(1.2, 3, -2.4),
}

local SIZES: { [string]: Vector3 } = {
	LeftLeg = Vector3.new(0.9, 2, 0.9),
	RightLeg = Vector3.new(0.9, 2, 0.9),
	Body = Vector3.new(2, 2.2, 1.1),
	Head = Vector3.new(1.2, 1.2, 1.2),
	LeftArm = Vector3.new(0.8, 2, 0.8),
	RightArm = Vector3.new(0.8, 2, 0.8),
	Gun = Vector3.new(0.5, 0.5, 2),
	Flash = Vector3.new(0.6, 0.6, 0.6),
}

local COLORS: { [string]: Color3 } = {
	LeftLeg = DARK,
	RightLeg = DARK,
	Body = CLOTH,
	Head = SKIN,
	LeftArm = CLOTH,
	RightArm = CLOTH,
	Gun = METAL,
	Flash = FLASH,
}

-- Builds the Gunman under `parent`, anchored and not colliding. Returns the rig to pass to apply.
function GunmanModel.build(parent: Instance): Rig
	local model = Instance.new("Model")
	model.Name = "Gunman"
	local parts: { [string]: BasePart } = {}
	for name, offset in OFFSETS do
		local part = Instance.new("Part")
		part.Name = name
		part.Size = SIZES[name]
		part.Color = COLORS[name]
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = offset
		part.Parent = model
		parts[name] = part
	end
	local flash = parts.Flash
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	flash.Transparency = 1
	model.PrimaryPart = parts.Body
	model.Parent = parent
	return { model = model, parts = parts }
end

-- Moves every part to match the pose. `root` is where the Gunman stands.
function GunmanModel.apply(rig: Rig, root: CFrame, pose: GunmanPose.Pose)
	local body = root * CFrame.new(0, pose.bobY, 0) * CFrame.Angles(0, math.rad(pose.yawDeg), 0)
	local recoil = CFrame.new(0, 0, pose.recoilZ)
	for name, part in rig.parts do
		local offset = OFFSETS[name]
		if name == "Gun" or name == "Flash" then
			part.CFrame = body * offset * recoil
		else
			part.CFrame = body * offset
		end
	end
	rig.parts.Flash.Transparency = if pose.flashing then 0 else 1
end

return GunmanModel
