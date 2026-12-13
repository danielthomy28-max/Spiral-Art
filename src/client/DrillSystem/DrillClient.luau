--!strict
-- Drill kit client side. Animates EVERY drill in the game for every client: spin-up and wind-down,
-- orbiting swirl ribbons, spark/aura/star VFX, glow, recoil rattle, and camera shake for the owner.
-- Required once from the client boot script, which starts it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.DrillSystem.DrillConfig)
local VFX = require(ReplicatedStorage.Shared.DrillSystem.DrillVFX)

local player = Players.LocalPlayer

type State = {
	tool: Tool,
	cfg: any,
	tier: number,
	motor: Motor6D?,
	baseC0: CFrame,
	bit: BasePart?,
	light: PointLight?,
	emitters: { ParticleEmitter },
	star: ParticleEmitter?,
	trails: { Trail },
	pivots: { { part: Part, weld: Weld, base: CFrame } },
	speed: number,
	angle: number,
	active: boolean,
	starTimer: number,
	baseGrip: CFrame,
}

local states: { [Tool]: State } = {}

local function setActive(s: State, on: boolean)
	if s.active == on then
		return
	end
	s.active = on
	for _, e in s.emitters do
		e.Rate = if on then (e:GetAttribute("BaseRate") or 0) else 0
		e.Enabled = on
	end
	for _, t in s.trails do
		t.Enabled = on
	end
	if on then
		-- punchy start: burst of sparks + shockwave
		for _, e in s.emitters do
			if e.Name == "Sparks" then
				e:Emit(12 + s.tier * 3)
			end
		end
		if s.star then
			s.star:Emit(1)
		end
		if s.bit then
			VFX.Shockwave(s.bit, s.tier)
		end
	end
end

local function attach(tool: Tool)
	if states[tool] then
		return
	end
	local tier = tool:GetAttribute("Tier") or 1
	local cfg = Config.Tiers[tier]
	local vfx = tool:WaitForChild("VFX", 5)
	local handle = tool:WaitForChild("Handle", 5)
	if not (cfg and vfx and handle) then
		return
	end
	local motor = handle:WaitForChild("BitMotor", 5) :: Motor6D?
	local bit = tool:FindFirstChild("Bit") :: BasePart?

	local s: State = {
		tool = tool,
		cfg = cfg,
		tier = tier,
		motor = motor,
		-- Spin is written to C0 (not Transform): Transform writes do not take effect on tool Motor6Ds
		baseC0 = if motor then motor.C0 else CFrame.identity,
		bit = bit,
		light = tool:FindFirstChildWhichIsA("PointLight", true),
		emitters = {},
		star = nil,
		trails = {},
		pivots = {},
		speed = 0,
		angle = 0,
		active = false,
		starTimer = 0,
		baseGrip = tool.Grip,
	}
	for _, d in tool:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			if d.Name == "Starburst" then
				s.star = d
			else
				table.insert(s.emitters, d)
			end
		elseif d:IsA("Trail") then
			table.insert(s.trails, d)
		elseif d:IsA("Part") and d.Name:match("^RingPivot") then
			local weld = d:FindFirstChild("PivotWeld") :: Weld
			if weld then
				table.insert(s.pivots, { part = d, weld = weld, base = weld.C0 })
			end
		end
	end
	states[tool] = s

	local function sync()
		setActive(s, tool:GetAttribute("Drilling") == true)
	end
	tool:GetAttributeChangedSignal("Drilling"):Connect(sync)
	tool.AncestryChanged:Connect(function()
		if not tool:IsDescendantOf(game) then
			states[tool] = nil
		end
	end)
	sync()
end

CollectionService:GetInstanceAddedSignal("Drill"):Connect(function(i)
	if i:IsA("Tool") then
		task.spawn(attach, i)
	end
end)
for _, i in CollectionService:GetTagged("Drill") do
	if i:IsA("Tool") then
		task.spawn(attach, i)
	end
end

