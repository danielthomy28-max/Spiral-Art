--!strict
-- Client boot for the greybox slice. The client only sends requests and shows what the server says.
-- Prompts carry Action and Target attributes; this file turns a triggered prompt into a request.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hud = require(script.UI.Hud)
local Effects = require(script.Fx.Effects)
-- Surface art: paints the map's flat faces with the anime texture styles.
require(script.Textures.SurfaceArt).start()
-- Space backdrop, lighting and cosmetic motion. Local to this client, no gameplay effect.
require(script.Environment.Sky).start()
require(script.Environment.Lighting).apply()
require(script.Environment.Motion).start()
-- Drill kit client: animates every drill tool. Required for its side effects.
require(script.DrillSystem.DrillClient)

local localPlayer = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

local latest: Hud.View? = nil
local hasState = false

-- The Hideout plot the server gave this player, or nil. Kept so the prompts can be fixed up
-- when they replicate, which can happen after the first state arrives.
local myPlot: number? = nil

-- Prompts whose OwnerId attribute is already being watched, so each is connected once.
local watched: { [Instance]: boolean } = {}

-- Sets which plot prompts this player can use.
--   BuySlot: only at the player's own plot. This only hides the prompt elsewhere; the server
--            still allows a purchase from anywhere, since it only changes the buyer's own save.
--   Steal:   only at other players' plots that have an owner.
local function applyPlotPrompts()
	local world = workspace:WaitForChild("World", 10)
	if world == nil then
		return
	end
	local hideouts = world:FindFirstChild("Hideouts")
	if hideouts == nil then
		return
	end
	for _, plot in hideouts:GetChildren() do
		local index = plot:GetAttribute("Plot")
		for _, prompt in plot:GetDescendants() do
			if not prompt:IsA("ProximityPrompt") then
				continue
			end
			local action = prompt:GetAttribute("Action")
			if action == "BuySlot" then
				local ownPlot = myPlot ~= nil and index == myPlot
				prompt.Enabled = ownPlot
				-- The sign above the buy pad is hidden too, so other players' plots don't advertise it.
				local padSign = if prompt.Parent then prompt.Parent:FindFirstChildOfClass("BillboardGui") else nil
				if padSign ~= nil then
					padSign.Enabled = ownPlot
				end
			elseif action == "Steal" then
				if not watched[prompt] then
					watched[prompt] = true
					-- An owner can change while the client runs (someone joins or leaves), so re-check then.
					prompt:GetAttributeChangedSignal("OwnerId"):Connect(applyPlotPrompts)
				end
				local owner = prompt:GetAttribute("OwnerId")
				prompt.Enabled = typeof(owner) == "number" and owner > 0 and owner ~= localPlayer.UserId
			end
		end
	end
end

-- Plots can replicate after the first state, so the rule is applied again as each prompt arrives.
task.spawn(function()
	local world = workspace:WaitForChild("World")
	local hideouts = world:WaitForChild("Hideouts")
	hideouts.DescendantAdded:Connect(function(item)
		if item:IsA("ProximityPrompt") or item:IsA("BillboardGui") then
			task.defer(applyPlotPrompts)
		end
	end)
end)

remote("StateSync").OnClientEvent:Connect(function(view: Hud.View)
	hasState = true
	latest = view
	myPlot = view.hideout
	Hud.update(view)
	applyPlotPrompts()
end)
remote("Effect").OnClientEvent:Connect(function(kind: string)
	Effects.play(kind)
end)
remote("Notify").OnClientEvent:Connect(function(text: string)
	Hud.notify(text)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
	if who ~= localPlayer then
		return
	end

	local action = prompt:GetAttribute("Action")
	local target = prompt:GetAttribute("Target")

	if action == "Dig" then
		remote("RequestDig"):FireServer({ targetId = target })
	elseif action == "Sell" then
		remote("RequestSell"):FireServer()
	elseif action == "BuyDrill" then
		remote("RequestBuy"):FireServer({ itemId = target })
	elseif action == "BuyGunman" then
		remote("RequestBuyGunman"):FireServer({ gunmanId = target })
	elseif action == "BuySlot" then
		remote("RequestBuySlot"):FireServer()
	elseif action == "Steal" then
		local owner = prompt:GetAttribute("OwnerId")
		if typeof(owner) == "number" and owner > 0 then
			remote("RequestStealStart"):FireServer({ targetUserId = owner })
		end
	elseif action == "Equip" then
		remote("RequestEquip"):FireServer()
	elseif action == "Deposit" then
		local cash = if latest then latest.cash else 0
		if cash < 1 then
			Hud.notify("No cash to deposit")
		else
			remote("RequestDeposit"):FireServer({ amount = cash })
		end
	elseif action == "Withdraw" then
		local vault = if latest then latest.vaultCash else 0
		if vault < 1 then
			Hud.notify("Nothing in the Vault")
		else
			remote("RequestWithdraw"):FireServer({ amount = vault })
		end
	elseif action == "Fuse" then
		remote("RequestFuse"):FireServer({ kind = target })
	elseif action == "Info" then
		Hud.notify(tostring(target))
	elseif action == "Attack" then
		remote("RequestAttackBoss"):FireServer({ bossId = target })
	end
end)

-- Ask for the state until it arrives. The server may still be loading the save, and
-- join notices are delivered only when the client asks, so retrying covers both.
task.spawn(function()
	while not hasState do
		remote("RequestState"):FireServer()
		task.wait(1)
	end
end)
