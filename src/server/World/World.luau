--!strict
-- Builds the greybox map at runtime, laid out to match the concept art: a floating island,
-- a square dig pit in the middle with three terraces (one per MVP layer), eight Hideout plots
-- around it, and stations at the compass points.
-- Every interaction is a ProximityPrompt with two attributes: Action (what to do) and
-- Target (what to do it to). The client reads these and sends the matching request.
-- Placeholder stations use the Info action, which only shows a notice.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.Shared
local Spots = require(Shared.Config.Spots)
local Drills = require(Shared.Config.Drills)
local Gunmen = require(Shared.Config.Gunmen)
local Bosses = require(Shared.Config.Bosses)

local World = {}

local ISLAND = 120 -- half-width of the island
local PIT = 32 -- half-width of the dig pit

local MapColors = require(Shared.Config.MapColors)
local GRASS = MapColors.GRASS
local DIRT = MapColors.DIRT
local ROCK = MapColors.ROCK
local ROAD = MapColors.ROAD
local TOWER = MapColors.TOWER
local ROOF = MapColors.ROOF
local WALL = MapColors.WALL
local PLOT = MapColors.PLOT
local FENCE = MapColors.FENCE
local GLOW = MapColors.GLOW
local TRIM = MapColors.TRIM
local PAD = MapColors.PAD

-- Boss labels, updated by the server as bosses take damage.
local bossLabels: { [string]: { label: TextLabel, name: string } } = {}

-- Per-plot parts the server updates: the twelve slot pads and the roof label, by plot index.
local plotPads: { [number]: { Part } } = {}
local plotLabels: { [number]: TextLabel } = {}
local plotPositions: { [number]: Vector3 } = {}
local stealPrompts: { [number]: ProximityPrompt } = {}

