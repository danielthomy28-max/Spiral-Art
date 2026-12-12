--!strict
-- Builds the greybox world at runtime: the mine, the shop, the Vault, and one boss per layer.
-- Every interaction is a ProximityPrompt with two attributes: Action (what to do) and
-- Target (what to do it to). The client reads these and sends the matching request.
-- The layout lives in code so it can be reviewed and changed without a Studio hand-edit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.Shared
local Spots = require(Shared.Config.Spots)
local Drills = require(Shared.Config.Drills)
local Gunmen = require(Shared.Config.Gunmen)
local Bosses = require(Shared.Config.Bosses)

local World = {}

local LAYER_SPACING = 60 -- studs between layers along X
local bossLabels: { [string]: { label: TextLabel, name: string } } = {}

local function makePart(name: string, size: Vector3, position: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.Parent = parent
	return part
end

local function addLabel(part: BasePart, text: string, height: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 36)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
	return label
end

-- A part with a prompt on it. The prompt's attributes tell the client what to send.
local function station(
	parent: Instance,
	name: string,
	position: Vector3,
	color: Color3,
	action: string,
	target: string,
	text: string
): Part
	local part = makePart(name, Vector3.new(6, 1, 6), position, color, parent)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 8
	prompt.HoldDuration = 0
	prompt:SetAttribute("Action", action)
	prompt:SetAttribute("Target", target)
	prompt.Parent = part
	addLabel(part, text, 2)
	return part
end

local function buildMine(root: Folder)
	local mine = Instance.new("Folder")
	mine.Name = "Mine"
	mine.Parent = root

	for layer = 1, 3 do
		local x = (layer - 1) * LAYER_SPACING
		local floor = makePart(
			"Layer" .. layer .. "Floor",
			Vector3.new(40, 2, 40),
			Vector3.new(x, -1, 0),
			Color3.fromRGB(120, 80, 50),
			mine
		)
		addLabel(floor, "Layer " .. layer, 4)

		local index = 0
		for _, spot in Spots.ALL do
			if spot.layer == layer then
				index += 1
				local pos = Vector3.new(x + (index - 2) * 8, 2, 0)
				station(mine, spot.id, pos, Color3.fromRGB(90, 60, 35), "Dig", spot.id, "Dig")
			end
		end

		local boss = Bosses.forLayer(layer)
		if boss then
			local bossPart =
				makePart(boss.id, Vector3.new(8, 8, 8), Vector3.new(x, 4, 24), Color3.fromRGB(170, 40, 40), mine)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Attack"
			prompt.ObjectText = boss.name
			prompt.MaxActivationDistance = 10
			prompt.HoldDuration = 0
			prompt:SetAttribute("Action", "Attack")
			prompt:SetAttribute("Target", boss.id)
			prompt.Parent = bossPart
			bossLabels[boss.id] = { label = addLabel(bossPart, boss.name, 6), name = boss.name }
		end
	end
end

local function buildShop(root: Folder)
	local shop = Instance.new("Folder")
	shop.Name = "Shop"
	shop.Parent = root

	local x = -40
	station(shop, "EquipBest", Vector3.new(x, 0.5, -26), Color3.fromRGB(200, 90, 40), "Equip", "", "Equip best drill")
	station(shop, "Sell", Vector3.new(x, 0.5, 0), Color3.fromRGB(60, 160, 80), "Sell", "", "Sell backpack")

	local z = 8
	for _, drill in Drills.ALL do
		if drill.price > 0 then
			station(
				shop,
				drill.id,
				Vector3.new(x, 0.5, z),
				Color3.fromRGB(60, 120, 200),
				"BuyDrill",
				drill.id,
				`Buy {drill.name} (${drill.price})`
			)
			z += 8
		end
	end
	for _, gunman in Gunmen.ALL do
		if gunman.shop then
			station(
				shop,
				gunman.id,
				Vector3.new(x, 0.5, z),
				Color3.fromRGB(200, 170, 60),
				"BuyGunman",
				gunman.id,
				`Hire {gunman.name} (${gunman.price})`
			)
			z += 8
		end
	end
	station(shop, "BaseSlot", Vector3.new(x, 0.5, z), Color3.fromRGB(140, 140, 160), "BuySlot", "", "Buy base slot")

	station(
		shop,
		"VaultDeposit",
		Vector3.new(x, 0.5, -10),
		Color3.fromRGB(90, 60, 160),
		"Deposit",
		"",
		"Deposit all to Vault"
	)
	station(
		shop,
		"VaultWithdraw",
		Vector3.new(x, 0.5, -18),
		Color3.fromRGB(90, 60, 160),
		"Withdraw",
		"",
		"Withdraw all from Vault"
	)
end

-- Builds the whole world under Workspace.World, replacing any earlier build.
function World.build()
	local old = Workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = Workspace

	buildMine(root)
	buildShop(root)
end

-- Shows a boss's health above its block. Called by the server after every change.
function World.showBoss(bossId: string, hp: number, maxHp: number, defeated: boolean)
	local entry = bossLabels[bossId]
	if entry == nil then
		return
	end
	if defeated then
		entry.label.Text = entry.name .. " (defeated)"
	else
		entry.label.Text = entry.name .. "  " .. tostring(hp) .. "/" .. tostring(maxHp)
	end
end

return World
