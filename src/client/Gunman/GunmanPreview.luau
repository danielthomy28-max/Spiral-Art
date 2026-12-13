--!strict
-- Studio-only preview of the Gunman, with a tuning panel, on screen during Play.
-- Changes stay on this screen and reset when Play stops. Press Print to copy the values to the
-- Output window, then send them so they can go into shared/Config/GunmanTuning.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GunmanTuning = require(Shared.Config.GunmanTuning)
local GunmanPose = require(Shared.Gunman.GunmanPose)
local GunmanModel = require(Shared.Gunman.GunmanModel)

local KEYS = {
	"bobHeight",
	"bobSpeed",
	"aimSweep",
	"aimSpeed",
	"recoilDistance",
	"recoilTime",
	"fireInterval",
	"muzzleFlashTime",
}

local WHITE = Color3.fromRGB(240, 240, 240)
local BUTTON = Color3.fromRGB(60, 60, 72)

local GunmanPreview = {}

local function makeButton(parent: Instance, text: string, position: UDim2, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Text = text
	button.Position = position
	button.Size = size
	button.TextSize = 18
	button.Font = Enum.Font.SourceSansBold
	button.TextColor3 = WHITE
	button.BackgroundColor3 = BUTTON
	button.Parent = parent
	return button
end

-- Builds the preview screen. Does nothing outside Studio.
function GunmanPreview.start()
	if not RunService:IsStudio() then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "GunmanPreview"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(0.45, 0.8)
	viewport.Position = UDim2.fromScale(0.03, 0.1)
	viewport.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
	viewport.Ambient = Color3.fromRGB(150, 150, 150)
	viewport.LightColor = Color3.fromRGB(220, 220, 220)
	viewport.Parent = gui

	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(7, 4.5, -8), Vector3.new(0, 3, 0))
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local rig = GunmanModel.build(viewport)

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(0.45, 0.8)
	panel.Position = UDim2.fromScale(0.52, 0.1)
	panel.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
	panel.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = panel

	local values: GunmanTuning.Values = GunmanTuning.DEFAULTS
	local labels: { [string]: TextLabel } = {}

	local function refresh()
		local current: any = values
		for _, key in KEYS do
			labels[key].Text = string.format("%s: %g", key, current[key])
		end
	end

	for index, key in KEYS do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 34)
		row.BackgroundTransparency = 1
		row.LayoutOrder = index
		row.Parent = panel

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.6, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = WHITE
		label.TextSize = 18
		label.Font = Enum.Font.SourceSans
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row
		labels[key] = label

		local minus = makeButton(row, "-", UDim2.fromScale(0.66, 0), UDim2.fromScale(0.14, 1))
		local plus = makeButton(row, "+", UDim2.fromScale(0.82, 0), UDim2.fromScale(0.14, 1))
		minus.Activated:Connect(function()
			values = GunmanTuning.adjust(values, key, -1)
			refresh()
		end)
		plus.Activated:Connect(function()
			values = GunmanTuning.adjust(values, key, 1)
			refresh()
		end)
	end
	refresh()

	-- Shot controls: one shot, auto fire on or off, and print the values.
	local controls = Instance.new("Frame")
	controls.Size = UDim2.new(1, -10, 0, 40)
	controls.BackgroundTransparency = 1
	controls.LayoutOrder = 100
	controls.Parent = panel

	local lastShot = -math.huge
	local auto = false
	local nextAuto = 0

	local function fire(now: number)
		lastShot = now
		nextAuto = now + values.fireInterval
	end

	local fireButton = makeButton(controls, "Fire", UDim2.fromScale(0, 0), UDim2.fromScale(0.3, 1))
	local autoButton = makeButton(controls, "Auto: off", UDim2.fromScale(0.34, 0), UDim2.fromScale(0.33, 1))
	local printButton = makeButton(controls, "Print", UDim2.fromScale(0.7, 0), UDim2.fromScale(0.28, 1))

	fireButton.Activated:Connect(function()
		fire(os.clock())
	end)
	autoButton.Activated:Connect(function()
		auto = not auto
		autoButton.Text = if auto then "Auto: on" else "Auto: off"
		nextAuto = 0
	end)
	printButton.Activated:Connect(function()
		local current: any = values
		local lines = { "GunmanTuning values:" }
		for _, key in KEYS do
			table.insert(lines, string.format("%s = %g", key, current[key]))
		end
		print(table.concat(lines, "\n"))
	end)

	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if auto and now >= nextAuto then
			fire(now)
		end
		local pose = GunmanPose.at(values, now, now - lastShot)
		GunmanModel.apply(rig, CFrame.new(), pose)
	end)
end

return GunmanPreview