local function block(parent: Instance, name: string, size: Vector3, center: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = center
	part.Color = color
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A solid block whose top face sits at topY and which reaches `thick` studs down.
-- x and z are given as the two edges of the block on each axis.
local function slab(
	parent: Instance,
	name: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	topY: number,
	thick: number,
	color: Color3
): Part
	return block(
		parent,
		name,
		Vector3.new(x1 - x0, thick, z1 - z0),
		Vector3.new((x0 + x1) / 2, topY - thick / 2, (z0 + z1) / 2),
		color
	)
end

local function addLabel(part: BasePart, text: string, height: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 36)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80 -- hides labels from far away, so the overview is not cluttered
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

local function addPrompt(
	parent: Instance,
	action: string,
	target: string,
	text: string,
	objectText: string,
	distance: number
)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.ObjectText = objectText
	prompt.MaxActivationDistance = distance
	prompt.HoldDuration = 0
	prompt:SetAttribute("Action", action)
	prompt:SetAttribute("Target", target)
	prompt.Parent = parent
end

-- A walkable pad with a prompt on it and its text floating above.
-- Short signs shown above the stations. The full text is still in the prompt, which shows when
-- a player is close. Stations are 10 studs apart, so long signs would overlap from a distance.
local STATION_SIGNS: { [string]: string } = {
	BuyAuger = "Auger",
	BuySpiralBore = "Spiral Bore",
	EquipBest = "Equip",
	Sell = "Sell",
	VaultDeposit = "Deposit",
	VaultWithdraw = "Withdraw",
	HireScout = "Scout",
	HireBrawler = "Brawler",
	FuseDrills = "Fuse drills",
	FuseGunmen = "Fuse Gunmen",
}

local function station(
	parent: Instance,
	name: string,
	position: Vector3,
	color: Color3,
	action: string,
	target: string,
	text: string
)
	local pad = block(parent, name, Vector3.new(5, 1, 5), position + Vector3.new(0, 0.5, 0), color)
	addPrompt(pad, action, target, text, name, 8)
	local sign = addLabel(pad, STATION_SIGNS[name] or text, 2)
	-- A narrower sign box, so stations 10 studs apart don't run into each other.
	local signGui = sign.Parent :: BillboardGui
	signGui.Size = UDim2.fromOffset(110, 28)
end

-- The display name of a config entry, or a fallback if the id is unknown.
local function nameOf(def: { name: string }?, fallback: string): string
	return if def then def.name else fallback
end

-- A small building with a roof and a name sign. Returns the roof part.
local function hall(parent: Instance, name: string, center: Vector3, size: Vector3, roofColor: Color3): Part
	block(parent, name .. "Walls", size, center + Vector3.new(0, size.Y / 2, 0), WALL)
	local roof =
		block(parent, name .. "Roof", size + Vector3.new(2, 2, 2), center + Vector3.new(0, size.Y + 1, 0), roofColor)
	addLabel(roof, name, 4)
	return roof
end

-- The island: four strips around the pit, so the hole stays open.
local function buildIsland(root: Folder)
	local island = Instance.new("Folder")
	island.Name = "Island"
	island.Parent = root

	local strips = {
		{ -ISLAND, ISLAND, -ISLAND, -PIT }, -- north
		{ -ISLAND, ISLAND, PIT, ISLAND }, -- south
		{ -ISLAND, -PIT, -PIT, PIT }, -- west
		{ PIT, ISLAND, -PIT, PIT }, -- east
	}
	for index, strip in strips do
		slab(island, "Grass" .. index, strip[1], strip[2], strip[3], strip[4], 0, 2, GRASS)
		slab(island, "Dirt" .. index, strip[1], strip[2], strip[3], strip[4], -2, 18, DIRT)
	end
	-- Rock under the whole island, so it reads as floating.
	slab(island, "Rock", -100, 100, -100, 100, -20, 30, ROCK)
	-- Stepped strata below the rock: reddish soil, then darker rock that tapers inward, so the
	-- underside reads as a floating island. Far below the mine, so nothing there is walkable.
	slab(island, "StrataSoil", -88, 88, -88, 88, -50, 10, DIRT)
	slab(island, "StrataRock", -70, 70, -70, 70, -60, 10, ROCK)
	slab(island, "StrataBase", -48, 48, -48, 48, -70, 10, ROCK)

	-- Roads run out from the pit to each compass point.
	local roads = {
		{ -6, 6, -ISLAND, -PIT },
		{ -6, 6, PIT, ISLAND },
		{ -ISLAND, -PIT, -6, 6 },
		{ PIT, ISLAND, -6, 6 },
	}
	for index, road in roads do
		slab(island, "Road" .. index, road[1], road[2], road[3], road[4], 0.4, 0.4, ROAD)
	end

	-- Gold trim around the pit rim.
	local trim = {
		{ -PIT - 1, PIT + 1, -PIT - 1.5, -PIT }, -- north
		{ -PIT - 1, PIT + 1, PIT, PIT + 1.5 }, -- south
		{ -PIT - 1.5, -PIT, -PIT, PIT }, -- west
		{ PIT, PIT + 1.5, -PIT, PIT }, -- east
	}
	for index, t in trim do
		slab(island, "Trim" .. index, t[1], t[2], t[3], t[4], 0.6, 0.6, TRIM)
	end

	-- Four spiral towers at the pit corners.
	for _, sx in { -44, 44 } do
		for _, sz in { -44, 44 } do
			block(island, "Tower", Vector3.new(8, 22, 8), Vector3.new(sx, 11, sz), TOWER)
			local orb = block(island, "TowerGlow", Vector3.new(5, 5, 5), Vector3.new(sx, 24, sz), GLOW)
			orb.Shape = Enum.PartType.Ball
			orb.Material = Enum.Material.Neon
		end
	end
end

-- The dig pit: three terraces that step down, one per MVP layer, joined by stairs.
-- Ledge tops: layer 1 at -6, layer 2 at -14, layer 3 at -22.
local LEDGES = {
	{ top = -6, z0 = -PIT, z1 = -12 },
	{ top = -14, z0 = -12, z1 = 8 },
	{ top = -22, z0 = 8, z1 = PIT },
}

local function stairs(parent: Instance, x0: number, x1: number, z0: number, z1: number, topA: number, topB: number)
	local steps = (topA - topB) / 2
	for i = 1, steps do
		local a = z0 + (i - 1) * (z1 - z0) / steps
		local b = z0 + i * (z1 - z0) / steps
		slab(parent, "Step" .. i, x0, x1, a, b, topA - 2 * i, 40, DIRT)
	end
end

local function buildPit(mine: Folder)
	for index, ledge in LEDGES do
		slab(mine, "Terrace" .. index, -PIT, PIT, ledge.z0, ledge.z1, ledge.top, 40, DIRT)
	end
	stairs(mine, 24, 32, -12, -4, -6, -14)
	stairs(mine, 24, 32, 8, 16, -14, -22)

	-- The pit's name, floating over its middle.
	local sign = block(mine, "SpiralDigSign", Vector3.new(1, 1, 1), Vector3.new(0, 8, 0), GRASS)
	sign.Transparency = 1
	sign.CanCollide = false
	addLabel(sign, "SPIRAL DIG", 2)
end

-- Digging spots and bosses for each layer. Spot positions follow the spot ids in Shared.Config.Spots.
local SPOT_Z = { -17, -3, 11 } -- one row of spots per layer, on its terrace
local BOSS_Z = { -27, 4, 26 } -- each layer's boss stands at the far end of its terrace

local function buildLayers(mine: Folder)
	for layer = 1, 3 do
		local ledge = LEDGES[layer]
		local index = 0
		for _, spot in Spots.ALL do
			if spot.layer == layer then
				index += 1
				local x = (index - 2) * 16
				station(mine, spot.id, Vector3.new(x, ledge.top, SPOT_Z[layer]), MapColors.EARTH, "Dig", spot.id, "Dig")
			end
		end

		local boss = Bosses.forLayer(layer)
		if boss then
			local bossPart = block(
				mine,
				boss.id,
				Vector3.new(8, 8, 8),
				Vector3.new(0, ledge.top + 4, BOSS_Z[layer]),
				MapColors.BLOCK
			)
			addPrompt(bossPart, "Attack", boss.id, "Attack", boss.name, 10)
			bossLabels[boss.id] = { label = addLabel(bossPart, boss.name, 6), name = boss.name }
		end
	end
end

-- Eight Hideout plots around the island. Each has a fence, a small house, and four Base Slot pads.
local PLOT_CENTERS = {
	{ 40, -95 },
	{ -40, -95 },
	{ 40, 95 },
	{ -40, 95 },
	{ 95, 40 },
	{ 95, -40 },
	{ -95, 40 },
	{ -95, -40 },
}
local PLOT_HALF = 14
World.PLOT_COUNT = #PLOT_CENTERS

-- Where the twelve Base Slot pads sit: two rows outside the house, and one on each side.
local SLOT_OFFSETS = {
	{ -10, -10 },
	{ -5, -10 },
	{ 0, -10 },
	{ 5, -10 },
	{ 10, -10 },
	{ -10, 10 },
	{ -5, 10 },
	{ 0, 10 },
	{ 5, 10 },
	{ 10, 10 },
	{ -12, 0 },
	{ 12, 0 },
}
local SLOT_OFF = MapColors.SLOT

-- A model kept on the server under ServerStorage.Templates, or nil if it is not there.
local function findTemplate(name: string): Model?
	local templates = game:GetService("ServerStorage"):FindFirstChild("Templates")
	local found = if templates then templates:FindFirstChild(name) else nil
	if found and found:IsA("Model") then
		return found
	end
	return nil
end

-- Copies a house template onto a plot: scaled so its longest side is `size` studs, centred on
-- (cx, cz), and resting on the lawn. Every part is anchored so the copy does not fall.
local function placeHouse(plot: Folder, template: Model, cx: number, cz: number, size: number)
	local house = template:Clone()
	house.Name = "House"
	local _, box = house:GetBoundingBox()
	house:ScaleTo(size / math.max(box.X, box.Y, box.Z))
	local center, scaled = house:GetBoundingBox()
	local offset = Vector3.new(cx - center.Position.X, 0.5 - (center.Position.Y - scaled.Y / 2), cz - center.Position.Z)
	house:PivotTo(CFrame.new(offset) * house:GetPivot())
	for _, part in house:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	house.Parent = plot
end

local function buildPlots(root: Folder)
	local houseTemplate = findTemplate("House")
	local plots = Instance.new("Folder")
	plots.Name = "Hideouts"
	plots.Parent = root

	for index, center in PLOT_CENTERS do
		local cx, cz = center[1], center[2]
		local plot = Instance.new("Folder")
		plot.Name = "Base" .. string.format("%02d", index)
		plot.Parent = plots

		slab(plot, "Lawn", cx - PLOT_HALF, cx + PLOT_HALF, cz - PLOT_HALF, cz + PLOT_HALF, 0.5, 0.5, PLOT)
		-- Fence on all four sides.
		block(plot, "FenceN", Vector3.new(2 * PLOT_HALF, 2, 0.6), Vector3.new(cx, 1.5, cz - PLOT_HALF), FENCE)
		block(plot, "FenceS", Vector3.new(2 * PLOT_HALF, 2, 0.6), Vector3.new(cx, 1.5, cz + PLOT_HALF), FENCE)
		block(plot, "FenceW", Vector3.new(0.6, 2, 2 * PLOT_HALF), Vector3.new(cx - PLOT_HALF, 1.5, cz), FENCE)
		block(plot, "FenceE", Vector3.new(0.6, 2, 2 * PLOT_HALF), Vector3.new(cx + PLOT_HALF, 1.5, cz), FENCE)

		if houseTemplate then
			placeHouse(plot, houseTemplate, cx, cz, 12)
		else
			block(plot, "House", Vector3.new(10, 5, 10), Vector3.new(cx, 3, cz), WALL)
		end
		local roof = block(plot, "Roof", Vector3.new(13, 2, 13), Vector3.new(cx, 6.5, cz), ROOF)
		if houseTemplate then
			-- The model has its own roof, so this part only carries the plot label.
			roof.Transparency = 1
			roof.CanCollide = false
		end
		plotLabels[index] = addLabel(roof, "BASE " .. string.format("%02d", index) .. " - Free", 3)

		local pads: { Part } = {}
		for _, offset in SLOT_OFFSETS do
			local pad = block(
				plot,
				"Slot",
				Vector3.new(2.6, 0.3, 2.6),
				Vector3.new(cx + offset[1], 0.8, cz + offset[2]),
				SLOT_OFF
			)
			table.insert(pads, pad)
		end
		plotPads[index] = pads
		plotPositions[index] = Vector3.new(cx, 0, cz)

		-- The steal point sits at the back of the plot and is invisible. The prompt is enabled
		-- by the client only on other players' plots, and the server checks range when a steal starts.
		local stealPoint =
			block(plot, "StealPoint", Vector3.new(3, 1, 3), Vector3.new(cx, 0.5, cz + PLOT_HALF - 3), SLOT_OFF)
		stealPoint.Transparency = 1
		stealPoint.CanCollide = false
		addPrompt(stealPoint, "Steal", "", "Steal from this Vault", "BASE " .. string.format("%02d", index), 8)
		stealPrompts[index] = stealPoint:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt

		-- The buy prompt sits just outside the fence, facing the pit. The client enables it only at the owner's plot.
		local len = math.sqrt(cx * cx + cz * cz)
		local front = Vector3.new(cx - (cx / len) * (PLOT_HALF + 4), 0, cz - (cz / len) * (PLOT_HALF + 4))
		station(plot, "BuySlot", front, PAD, "BuySlot", "", "Buy base slot")
		plot:SetAttribute("Plot", index)
	end
end

-- The four stations on the compass points, plus two placeholders from the concept art.
local function buildStations(root: Folder)
	local stations = Instance.new("Folder")
	stations.Name = "Stations"
	stations.Parent = root

	-- DRILLS, north-west of the pit: the drill shop and the equip button.
	hall(stations, "DRILLS", Vector3.new(-22, 0, -70), Vector3.new(20, 6, 12), ROOF)
	station(
		stations,
		"BuyAuger",
		Vector3.new(-32, 0, -58),
		PAD,
		"BuyDrill",
		"MkIAuger",
		"Buy " .. nameOf(Drills.get("MkIAuger"), "Mk I Auger")
	)
	station(
		stations,
		"BuySpiralBore",
		Vector3.new(-22, 0, -58),
		PAD,
		"BuyDrill",
		"MkIISpiralBore",
		"Buy " .. nameOf(Drills.get("MkIISpiralBore"), "Mk II Spiral Bore")
	)
	station(stations, "EquipBest", Vector3.new(-12, 0, -58), PAD, "Equip", "", "Equip best drill")

	-- SELL, east of the pit: sell the backpack, and use the Vault.
	hall(stations, "SELL", Vector3.new(66, 0, -22), Vector3.new(20, 6, 12), ROOF)
	station(stations, "Sell", Vector3.new(58, 0, -10), PAD, "Sell", "", "Sell backpack")
	station(stations, "VaultDeposit", Vector3.new(68, 0, -10), PAD, "Deposit", "", "Deposit all to Vault")
	station(stations, "VaultWithdraw", Vector3.new(78, 0, -10), PAD, "Withdraw", "", "Withdraw all from Vault")

	-- FUSE, west of the pit: merge three matching drills or Gunmen into one of the next rarity.
	-- The Gunmen hire and base slot pads sit here too, since they are the other base services.
	hall(stations, "FUSE", Vector3.new(-66, 0, -22), Vector3.new(20, 6, 12), ROOF)
	station(
		stations,
		"HireScout",
		Vector3.new(-58, 0, -10),
		PAD,
		"BuyGunman",
		"gunman_scout",
		"Hire " .. nameOf(Gunmen.get("gunman_scout"), "Scout")
	)
	station(
		stations,
		"HireBrawler",
		Vector3.new(-68, 0, -10),
		PAD,
		"BuyGunman",
		"gunman_brawler",
		"Hire " .. nameOf(Gunmen.get("gunman_brawler"), "Brawler")
	)
	station(stations, "FuseDrills", Vector3.new(-58, 0, -34), PAD, "Fuse", "drill", "Fuse 3 drills")
	station(stations, "FuseGunmen", Vector3.new(-68, 0, -34), PAD, "Fuse", "gunman", "Fuse 3 Gunmen")

	-- Showcase, south of the pit: a row of pedestals for future and newly released items.
	-- Items are added here when they ship; the pedestals only show a notice for now.
	for index, x in { 14, 22, 30 } do
		station(
			stations,
			"Showcase" .. index,
			Vector3.new(x, 0, 66),
			PAD,
			"Info",
			"Showcase: new items appear here",
			"Showcase"
		)
	end

	-- SPIRAL SHOP, south-west: Robux items. Products are not set up yet, so this only shows a notice.
	hall(stations, "SPIRAL SHOP", Vector3.new(-50, 0, 60), Vector3.new(16, 6, 12), ROOF)
	station(
		stations,
		"ShopInfo",
		Vector3.new(-50, 0, 52),
		PAD,
		"Info",
		"Spiral Shop: Robux items coming soon",
		"Spiral Shop"
	)
end

-- Marks a plot as held by a player. The name is not shown, so no player-written text reaches the world.
function World.claimPlot(index: number)
	local label = plotLabels[index]
	if label then
		label.Text = "BASE " .. string.format("%02d", index) .. " - Taken"
	end
end

-- Marks a plot as free again.
function World.releasePlot(index: number)
	local label = plotLabels[index]
	if label then
		label.Text = "BASE " .. string.format("%02d", index) .. " - Free"
	end
end

-- Shows a plot's slots: owned pads glow, placed Gunmen's pads are orange, unowned pads stay dark.
-- `placed` is the set of slot numbers holding a Gunman.
function World.showPlot(index: number, owned: number, placed: { [number]: boolean })
	local pads = plotPads[index]
	if pads == nil then
		return
	end
	for slot, pad in pads do
		if slot > owned then
			pad.Color = SLOT_OFF
			pad.Material = Enum.Material.Plastic
		else
			pad.Color = if placed[slot] then TRIM else GLOW
			pad.Material = Enum.Material.Neon
		end
	end
end

-- Builds the whole map under Workspace.World, replacing any earlier build.
-- Records who holds a plot (nil when it is free). Other players' clients show the Steal prompt there.
function World.setPlotOwner(index: number, userId: number?)
	local prompt = stealPrompts[index]
	if prompt ~= nil then
		prompt:SetAttribute("OwnerId", userId or 0)
	end
end

-- Where a plot is on the map, for the server's range checks. Nil for an unknown plot.
function World.plotPosition(index: number): Vector3?
	return plotPositions[index]
end

function World.build()
	local old = Workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = Workspace

	buildIsland(root)

	local mine = Instance.new("Folder")
	mine.Name = "Mine"
	mine.Parent = root
	buildPit(mine)
	buildLayers(mine)

	buildPlots(root)
	buildStations(root)

	-- The place's SpawnLocation sits at the origin, in the middle of the dig pit. Move it to the south lane.
	local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		spawn.Position = Vector3.new(0, 0.5, 60)
	end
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
