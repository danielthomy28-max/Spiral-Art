--!strict
-- Heads-up display: cash, Vault, backpack, layer, drill, and base. It shows the server's
-- state and never changes it. Also a notice line for the result of each action.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

export type View = {
	cash: number,
	vaultCash: number,
	backpackCount: number,
	backpackCapacity: number,
	layerUnlocked: number,
	drillName: string,
	slotCount: number,
	hideout: number?,
	placedCount: number,
	incomePerSecond: number,
}

local PANEL = Color3.fromRGB(14, 16, 26)
local ACCENT = Color3.fromRGB(110, 230, 255)

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- Gives a panel rounded corners, a thin accent outline, and inner padding.
local function style(panel: GuiObject, strokeTransparency: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = ACCENT
	stroke.Thickness = 1.5
	stroke.Transparency = strokeTransparency
	stroke.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = panel
end

-- Caps a panel's width at maxWidth pixels and lets its text shrink between two sizes, so the
-- HUD fits a phone screen and still reads the same on a desktop.
local function fit(object: GuiObject, maxWidth: number, minText: number, maxText: number)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(maxWidth, 1000)
	size.Parent = object

	local text = Instance.new("UITextSizeConstraint")
	text.MinTextSize = minText
	text.MaxTextSize = maxText
	text.Parent = object
end

local function makeLabel(name: string, y: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.new(0.45, 0, 0, 26)
	label.Position = UDim2.fromOffset(16, y)
	label.BackgroundColor3 = PANEL
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ""
	label.Parent = gui
	style(label, 0.5)
	fit(label, 340, 11, 18)
	return label
end

local rows = {
	cash = makeLabel("Cash", 16),
	vault = makeLabel("Vault", 46),
	backpack = makeLabel("Backpack", 76),
	layer = makeLabel("Layer", 106),
	drill = makeLabel("Drill", 136),
	base = makeLabel("Base", 166),
}

local notice = Instance.new("TextLabel")
notice.Name = "Notice"
notice.Size = UDim2.new(0.6, 0, 0, 32)
notice.AnchorPoint = Vector2.new(0.5, 1)
notice.Position = UDim2.new(0.5, 0, 1, -24)
notice.BackgroundColor3 = PANEL
notice.BackgroundTransparency = 0.25
notice.TextColor3 = Color3.new(1, 1, 1)
notice.Font = Enum.Font.GothamBold
notice.TextScaled = true
notice.Visible = false
notice.Text = ""
notice.Parent = gui
style(notice, 0.2)
fit(notice, 640, 12, 20)

local Hud = {}

function Hud.update(view: View)
	rows.cash.Text = "Cash: $" .. tostring(view.cash)
	rows.vault.Text = "Vault: $" .. tostring(view.vaultCash)
	rows.backpack.Text = "Backpack: " .. tostring(view.backpackCount) .. "/" .. tostring(view.backpackCapacity)
	rows.layer.Text = "Deepest layer: " .. tostring(view.layerUnlocked) .. " / 3"
	rows.drill.Text = "Drill: " .. view.drillName
	rows.base.Text = "Base: "
		.. tostring(view.placedCount)
		.. "/"
		.. tostring(view.slotCount)
		.. " slots, $"
		.. tostring(view.incomePerSecond)
		.. "/s"
end

-- Shows a line of text for a few seconds. A newer line replaces it.
function Hud.notify(text: string)
	notice.Text = text
	notice.Visible = true
	task.delay(3, function()
		if notice.Text == text then
			notice.Visible = false
			notice.Text = ""
		end
	end)
end

return Hud
