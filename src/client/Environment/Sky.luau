--!strict
-- The space backdrop: six large walls around the island, each showing one face of a painted sky
-- cube. The walls are local to this client, anchored, and have no collision, queries, touch or
-- shadows, so they cannot affect mining, targeting or movement.

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnvironmentArt = require(Shared.Config.EnvironmentArt)
local Painter = require(Shared.Textures.Painter)
local SkyPainter = require(Shared.Textures.SkyPainter)

local Sky = {}

-- Holds every painted image for the life of the client. An image that is only referenced by
-- Content can be collected, and its wall then goes black.
local images: { EditableImage } = {}
Sky.painted = images

-- The face of a wall that looks back at the island: the side with the opposite normal.
local function innerFace(n: Vector3): Enum.NormalId
	local inward = -n
	if inward.X > 0.5 then
		return Enum.NormalId.Right
	elseif inward.X < -0.5 then
		return Enum.NormalId.Left
	elseif inward.Y > 0.5 then
		return Enum.NormalId.Top
	elseif inward.Y < -0.5 then
		return Enum.NormalId.Bottom
	elseif inward.Z > 0.5 then
		return Enum.NormalId.Back -- Back is +Z
	end
	return Enum.NormalId.Front -- Front is -Z
end

-- Paints one face in slices, yielding between them, then returns it as content for an ImageLabel.
local function paintFace(face: SkyPainter.Face, size: number): Content
	local canvas = Painter.new(size)
	local rows = EnvironmentArt.Sky.RowsPerFrame
	for y0 = 0, size - 1, rows do
		SkyPainter.paintRows(canvas, face, y0, math.min(size, y0 + rows))
		task.wait()
	end
	local pixels = Vector2.new(size, size)
	local image = AssetService:CreateEditableImage({ Size = pixels })
	image:WritePixelsBuffer(Vector2.zero, pixels, canvas.data)
	table.insert(images, image)
	return Content.fromObject(image)
end

-- Builds the six walls right away (black), then paints each face in the background.
function Sky.start()
	task.spawn(function()
		local folder = Instance.new("Folder")
		folder.Name = "SkyDome"
		folder.Parent = Workspace

		local distance = EnvironmentArt.Sky.Distance
		local jobs: { { label: ImageLabel, face: SkyPainter.Face } } = {}
		for _, face in SkyPainter.FACES do
			local n = face.n
			local ax, ay, az = math.abs(n.X), math.abs(n.Y), math.abs(n.Z)
			local span = distance * 2
			local wall = Instance.new("Part")
			wall.Name = "SkyWall"
			wall.Size = Vector3.new(ax * 4 + (1 - ax) * span, ay * 4 + (1 - ay) * span, az * 4 + (1 - az) * span)
			wall.CFrame = CFrame.new(n * distance)
			wall.Anchored = true
			wall.CanCollide = false
			wall.CanQuery = false
			wall.CanTouch = false
			wall.CastShadow = false
			wall.Material = Enum.Material.SmoothPlastic
			wall.Color = Color3.new(0, 0, 0)
			wall.Parent = folder

			local gui = Instance.new("SurfaceGui")
			gui.Face = innerFace(n)
			gui.Parent = wall
			local label = Instance.new("ImageLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Parent = gui
			table.insert(jobs, { label = label, face = face })
		end

		for _, job in jobs do
			job.label.ImageContent = paintFace(job.face, EnvironmentArt.Sky.FaceSize)
		end
	end)
end

return Sky
