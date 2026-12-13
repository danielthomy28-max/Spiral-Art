--!strict
-- Drill kit builder (call from the SERVER). Turns an imported tier model (MeshParts: Bit, Collar,
-- Body, Trim, Clamps, Claws) into a ready-to-use Tool: colors, welds, spin joint, VFX, and the
-- "Drill" tag.

local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent.DrillConfig)
local VFX = require(script.Parent.DrillVFX)

local Builder = {}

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

	VFX.Build(tool, parts.Bit, handle, tier)
	CollectionService:AddTag(tool, "Drill")
	model:Destroy()
	return tool
end

return Builder
