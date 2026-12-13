--!strict
-- Steal rules for the MVP: a thief drills into another player's Vault and takes cash.
-- Pure: the caller supplies the clock (unix seconds), so tests can repeat results.
-- The server does the timing, the range check, and the saving. See docs/gdd.md section 8.2.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)

local Steal = {}

Steal.DURATION = 8 -- seconds the thief spends drilling
Steal.MAX_PER_DAY = 3 -- robberies one Vault can suffer in 24 hours
Steal.DAY_SECONDS = 86400
Steal.PROTECT_SECONDS = 900 -- a Vault is safe for 15 minutes after a robbery
Steal.NEW_PLAYER_SECONDS = 1800 -- the first 30 minutes of an account can't be robbed
Steal.SHARE = 0.15 -- a steal takes up to 15% of the Vault...
Steal.SHARE_CAP = 1000 -- ...and never more than this...
Steal.VAULT_SHARE_CAP = 0.05 -- ...or more than this share of the Vault, whichever is lower

-- Cash taken from a Vault holding `vault`. Whole number.
-- The cap is the lower of 1000 and 5% of the Vault, so in practice the cap decides and the 15%
-- only applies to Vaults small enough that it is lower. See the note in docs/gdd.md section 8.2.
function Steal.amount(vault: number): number
	local cap = math.min(Steal.SHARE_CAP, vault * Steal.VAULT_SHARE_CAP)
	return math.floor(math.min(vault * Steal.SHARE, cap))
end

-- Robberies that happened within the last day.
local function recentCount(robbedAt: { number }, now: number): number
	local count = 0
	for _, at in robbedAt do
		if now - at < Steal.DAY_SECONDS then
			count += 1
		end
	end
	return count
end

-- Whether the victim's Vault can be robbed now. Returns (true) or (false, reason).
-- Reasons: "shielded", "new_player", "protected", "daily_limit", "empty_vault".
function Steal.canRob(victim: Types.PlayerData, now: number): (boolean, string?)
	if victim.settings.shieldEnabled then
		return false, "shielded"
	end
	if now - victim.createdUnix < Steal.NEW_PLAYER_SECONDS then
		return false, "new_player"
	end
	if now < victim.protectedUntil then
		return false, "protected"
	end
	if recentCount(victim.robbedAt, now) >= Steal.MAX_PER_DAY then
		return false, "daily_limit"
	end
	if Steal.amount(victim.vaultCash) < 1 then
		return false, "empty_vault"
	end
	return true, nil
end

-- Moves the stolen cash from the victim's Vault to the thief and records the robbery.
-- Only call after canRob returned true. Returns the amount taken.
function Steal.apply(thief: Types.PlayerData, victim: Types.PlayerData, now: number): number
	local ok, reason = Steal.canRob(victim, now)
	assert(ok, "steal refused: " .. tostring(reason))

	local amount = Steal.amount(victim.vaultCash)
	victim.vaultCash -= amount
	thief.cash += amount

	-- Keep only the robberies from the last day, then add this one.
	local kept: { number } = {}
	for _, at in victim.robbedAt do
		if now - at < Steal.DAY_SECONDS then
			table.insert(kept, at)
		end
	end
	table.insert(kept, now)
	victim.robbedAt = kept
	victim.protectedUntil = now + Steal.PROTECT_SECONDS

	thief.stats.steals += 1
	victim.stats.stolenFrom += 1
	return amount
end

return Steal