-- Hold the drill straight out in front of the character. The bit (its -Z end) points along the
-- character's LookVector, and the fist sits a little behind the middle of the body.
local function frontGrip(parent: Instance?): CFrame?
	if not (parent and parent:IsA("Model")) then
		return nil
	end
	local hand = (parent:FindFirstChild("RightHand") or parent:FindFirstChild("Right Arm")) :: BasePart?
	local root = parent:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (hand and root) then
		return nil
	end
	-- Tool.Grip is measured from the hand's RightGripAttachment, not from the hand's centre
	local gripAttach = hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local gripFrame = if gripAttach then gripAttach.WorldCFrame else hand.CFrame
	local forward = root.CFrame.LookVector
	local origin = gripFrame.Position + forward * 0.6
	return gripFrame:Inverse() * CFrame.lookAt(origin, origin + forward)
end

local function easeToward(cur: number, target: number, rate: number, dt: number): number
	return target + (cur - target) * math.exp(-rate * dt)
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local ownerShake = Vector3.zero
	for tool, s in states do
		-- only animate drills that are actually in a character/backpack-world (cheap guard)
		local equipped = tool.Parent ~= nil and tool.Parent:IsA("Model")
		if not equipped then
			if s.speed > 0.01 then
				s.speed = 0
			end
			continue
		end

		local cfg = s.cfg
		local target = if s.active then cfg.SpinSpeed else Config.IdleSpinSpeed
		local rate = if s.active then Config.SpinUpRate else Config.SpinDownRate
		s.speed = easeToward(s.speed, target, rate, dt)
		s.angle = (s.angle + s.speed * dt) % (math.pi * 2)
		local power = math.clamp(s.speed / cfg.SpinSpeed, 0, 1)
		s.baseGrip = frontGrip(tool.Parent) or s.baseGrip

		-- 1) bit spin
		if s.motor then
			s.motor.C0 = s.baseC0 * CFrame.Angles(s.angle, 0, 0)
		end

		-- 2) orbiting ribbons (spin faster with power; tilted for the helix look)
		for _, p in s.pivots do
			local dir = p.part:GetAttribute("Dir") or 1
			local sp = p.part:GetAttribute("Speed") or 1.5
			local tilt = p.part:GetAttribute("Tilt") or 0
			local phase = p.part:GetAttribute("Phase") or 0
			local a = phase + t * sp * 4 * dir * (0.4 + power)
			p.weld.C0 = p.base * CFrame.Angles(tilt, 0, tilt * 0.5) * CFrame.Angles(0, a, 0)
		end

		-- 3) glow follows power with a flicker
		if s.light then
			local max = s.light:GetAttribute("MaxBrightness") or 1
			s.light.Brightness = if s.active then max * (0.8 + 0.2 * math.noise(t * 14, 0.3)) * power else 0
		end

		-- 4) star flare pulses on a beat while drilling
		if s.star and s.active then
			s.starTimer += dt
			if s.starTimer > 0.16 then
				s.starTimer = 0
				s.star:Emit(1)
			end
		end

		-- 5) recoil rattle in the hand
		local rattle = if s.active then power else 0
		if rattle > 0.02 then
			local amp = 0.04 * rattle
			local n1, n2, n3 = math.noise(t * 40, 1.1), math.noise(t * 40, 2.2), math.noise(t * 40, 3.3)
			tool.Grip = s.baseGrip
				* CFrame.new(n1 * amp, n2 * amp, n3 * amp)
				* CFrame.Angles(n2 * amp * 0.6, 0, n3 * amp * 0.6)
		else
			tool.Grip = s.baseGrip
		end

		-- 6) camera shake (owner only)
		local char = player.Character
		if char and tool.Parent == char and s.active then
			ownerShake += Vector3.new(math.noise(t * 30, 5.5), math.noise(t * 30, 6.6), 0) * cfg.Shake * 2 * power
		end
	end

	local hum = if player.Character then player.Character:FindFirstChildOfClass("Humanoid") else nil
	if hum then
		hum.CameraOffset = hum.CameraOffset:Lerp(ownerShake, math.clamp(dt * 20, 0, 1))
	end
end)

return {}
