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

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function makeLabel(name: string, y: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.fromOffset(340, 26)
	label.Position = UDim2.fromOffset(16, y)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.4
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.Text = ""
	label.Parent = gui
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
notice.Size = UDim2.fromOffset(640, 32)
notice.AnchorPoint = Vector2.new(0.5, 1)
notice.Position = UDim2.new(0.5, 0, 1, -24)
notice.BackgroundColor3 = Color3.new(0, 0, 0)
notice.BackgroundTransparency = 0.4
notice.TextColor3 = Color3.new(1, 1, 1)
notice.Font = Enum.Font.GothamBold
notice.TextSize = 20
notice.Text = ""
notice.Parent = gui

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
	task.delay(3, function()
		if notice.Text == text then
			notice.Text = ""
		end
	end)
end

return Hud
