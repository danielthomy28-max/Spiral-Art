--!strict
-- Drill kit server side. Gives each player a drill matching their "DrillTier" attribute and drives
-- the Drilling flag. Called once from the server boot script (DrillServer.start()).
-- Tier models live in ServerStorage/DrillModels (Tier1_StarterDrill ... Tier11_DivineDrill). Tiers 1-7
-- are only in the place file, not in this repo. A tier with no model there gets a generated stand-in.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Builder = require(ReplicatedStorage.Shared.DrillSystem.DrillBuilder)
local Config = require(ReplicatedStorage.Shared.DrillSystem.DrillConfig)

local DrillServer = {}

local MODEL_NAMES = {
	"Tier1_StarterDrill",
	"Tier2_GigaDrill",
	"Tier3_LagannDrill",
	"Tier4_SuperLagannDrill",
	"Tier5_DrillOfHope",
	"Tier6_TheGigaDrill",
	"Tier7_GurrenDrill",
	"Tier8_FlameDrill",
	"Tier9_StarDrill",
	"Tier10_GalaxyDrill",
	"Tier11_DivineDrill",
}

local function hook(tool: Tool)
	tool.Activated:Connect(function()
		tool:SetAttribute("Drilling", true)
		-- >>> HOOK: start your mining / damage loop here (raycast from the tip, hit ores, etc.)
	end)
	local function stop()
		tool:SetAttribute("Drilling", false)
	end
	tool.Deactivated:Connect(stop)
	tool.Unequipped:Connect(stop)
end

local function giveDrill(player: Player)
	local tier = math.clamp(player:GetAttribute("DrillTier") or 1, 1, #Config.Tiers)
	local models = ServerStorage:FindFirstChild("DrillModels")
	local source: Instance? = models and models:FindFirstChild(MODEL_NAMES[tier])
	if not source then
		warn("Missing drill model for tier " .. tier .. ", using a generated stand-in")
		source = Builder.Generic(tier)
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	-- Build the new drill first, so a failed build never leaves the player with no drill
	local tool = Builder.Build(source, tier)
	-- replace any old drill
	for _, container in { backpack, player.Character } do
		if container then
			for _, t in container:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("Tier") then
					t:Destroy()
				end
			end
		end
	end
	hook(tool)
	tool.Parent = backpack
end

local function onPlayer(player: Player)
	if player:GetAttribute("DrillTier") == nil then
		player:SetAttribute("DrillTier", 1) -- set this from your progression/shop system
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		giveDrill(player)
	end)
	-- Upgrading = just change the attribute
	player:GetAttributeChangedSignal("DrillTier"):Connect(function()
		giveDrill(player)
	end)
end

function DrillServer.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
end

return DrillServer
