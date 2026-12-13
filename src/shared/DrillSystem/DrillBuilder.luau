--!strict
-- Drill kit builder (call from the SERVER). Turns an imported tier model (MeshParts: Bit, Collar,
-- Body, Trim, Clamps, Claws) into a ready-to-use Tool: colors, welds, spin joint, VFX, and the
-- "Drill" tag.

local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent.DrillConfig)
local VFX = require(script.Parent.DrillVFX)

local Builder = {}

-- The imported Bit is a plain block. Rebuild it as stacked cylinders that taper to a point,
-- like the tier preview. Each layer is one segment along -Z, starting at the front of the Body.
local BIT_SEGMENT = 0.3
local BIT_RADII = { 0.45, 0.38, 0.31, 0.24, 0.17 }

local function buildBitLayers(bit: BasePart, cfg: any): { BasePart }
	local layers: { BasePart } = {}
	for i, r in BIT_RADII do
		local p = if i == 1 then bit else bit:Clone() :: BasePart
		p.Name = if i == 1 then "Bit" else "BitLayer"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(BIT_SEGMENT, 2 * r, 2 * r)
		p.CFrame = CFrame.new(0, 0, -1.5 - (i - 0.5) * BIT_SEGMENT) * CFrame.Angles(0, math.pi / 2, 0)
		p.Color = cfg.BitColor
		p.Material = cfg.BitMaterial
		p.Reflectance = cfg.BitReflectance
		p.Massless = true
		p.Anchored = false -- a cloned anchored bit would pin the whole tool in place
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		table.insert(layers, p)
	end
	return layers
end

-- Stand-in model for a tier with no model in ServerStorage/DrillModels. Same part names as the
-- imported models, built from plain blocks. Build() clones it, so it never needs to be parented.
function Builder.Generic(tier: number): Model
	local cfg = Config.Tiers[tier]
	assert(cfg, "Unknown drill tier " .. tostring(tier))
	local model = Instance.new("Model")
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Parent = model
	end
	block("Body", Vector3.new(0.8, 0.8, 3), CFrame.new(), cfg.DarkColor)
	block("Bit", Vector3.new(0.6, 0.6, 1.5), CFrame.new(0, 0, -2.2), cfg.BitColor)
	block("Collar", Vector3.new(1, 1, 0.4), CFrame.new(0, 0, -1.1), cfg.DarkColor)
	block("Trim", Vector3.new(0.9, 0.9, 0.15), CFrame.new(0, 0, 0.9), cfg.TrimColor)
	block("Clamps", Vector3.new(1.1, 0.4, 1.1), CFrame.new(0, 0, 0.3), Color3.fromRGB(45, 45, 52))
	return model
end

function Builder.Build(source: Instance, tier: number): Tool
	local cfg = Config.Tiers[tier]
	assert(cfg, "Unknown drill tier " .. tostring(tier))

	local model = source:Clone()
	local parts: { [string]: BasePart } = {}
	for _, name in Config.PartNames do
		local p = model:FindFirstChild(name, true)
		if p and p:IsA("BasePart") then
			parts[name] = p
		end
	end
	assert(parts.Body and parts.Bit, "Imported model needs MeshParts named 'Bit' and 'Body'")
	local bitLayers = buildBitLayers(parts.Bit, cfg)

	local tool = Instance.new("Tool")
	tool.Name = cfg.DisplayName
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = Config.Grip
	tool:SetAttribute("Tier", tier)
	tool:SetAttribute("Drilling", false)

	local handle = parts.Body
	handle.Name = "Handle"

	local colors = {
		Bit = cfg.BitColor,
		Collar = cfg.DarkColor,
		Handle = cfg.DarkColor,
		Trim = cfg.TrimColor,
		Clamps = Color3.fromRGB(45, 45, 52),
		Claws = cfg.TrimColor,
	}

	for name, p in parts do
		local key = if name == "Body" then "Handle" else name
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = key ~= "Handle"
		p.Color = colors[key] or cfg.DarkColor
		p.Material = Enum.Material.Metal
		p.Reflectance = 0
		if (key == "Handle" or key == "Collar") and cfg.BodyMaterial then
			p.Material = cfg.BodyMaterial
		end
		if key == "Bit" then
			p.Material = cfg.BitMaterial
			p.Reflectance = cfg.BitReflectance
		elseif key == "Trim" or key == "Claws" then
			p.Material = Enum.Material.Neon -- glowing red accents like the reference
			p.Color = cfg.TrimColor:Lerp(Color3.new(0, 0, 0), 0.25)
		end
	end

	-- Everything keeps its imported world CFrame; weld with explicit offsets (deterministic)
	for name, p in parts do
		if p ~= handle then
			if name == "Bit" then
				local motor = Instance.new("Motor6D")
				motor.Name = "BitMotor"
				motor.Part0, motor.Part1 = handle, p
				motor.C0 = handle.CFrame:Inverse() * p.CFrame
				motor.C1 = CFrame.new()
				motor.Parent = handle
			else
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = handle, p
				weld.C0 = handle.CFrame:Inverse() * p.CFrame
				weld.Parent = p
			end
		end
	end

	handle.Parent = tool
	for _, p in parts do
		if p ~= handle then
			p.Parent = tool
		end
	end

	-- The extra bit layers ride on the Bit, so the one BitMotor spins the whole cone
	for _, p in bitLayers do
		if p ~= parts.Bit then
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = parts.Bit, p
			weld.C0 = parts.Bit.CFrame:Inverse() * p.CFrame
			weld.Parent = p
			p.Parent = tool
		end
	end

	VFX.Build(tool, parts.Bit, handle, tier)
	CollectionService:AddTag(tool, "Drill")
	model:Destroy()
	return tool
end

return Builder
