--!strict
-- Creates the RemoteEvents under ReplicatedStorage.Remotes and wires them to the Router.
-- Runtime only (uses Instances and Players), so it is checked in Studio, not unit tested.
-- Names come from Shared.Remotes.Names so client and server agree.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Names = require(ReplicatedStorage.Shared.Remotes.Names)

local Remotes = {}

-- Returns the Remotes folder, creating any missing RemoteEvent. Safe to call twice.
function Remotes.create(): Folder
	local folder = ReplicatedStorage:FindFirstChild(Names.FOLDER)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Names.FOLDER
		folder.Parent = ReplicatedStorage
	end
	assert(folder, "Remotes folder missing")

	local function ensure(name: string)
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
	for _, name in Names.requests do
		ensure(name)
	end
	for _, name in Names.events do
		ensure(name)
	end
	return folder
end

-- Connects each request remote to the Router. Logs rejected requests that point to
-- a bug or an attack (invalid payloads, handler errors). Rate limiting is silent,
-- since normal play can hit it and it would flood the log.
function Remotes.connect(folder: Folder, router: any)
	for _, name in Names.requests do
		local remote = folder:FindFirstChild(name)
		assert(remote and remote:IsA("RemoteEvent"), `missing RemoteEvent {name}`)
		remote.OnServerEvent:Connect(function(player: Player, payload: any)
			local outcome, detail = router:dispatch(player, name, payload)
			if outcome == "invalid" or outcome == "handler_error" then
				warn(`[Net] {outcome} from {player.Name} on {name}: {tostring(detail)}`)
			end
		end)
	end
end

-- Clears a player's rate limit buckets when they leave.
function Remotes.resetOnLeave(limiter: any)
	Players.PlayerRemoving:Connect(function(player: Player)
		limiter:reset(tostring(player.UserId))
	end)
end

return Remotes
