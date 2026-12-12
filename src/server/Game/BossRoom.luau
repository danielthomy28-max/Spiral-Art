--!strict
-- Boss state for the slice: one shared fight per boss, used by everyone in the server.
-- A defeated boss respawns after RESPAWN_SECONDS. Pure: the clock, random source and
-- uid generator are passed in, so tests can control them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage.Shared.Types.PlayerData)
local Bosses = require(ReplicatedStorage.Shared.Config.Bosses)
local Server = script.Parent.Parent
local BossFight = require(Server.Bosses.BossFight)

local RESPAWN_SECONDS = 120

export type Room = {
	fights: { [string]: BossFight.Fight },
	defeatedAt: { [string]: number },
}

local BossRoom = {}

function BossRoom.new(): Room
	return { fights = {}, defeatedAt = {} }
end

-- Returns the current fight for a boss. A boss that was defeated long enough ago gets a fresh fight.
-- Returns nil for an unknown boss.
function BossRoom.fightFor(room: Room, bossId: string, now: number): BossFight.Fight?
	local def = Bosses.get(bossId)
	if def == nil then
		return nil
	end

	local fight = room.fights[bossId]
	if fight ~= nil and fight.defeated then
		local at = room.defeatedAt[bossId]
		if at ~= nil and now - at >= RESPAWN_SECONDS then
			fight = nil
		end
	end
	if fight == nil then
		fight = BossFight.new(def)
		room.fights[bossId] = fight
		room.defeatedAt[bossId] = nil
	end
	return fight
end

-- One hit from a player. Returns (ok, message, killed).
-- The damage comes from the server's view of the player's drill, never from the client.
function BossRoom.attack(
	room: Room,
	data: Types.PlayerData,
	userId: string,
	bossId: string,
	now: number
): (boolean, string, boolean)
	local fight = BossRoom.fightFor(room, bossId, now)
	if fight == nil then
		return false, "Unknown boss", false
	end
	if fight.defeated then
		return false, fight.def.name .. " is defeated. It returns soon", false
	end
	if not BossFight.canAttack(data, fight) then
		return false, "Only the boss at your deepest layer can be attacked", false
	end

	local applied, reason = BossFight.damage(fight, userId, BossFight.attackDamage(data))
	if reason ~= nil then
		return false, "Attack failed", false
	end

	if fight.defeated then
		room.defeatedAt[bossId] = now
		return true, fight.def.name .. " defeated!", true
	end
	return true,
		"Hit for " .. tostring(applied) .. ". " .. fight.def.name .. " at " .. tostring(fight.hp) .. " HP",
		false
end

-- Pays out a defeated boss to the players who are online. Each contributor gets a share of
-- the cash and the drill rewards. Every online player at the boss's layer moves on to the next
-- layer, contributors or not. Returns the userIds that got rewards.
function BossRoom.payout(
	fight: BossFight.Fight,
	online: { [string]: Types.PlayerData },
	rng: () -> number,
	newUid: () -> string
): { string }
	assert(fight.defeated, "payout called before the boss was defeated")

	local paid = {}
	for userId, data in online do
		local rewards = BossFight.rewardsFor(fight, userId, rng, newUid)
		if rewards ~= nil then
			BossFight.apply(data, fight.def, rewards)
			table.insert(paid, userId)
		else
			data.layerUnlocked = math.max(data.layerUnlocked, fight.def.layer + 1)
		end
	end
	return paid
end

-- The state of every boss, for the world display.
function BossRoom.view(room: Room, now: number): { [string]: { hp: number, maxHp: number, defeated: boolean } }
	local out = {}
	for _, def in Bosses.ALL do
		local fight = BossRoom.fightFor(room, def.id, now)
		assert(fight, "every defined boss has a fight")
		out[def.id] = { hp = fight.hp, maxHp = def.maxHp, defeated = fight.defeated }
	end
	return out
end

BossRoom.RESPAWN_SECONDS = RESPAWN_SECONDS

return BossRoom
