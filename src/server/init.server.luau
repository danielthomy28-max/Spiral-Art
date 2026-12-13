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
local Mining = require(script.Mining.Mining)
local Steal = require(script.Steal.Steal)
local Leaderboard = require(script.Game.Leaderboard)
local GlobalBoard = require(script.Game.GlobalBoard)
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
	lastDigAt: number?, -- os.clock() of the last accepted dig, for the dig cooldown
}

local SAVE_INTERVAL = 60 -- seconds between autosaves
local INCOME_INTERVAL = 5 -- seconds between income ticks

local SERVER_ID = HttpService:GenerateGUID(false)
local folder = Remotes.create()
local sessions: { [number]: Session } = {}
local room = BossRoom.new()
local hideouts = Hideouts.new(World.PLOT_COUNT)
-- Drills in progress, by thief user id. `token` tells a finished drill from a cancelled one.
local activeSteals: { [number]: { victimId: number, plot: number, token: number } } = {}
local stealCounter = 0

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

-- The global leaderboard store. If it can't be opened, the global writes do nothing.
local globalOk, globalStore = pcall(function()
	return DataStoreService:GetOrderedDataStore(GlobalBoard.STORE_NAME)
end)
local globalWriteOpen = if globalOk then globalStore else nil

-- Writes one player's wealth to the global board, and warns when the write fails.
local function writeGlobal(userId: number, data: any)
	local ok, reason = GlobalBoard.write(globalWriteOpen, userId, Leaderboard.stats(data).Wealth)
	if not ok and globalWriteOpen ~= nil then
		warn("[Global] could not write wealth for " .. tostring(userId) .. ": " .. tostring(reason))
	end
end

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

