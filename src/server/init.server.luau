--!strict
-- Server boot for the greybox slice. Order: remotes and router, then the world, then players.
-- The server is authoritative: it owns every save, every price, and every roll.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared

local Remotes = require(script.Net.Remotes)
local RateLimiter = require(script.Net.RateLimiter)
local Limits = require(script.Net.Limits)
local Router = require(script.Net.Router)
local DataService = require(script.Data.DataService)
local Base = require(script.Base.Base)
local Hideouts = require(script.Base.Hideouts)
local Actions = require(script.Game.Actions)
local BossRoom = require(script.Game.BossRoom)
local View = require(script.Game.View)
local World = require(script.World.World)
local PlayerDefaults = require(Shared.Config.PlayerDefaults)
local BaseConfig = require(Shared.Config.BaseConfig)

type Session = {
	data: any,
	canSave: boolean, -- false only in Studio when the store is unavailable; such a session never writes
	pending: { string }, -- notices from join, sent when the client asks for state (it may not be listening yet)
	plot: number?, -- the Hideout plot held on this server, nil if all were taken
}

local SAVE_INTERVAL = 60 -- seconds between autosaves
local INCOME_INTERVAL = 5 -- seconds between income ticks

local SERVER_ID = HttpService:GenerateGUID(false)
local folder = Remotes.create()
local sessions: { [number]: Session } = {}
local room = BossRoom.new()
local hideouts = Hideouts.new(World.PLOT_COUNT)

-- Used only if the real store cannot be opened; every load then fails cleanly.
local failingStore = {
	UpdateAsync = function()
		error("DataStore unavailable")
	end,
}
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerData")
end)
local dataService = DataService.new({
	store = if storeOk then store else failingStore,
	serverId = SERVER_ID,
	now = os.time,
})

local function newUid(): string
	return HttpService:GenerateGUID(false)
end

local function notify(player: Player, text: string)
	(folder:FindFirstChild("Notify") :: RemoteEvent):FireClient(player, text)
end

-- Tells the player's client to play the feedback for an action (a sound and particles).
local function effect(player: Player, kind: string)
	(folder:FindFirstChild("Effect") :: RemoteEvent):FireClient(player, kind)
end

-- The slot numbers that hold a Gunman, for the plot display.
local function placedSlots(data: any): { [number]: boolean }
	local placed: { [number]: boolean } = {}
	for slot in data.slots do
		placed[slot] = true
	end
	return placed
end

local function sync(player: Player)
	local session = sessions[player.UserId]
	if session == nil then
		return
	end
	(folder:FindFirstChild("StateSync") :: RemoteEvent):FireClient(player, View.of(session.data, session.plot))
	if session.plot ~= nil then
		World.showPlot(session.plot, session.data.slotCount, placedSlots(session.data))
	end
end

local function refreshBosses()
	local view = BossRoom.view(room, os.time())
	for bossId, state in view do
		World.showBoss(bossId, state.hp, state.maxHp, state.defeated)
	end
end

local function onJoin(player: Player)
	local userId = player.UserId
	local status, data = dataService:load(userId)

	-- The player may have left while the load was waiting.
	if player.Parent == nil then
		if status == "loaded" and data then
			dataService:release(userId, data)
		end
		return
	end

	local session: Session
	if status == "loaded" and data then
		session = { data = data, canSave = true, pending = {}, plot = nil }
	elseif RunService:IsStudio() and status == "error" then
		session = {
			data = PlayerDefaults.new(os.time()),
			canSave = false,
			pending = { "Studio: saving is off. Enable API access to save progress." },
			plot = nil,
		}
	else
		player:Kick("Your save could not be loaded. Please rejoin.")
		return
	end
	sessions[userId] = session

	-- Give the player a Hideout plot on this server, reusing their last plot when it is free.
	local plot = Hideouts.claim(hideouts, userId, session.data.hideout)
	session.plot = plot
	if plot ~= nil then
		session.data.hideout = plot
		World.claimPlot(plot)
		table.insert(session.pending, "Your Hideout is BASE " .. string.format("%02d", plot))
	else
		table.insert(
			session.pending,
			"All Hideouts are taken on this server. Your Gunmen still earn, but you can't buy base slots until a plot frees up."
		)
	end

	-- A brand-new start gets a hint about the first loop.
	local d = session.data
	if d.cash == 0 and d.vaultCash == 0 and d.layerUnlocked == 1 then
		table.insert(session.pending, "Tip: dig a pad in the pit, then walk to SELL to turn ore into cash.")
	end

	local earned = Base.accrue(session.data, os.time(), BaseConfig.OFFLINE_CAP_SECONDS)
	if earned > 0 then
		table.insert(session.pending, "Your Gunmen earned $" .. tostring(earned) .. " while you were away")
	end
	sync(player)
end

local function onLeave(player: Player)
	local session = sessions[player.UserId]
	if session ~= nil then
		if session.canSave then
			dataService:release(player.UserId, session.data)
		end
		sessions[player.UserId] = nil
		if session.plot ~= nil then
			Hideouts.release(hideouts, player.UserId)
			World.releasePlot(session.plot)
		end
	end
