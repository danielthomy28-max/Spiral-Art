--!strict
-- Client-side surface art. Each style is painted once into an EditableImage, then laid over the
-- flat faces of the matching parts with a SurfaceGui. Visual only: the server never reads these
-- images, so nothing here is trusted for gameplay.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapColors = require(Shared.Config.MapColors)
local Styles = require(Shared.Textures.Styles)

local SurfaceArt = {}

local FACES = {
	Enum.NormalId.Top,
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
}
local PIXELS_PER_STUD = 16 -- a 128 px tile then covers 8 studs
local TILE_PX = 128
local GUI_NAME = "SurfaceArt"

local images: { [string]: EditableImage } = {}
local contents: { [string]: Content } = {}

-- A colour as a string key, so a part's Color can be matched to a map colour.
local function colorKey(c: Color3): string
	return string.format("%d,%d,%d", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

local styleByColor: { [string]: string } = {}
for name, style in Styles.byMapColor do
	styleByColor[colorKey(MapColors[name])] = style
end

-- Paints a style once and returns the content that an ImageLabel can show.
local function contentFor(style: string): Content
	local cached = contents[style]
	if cached then
		return cached
	end
	local canvas = Styles.paint(style)
	local size = Vector2.new(canvas.size, canvas.size)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, canvas.data)
	images[style] = image
	local content = Content.fromObject(image)
	contents[style] = content
	return content
end

-- Lays the style over every flat face of the part. Skips parts that already have it.
local function decorate(part: BasePart, style: string)
	if part:FindFirstChild(GUI_NAME) then
		return
	end
	local content = contentFor(style)
	for _, face in FACES do
		local gui = Instance.new("SurfaceGui")
		gui.Name = GUI_NAME
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = PIXELS_PER_STUD
		gui.Parent = part

		local label = Instance.new("ImageLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.ScaleType = Enum.ScaleType.Tile
		label.TileSize = UDim2.fromOffset(TILE_PX, TILE_PX)
		label.ImageContent = content
		label.Parent = gui
	end
end

-- Dresses one Gunman rig: cloth on the body and arms, steel on the legs and gun. The head is
-- left as it is. Nothing spawns Gunmen in the world yet, so this is used by hand for now.
function SurfaceArt.dressGunman(parts: { [string]: BasePart })
	local styles = {
		Body = "cloth",
		LeftArm = "cloth",
		RightArm = "cloth",
		LeftLeg = "steel",
		RightLeg = "steel",
		Gun = "steel",
	}
	for name, style in styles do
		local part = parts[name]
		if part then
			decorate(part, style)
		end
	end
end

-- Dresses every map part of the world that has a style. Runs in the background, so the caller is
-- not held up while the world replicates.
function SurfaceArt.start()
	task.spawn(function()
		local world = Workspace:WaitForChild("World")
		local function consider(instance: Instance)
			if instance:IsA("BasePart") then
				local style = styleByColor[colorKey(instance.Color)]
				if style then
					decorate(instance, style)
				end
			end
		end
		for _, instance in world:GetDescendants() do
			consider(instance)
		end
		world.DescendantAdded:Connect(consider)
	end)
end

return SurfaceArt
