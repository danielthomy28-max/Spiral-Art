--!strict
-- The numbers shown on the player list (leaderstats) for this server. Pure, so it is unit tested.
-- Global boards need an OrderedDataStore that is registered in Creator Hub, so they come later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)

local Leaderboard = {}

export type Stats = {
	Layer: number, -- deepest layer reached
	Wealth: number, -- cash in hand plus cash in the Vault
}

function Leaderboard.stats(data: Types.PlayerData): Stats
	return {
		Layer = data.layerUnlocked,
		Wealth = data.cash + data.vaultCash,
	}
end

return Leaderboard
