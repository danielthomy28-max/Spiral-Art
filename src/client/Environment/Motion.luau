--!strict
-- Cosmetic motion: shooting stars across the sky, slow floating motes over the island, and a
-- gentle pulse on each tower glow. All of it is local to this client and anchored, with no
-- collision, queries, touch or shadows, so it cannot affect mining or interaction. Turn it off with
-- Motion.Enabled in Shared/Config/EnvironmentArt.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnvironmentArt = require(Shared.Config.EnvironmentArt)

local Motion = {}

local function cosmeticPart(folder: Folder, size: Vector3, position: Vector3): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = folder
	return part
end

-- One streak across the sky: a small part with a fading trail, tweened along a line.
local function shootingStar(folder: Folder)
	local start = Vector3.new(math.random(-900, 900), math.random(380, 620), math.random(-900, 900))
	local stop = start + Vector3.new(math.random(-500, 500), -math.random(150, 300), math.random(-500, 500))
	local part = cosmeticPart(folder, Vector3.new(0.5, 0.5, 0.5), start)

	local front = Instance.new("Attachment")
	front.Position = Vector3.new(0, 0, -0.25)
	front.Parent = part
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 0.25)
	back.Parent = part

	local trail = Instance.new("Trail")
	trail.Attachment0 = front
	trail.Attachment1 = back
	trail.Lifetime = 0.5
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 205, 130))
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Parent = part

	TweenService:Create(part, TweenInfo.new(1.2, Enum.EasingStyle.Linear), { Position = stop }):Play()
	task.delay(1.6, function()
		part:Destroy()
	end)
end

-- Sparse gold and cyan motes drifting up over the island.
local function motes(folder: Folder)
	local part = cosmeticPart(folder, Vector3.new(190, 1, 190), Vector3.new(0, 14, 0))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = EnvironmentArt.Motion.MoteRate
	emitter.Lifetime = NumberRange.new(6, 10)
	emitter.Speed = NumberRange.new(0.6, 1.4)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, 0.4, 0)
	emitter.Size = NumberSequence.new(0.35)
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 200, 110), Color3.fromRGB(120, 240, 255))
	emitter.LightEmission = 0.8
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = part
end

-- A slow in-and-out swell on a tower's glow ball.
local function pulse(glow: BasePart)
	local info =
		TweenInfo.new(EnvironmentArt.Motion.PulseTime / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(glow, info, { Size = glow.Size * 1.12 }):Play()
end

function Motion.start()
	local cfg = EnvironmentArt.Motion
	if not cfg.Enabled then
		return
	end
	task.spawn(function()
		local folder = Instance.new("Folder")
		folder.Name = "EnvironmentMotion"
		folder.Parent = Workspace

		local island = Workspace:WaitForChild("World"):WaitForChild("Island")
		for _, child in island:GetChildren() do
			if child.Name == "TowerGlow" and child:IsA("BasePart") then
				pulse(child)
			end
		end

		motes(folder)
		while true do
			task.wait(math.random(cfg.ShootingStarDelay[1], cfg.ShootingStarDelay[2]))
			shootingStar(folder)
		end
	end)
end

return Motion
