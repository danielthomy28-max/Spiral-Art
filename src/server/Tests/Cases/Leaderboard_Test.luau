--!strict
-- Tests for Server/Game/Leaderboard: the numbers on the player list.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Leaderboard = require(ServerScriptService.Server.Game.Leaderboard)
	local PlayerDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PlayerDefaults)
	local expect = t.expect

	-- A new save shows layer 1 and no wealth.
	t.test("new save shows layer 1 and zero wealth", function()
		local stats = Leaderboard.stats(PlayerDefaults.new(0))
		expect.equal(stats.Layer, 1)
		expect.equal(stats.Wealth, 0)
	end)

	-- Wealth counts cash in hand and cash in the Vault together.
	t.test("wealth adds cash and the Vault", function()
		local data = PlayerDefaults.new(0)
		data.cash = 50
		data.vaultCash = 25
		data.layerUnlocked = 2
		local stats = Leaderboard.stats(data)
		expect.equal(stats.Wealth, 75)
		expect.equal(stats.Layer, 2)
	end)
end