end

-- Runs one player action, reports its message, and on success plays its feedback (kind, if given).
local function act(player: Player, run: (any) -> (boolean, string), kind: string?)
	local session = sessions[player.UserId]
	if session == nil then
		return
	end
	local ok, message = run(session.data)
	notify(player, message)
	if ok and kind ~= nil then
		effect(player, kind)
	end
	sync(player)
end

local handlers: { [string]: (Player, any) -> () } = {
	-- The client asks for state until it gets some, so this also delivers any notices queued at join.
	RequestState = function(player: Player)
		local session = sessions[player.UserId]
		if session == nil then
			return
		end
		for _, text in session.pending do
			notify(player, text)
		end
		session.pending = {}
		sync(player)
	end,
	RequestFuse = function(player: Player, payload: any)
		if payload.kind == "drill" then
			act(player, function(data)
				return Actions.fuseDrills(data, newUid(), function()
					return math.random()
				end)
			end, "fuse")
		else
			act(player, function(data)
				return Actions.fuseGunmen(data, newUid())
			end, "fuse")
		end
	end,
	RequestEquip = function(player: Player)
		act(player, Actions.equipBest, "buy")
	end,
	RequestDig = function(player: Player, payload: any)
		act(player, function(data)
			return Actions.dig(data, payload.targetId, math.random())
		end, "dig")
	end,
	RequestSell = function(player: Player)
		act(player, Actions.sell, "sell")
	end,
	RequestBuy = function(player: Player, payload: any)
		act(player, function(data)
			return Actions.buyDrill(data, payload.itemId, newUid())
		end, "buy")
	end,
	RequestBuyGunman = function(player: Player, payload: any)
		act(player, function(data)
			return Actions.buyGunman(data, payload.gunmanId, newUid())
		end, "buy")
	end,
	RequestBuySlot = function(player: Player)
		local session = sessions[player.UserId]
		if session ~= nil and session.plot == nil then
			notify(player, "You need a Hideout on this server to buy base slots")
			return
		end
		act(player, Actions.buySlot, "buy")
	end,
	RequestDeposit = function(player: Player, payload: any)
		act(player, function(data)
			return Actions.deposit(data, payload.amount)
		end)
	end,
	RequestWithdraw = function(player: Player, payload: any)
		act(player, function(data)
			return Actions.withdraw(data, payload.amount)
		end)
	end,
	RequestPlaceGunman = function(player: Player, payload: any)
		act(player, function(data)
			local ok, reason = Base.placeGunman(data, payload.gunmanUid, payload.slot)
			if ok then
				return true, "Gunman placed"
			end
			return false, "Can't place it there (" .. tostring(reason) .. ")"
		end)
	end,
	RequestAttackBoss = function(player: Player, payload: any)
		local session = sessions[player.UserId]
		if session == nil then
			return
		end
		local now = os.time()
		local ok, message, killed = BossRoom.attack(room, session.data, tostring(player.UserId), payload.bossId, now)
		if killed then
			local fight = BossRoom.fightFor(room, payload.bossId, now)
			if fight ~= nil then
				local online: { [string]: any } = {}
				for id, s in sessions do
					online[tostring(id)] = s.data
				end
				BossRoom.payout(fight, online, function()
					return math.random()
				end, newUid)
				for id in sessions do
					local other = Players:GetPlayerByUserId(id)
					if other then
						notify(other, message .. " Descent Drill and layer unlock go to contributors.")
						sync(other)
					end
				end
			end
		end
		refreshBosses()
		if not killed then
			notify(player, message)
			sync(player)
		end
		if ok then
			effect(player, if killed then "bossKill" else "hit")
		end
	end,
}

local limiter = RateLimiter.new(os.clock, Limits)
Remotes.resetOnLeave(limiter)
Remotes.connect(folder, Router.new({ limiter = limiter, handlers = handlers }))

World.build()
refreshBosses()

Players.PlayerAdded:Connect(function(player: Player)
	task.spawn(onJoin, player)
end)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

-- Autosave: every session that may write, keeps its lock.
task.spawn(function()
	while true do
		task.wait(SAVE_INTERVAL)
		for userId, session in sessions do
			if session.canSave then
				dataService:save(userId, session.data)
			end
		end
	end
end)

-- Income tick: Gunmen earn into the Vault, and the HUD is refreshed when they do.
task.spawn(function()
	while true do
		task.wait(INCOME_INTERVAL)
		local now = os.time()
		for userId, session in sessions do
			local earned = Base.accrue(session.data, now, BaseConfig.OFFLINE_CAP_SECONDS)
			local player = Players:GetPlayerByUserId(userId)
			if earned > 0 and player then
				sync(player)
			end
		end
		refreshBosses()
	end
end)

-- On shutdown, write every session that may write and release its lock.
game:BindToClose(function()
	for userId, session in sessions do
		if session.canSave then
			dataService:release(userId, session.data)
		end
	end
end)
