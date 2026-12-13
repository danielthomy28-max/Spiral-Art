--!strict
-- Writes each player's Wealth to the OrderedDataStore behind the global leaderboard tab.
-- The store must be registered in Creator Hub under STORE_NAME, with Active leaderboard turned
-- on and the stat named "Wealth" to match leaderstats. Until the game is published, writes fail
-- and are reported, but nothing else is affected.

local GlobalBoard = {}

GlobalBoard.STORE_NAME = "GlobalWealth"

-- The store key for a player. One entry per player, keyed by user id.
function GlobalBoard.key(userId: number): string
	return tostring(userId)
end

-- Writes a player's wealth as a whole, non-negative score.
-- `store` is an OrderedDataStore, or nil when it could not be opened (then nothing is written).
-- Returns (true) on success, or (false, reason). Errors are returned, not raised.
function GlobalBoard.write(store: any?, userId: number, wealth: number): (boolean, string?)
	if store == nil then
		return false, "store unavailable"
	end
	local score = math.floor(math.max(0, wealth))
	local ok, err = pcall(function()
		store:SetAsync(GlobalBoard.key(userId), score)
	end)
	if ok then
		return true, nil
	end
	return false, tostring(err)
end

return GlobalBoard
