--!strict
-- The player's view that the server sends to the client (StateSync). The client only shows it.
-- Pure, so it is unit tested.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Drills = require(ReplicatedStorage.Shared.Config.Drills)
local Server = script.Parent.Parent
local Base = require(Server.Base.Base)
local Mining = require(Server.Mining.Mining)

export type View = {
	cash: number,
	vaultCash: number,
	layerUnlocked: number,
	backpack: { [string]: number },
	backpackCount: number,
	backpackCapacity: number,
	slotCount: number,
	placedCount: number,
	incomePerSecond: number,
	drillName: string,
	hideout: number?, -- the Hideout plot this player holds on this server, if any
}

local View = {}

function View.of(data: Types.PlayerData, plot: number?): View
	local placed = 0
	for _ in data.slots do
		placed += 1
	end

	local drillName = "None"
	for _, drill in data.drills do
		if drill.uid == data.equippedDrillId then
			local def = Drills.get(drill.id)
			local base = if def then def.name else drill.id
			-- Fused drills keep their id but gain a rarity, so the rarity goes in front of the name.
			drillName = if drill.rarity == "Common" then base else drill.rarity .. " " .. base
			break
		end
	end

	return {
		cash = data.cash,
		vaultCash = data.vaultCash,
		layerUnlocked = data.layerUnlocked,
		backpack = table.clone(data.backpack),
		backpackCount = Mining.backpackCount(data),
		backpackCapacity = data.backpackCapacity,
		slotCount = data.slotCount,
		placedCount = placed,
		incomePerSecond = Base.incomePerSecond(data),
		drillName = drillName,
		hideout = plot,
	}
end

return View