-- Writes the player list values (Layer and Wealth). Creates the leaderstats folder on first use.
local function updateLeaderstats(player: Player, data: any)
	local board = player:FindFirstChild("leaderstats")
	if board == nil then
		local created = Instance.new("Folder")
		created.Name = "leaderstats"
		for _, name in { "Layer", "Wealth" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = created
		end
		created.Parent = player
		board = created
	end
	local values = Leaderboard.stats(data)
	local layer = (board :: Instance):FindFirstChild("Layer") :: IntValue
	local wealth = (board :: Instance):FindFirstChild("Wealth") :: IntValue
	layer.Value = values.Layer
	wealth.Value = values.Wealth
end

local function sync(player: Player)
	local session = sessions[player.UserId]
	if session == nil then
		return
	end
	updateLeaderstats(player, session.data)
	local stateSync = folder:FindFirstChild("StateSync") :: RemoteEvent
	stateSync:FireClient(player, View.of(session.data, session.plot))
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

-- Stealing. A thief stands at another player's Hideout and drills for Steal.DURATION seconds.
-- The server times the drill, checks range at the start and at the end, and saves both players.
local STEAL_RANGE = 20 -- studs from the plot centre, measured flat
local STEAL_REASONS: { [string]: string } = {
	shielded = "That Vault is shielded",
	new_player = "That player is too new to rob",
	protected = "That Vault was just robbed. Try again later",
	daily_limit = "That Vault has been robbed enough today",
	empty_vault = "That Vault has nothing to take",
}

-- True when the player stands within STEAL_RANGE of the plot.
local function nearPlot(player: Player, plot: number): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local center = World.plotPosition(plot)
	if root == nil or center == nil or not root:IsA("BasePart") then
		return false
	end
	local offset = (root :: BasePart).Position - center
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= STEAL_RANGE
end

local function cancelSteal(player: Player)
	if activeSteals[player.UserId] ~= nil then
		activeSteals[player.UserId] = nil
		notify(player, "You stopped drilling")
	end
end

-- Runs when the drill time is up. A call for a cancelled or replaced drill does nothing.
local function resolveSteal(thiefId: number, token: number)
	local steal = activeSteals[thiefId]
	if steal == nil or steal.token ~= token then
		return
	end
	activeSteals[thiefId] = nil

	local thief = Players:GetPlayerByUserId(thiefId)
	local thiefSession = sessions[thiefId]
	if thief == nil or thiefSession == nil then
		return
	end
	local victimSession = sessions[steal.victimId]
	if victimSession == nil or victimSession.plot ~= steal.plot then
		notify(thief, "The Vault is gone. The steal failed")
		return
	end
	if not nearPlot(thief, steal.plot) then
		notify(thief, "You moved too far from the Vault. The steal failed")
		return
	end
	local now = os.time()
	local ok, reason = Steal.canRob(victimSession.data, now)
	if not ok then
		notify(thief, STEAL_REASONS[reason or ""] or "That Vault can't be robbed right now")
		return
	end

	local amount = Steal.apply(thiefSession.data, victimSession.data, now)
	local label = "BASE " .. string.format("%02d", steal.plot)
	notify(thief, "You took $" .. tostring(amount) .. " from " .. label)
	effect(thief, "sell")
	sync(thief)
	local victim = Players:GetPlayerByUserId(steal.victimId)
	if victim ~= nil then
		notify(victim, label .. " was robbed. You lost $" .. tostring(amount))
		sync(victim)
	end
end

local function startSteal(player: Player, targetUserId: number)
	local thiefId = player.UserId
	if sessions[thiefId] == nil then
		return
	end
	-- Pressing Steal again while drilling stops the drill.
	if activeSteals[thiefId] ~= nil then
		cancelSteal(player)
		return
	end
	if targetUserId == thiefId then
		notify(player, "You can't rob your own Vault")
		return
	end
	local victimSession = sessions[targetUserId]
	if victimSession == nil or victimSession.plot == nil then
		notify(player, "That Hideout is not on this server")
		return
	end
	local plot = victimSession.plot
	if not nearPlot(player, plot) then
		notify(player, "Walk up to the Hideout first")
		return
	end
	local ok, reason = Steal.canRob(victimSession.data, os.time())
	if not ok then
		notify(player, STEAL_REASONS[reason or ""] or "That Vault can't be robbed right now")
		return
	end

	stealCounter += 1
	local token = stealCounter
	activeSteals[thiefId] = { victimId = targetUserId, plot = plot, token = token }
	notify(
		player,
		"Drilling into BASE " .. string.format("%02d", plot) .. ". Hold still for " .. tostring(Steal.DURATION) .. "s"
	)
	local victim = Players:GetPlayerByUserId(targetUserId)
	if victim ~= nil then
		notify(victim, "Someone is drilling into your Vault!")
	end
	task.delay(Steal.DURATION, function()
		resolveSteal(thiefId, token)
	end)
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
		session = { data = data, canSave = true, pending = {}, plot = nil, lastDigAt = nil }
	elseif RunService:IsStudio() and status == "error" then
		session = {
			data = PlayerDefaults.new(os.time()),
			canSave = false,
			pending = { "Studio: saving is off. Enable API access to save progress." },
			plot = nil,
			lastDigAt = nil,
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
		World.setPlotOwner(plot, userId)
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
			writeGlobal(player.UserId, session.data)
		end
		activeSteals[player.UserId] = nil
		sessions[player.UserId] = nil
		if session.plot ~= nil then
			Hideouts.release(hideouts, player.UserId)
			World.releasePlot(session.plot)
			World.setPlotOwner(session.plot, nil)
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
	RequestStealStart = function(player: Player, payload: any)
		startSteal(player, payload.targetUserId)
	end,
	RequestStealCancel = function(player: Player)
		cancelSteal(player)
	end,
	RequestEquip = function(player: Player)
		act(player, Actions.equipBest, "buy")
	end,
	RequestDig = function(player: Player, payload: any)
		-- Digs closer together than the cooldown are dropped without a notice, since the
		-- client can fire them quickly while a player holds the prompt.
		local session = sessions[player.UserId]
		if session == nil or not Mining.digReady(session.lastDigAt, os.clock()) then
			return
		end
		session.lastDigAt = os.clock()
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
				writeGlobal(userId, session.data)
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
-- Drill kit: its own tools and tiers, running alongside the base-game drills.
local DrillServer = require(script.DrillSystem.DrillServer)
DrillServer.start()

game:BindToClose(function()
	for userId, session in sessions do
		if session.canSave then
			dataService:release(userId, session.data)
			writeGlobal(userId, session.data)
		end
	end
end)
