--!strict
-- Drill kit effects: builds all particle emitters, trails and lights for a drill. Everything starts
-- DISABLED; the client controller turns them on while the drill is running.
-- Only uses built-in Roblox particle textures, so there are no asset IDs to upload.

local Config = require(script.Parent.DrillConfig)

local VFX = {}

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE_TEX = "rbxasset://textures/particles/fire_main.dds"
local SMOKE_TEX = "rbxasset://textures/particles/smoke_main.dds"

local function colorSeq(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

local function emitter(parent: Instance, name: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- tipAttachment lives on the Bit; auraRoot is a hidden part welded to the Handle.
function VFX.Build(tool: Tool, bit: BasePart, handle: BasePart, tier: number)
	local cfg = Config.Tiers[tier]
	local fx = Instance.new("Folder")
	fx.Name = "VFX"
	fx.Parent = tool

	-- Hidden anchor for aura/rings, sitting around the collar, welded to the (non-spinning) handle
	local root = Instance.new("Part")
	root.Name = "FXRoot"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root.Massless = true
	local auraCF = bit.CFrame * CFrame.new(0, -bit.Size.Y * 0.1, 0)
	root.CFrame = auraCF
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = handle, root
	w.C0 = handle.CFrame:Inverse() * auraCF
	w.Parent = root
	root.Parent = tool

	-- Tip attachment (on the spinning bit, but on the axis so rotation doesn't matter)
	local tip = Instance.new("Attachment")
	tip.Name = "TipAttachment"
	tip.Position = Vector3.new(0, bit.Size.Y / 2, 0)
	tip.Parent = bit

	local aura = Instance.new("Attachment")
	aura.Name = "AuraAttachment"
	aura.Parent = root

	local primary, secondary = cfg.FxPrimary, cfg.FxSecondary

	-- 1) Sparks fly off the tip
	emitter(tip, "Sparks", {
		Texture = SPARK_TEX,
		Color = colorSeq(primary, secondary),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(8, 22),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -25, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
	}):SetAttribute("BaseRate", cfg.SparkRate)

	-- 2) Jagged flame-shard aura wrapping the drill (tiers 3-7)
	if cfg.AuraRate > 0 then
		local a = emitter(aura, "AuraShards", {
			Texture = FIRE_TEX,
			Color = colorSeq(primary, secondary),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.6),
				NumberSequenceKeypoint.new(0.4, 1.6 + cfg.Light * 0.15),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Lifetime = NumberRange.new(0.35, 0.7),
			Speed = NumberRange.new(2, 6),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Acceleration = Vector3.new(0, 4, 0),
			LockedToPart = false,
		})
		a:SetAttribute("BaseRate", cfg.AuraRate)
	end

	-- 3) Rock chunks + dust (tiers 2, 6, 7)
	if cfg.Debris then
		local d = emitter(tip, "Debris", {
			Texture = SMOKE_TEX,
			Color = ColorSequence.new(Color3.fromRGB(70, 66, 66), Color3.fromRGB(35, 32, 32)),
			LightEmission = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.9) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.6, 1.2),
			Speed = NumberRange.new(10, 24),
			SpreadAngle = Vector2.new(80, 80),
			Acceleration = Vector3.new(0, -40, 0),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-200, 200),
		})
		d:SetAttribute("BaseRate", 14 + tier * 3)
	end

	-- 4) Pulsing 4-point star flare at the tip (Rate=0; client calls :Emit on a beat)
	if cfg.Starburst then
		emitter(tip, "Starburst", {
			Texture = SPARK_TEX,
			Color = colorSeq(Color3.new(1, 1, 1), primary),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, cfg.StarSize * 0.4),
				NumberSequenceKeypoint.new(0.3, cfg.StarSize),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.14, 0.2),
			Speed = NumberRange.new(0, 0),
			Rotation = NumberRange.new(0, 45),
			LockedToPart = true,
		})
	end

	-- 5) Orbiting swirl ribbons: pivots spin (client), trails draw the ring
	local radius = bit.Size.X / 2 * 1.3
	for i = 1, cfg.RingCount do
		local pivot = Instance.new("Part")
		pivot.Name = "RingPivot" .. i
		pivot.Size = Vector3.new(0.1, 0.1, 0.1)
		pivot.Transparency = 1
		pivot.CanCollide, pivot.CanQuery, pivot.CanTouch = false, false, false
		pivot.Massless = true
		pivot.CFrame = root.CFrame
		local pw = Instance.new("Weld")
		pw.Name = "PivotWeld"
		pw.Part0, pw.Part1 = root, pivot
		pw.Parent = pivot
		pivot:SetAttribute("Tilt", math.rad(cfg.RingTilts[i] or 0))
		pivot:SetAttribute("Dir", if i % 2 == 0 then -1 else 1)
		pivot:SetAttribute("Speed", 1.4 + 0.35 * i)
		pivot:SetAttribute("Phase", i * 1.7)

		local yOff = (i - (cfg.RingCount + 1) / 2) * 0.55
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(radius * (1 + 0.06 * i), yOff, 0)
		a0.Parent = pivot
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(radius * (1 + 0.06 * i), yOff + 0.35, 0)
		a1.Parent = pivot

		local tr = Instance.new("Trail")
		tr.Name = "Swirl"
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.4
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.FaceCamera = true
		tr.Enabled = false
		tr.Color = ColorSequence.new(if i % 2 == 0 then secondary else primary, secondary)
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		tr.Parent = pivot
		pivot.Parent = tool
	end

	-- 6) Glow
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = primary
	light.Range = 8 + cfg.Light * 3
	light.Brightness = 0
	light:SetAttribute("MaxBrightness", cfg.Light)
	light.Parent = root

	return fx
end

-- Expanding neon shockwave ring at the tip. Safe to call from any client.
function VFX.Shockwave(bit: BasePart, tier: number)
	local cfg = Config.Tiers[tier]
	if not cfg.Shockwave then
		return
	end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = cfg.FxPrimary
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
	ring.Transparency = 0.2
	ring.Size = Vector3.new(0.12, 1, 1)
	-- Cylinder's long axis is X, so rotate so the ring lies perpendicular to the drill axis
	ring.CFrame = bit.CFrame * CFrame.new(0, bit.Size.Y / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	local TweenService = game:GetService("TweenService")
	local target = 5 + cfg.Light * 2.5
	local tw = TweenService:Create(
		ring,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.05, target, target), Transparency = 1 }
	)
	tw:Play()
	game:GetService("Debris"):AddItem(ring, 0.5)
end

return VFX
