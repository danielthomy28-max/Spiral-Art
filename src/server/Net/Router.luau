--!strict
-- Routes one client request through the checks that must pass before a handler runs:
--   1. The remote name is a known request.
--   2. The player is under their rate limit.
--   3. The payload passes its validator.
-- Only then does the handler run, inside pcall, so a bug cannot crash the connection.
-- The Router holds no Roblox instances, so it is unit tested with fake players.

local Names = require(game:GetService("ReplicatedStorage").Shared.Remotes.Names)
local Validators = require(game:GetService("ReplicatedStorage").Shared.Remotes.Validators)
local RateLimiter = require(script.Parent.RateLimiter)

export type Handler = (player: any, payload: any) -> ()

export type Options = {
	limiter: RateLimiter.RateLimiter,
	handlers: { [string]: Handler },
}

-- Reasons returned by dispatch. Tests and logs match on these strings.
export type Outcome = "ok" | "unknown_remote" | "rate_limited" | "invalid" | "handler_error"

local Router = {}
Router.__index = Router

local KNOWN: { [string]: boolean } = {}
for _, name in Names.requests do
	KNOWN[name] = true
end

function Router.new(options: Options)
	local self = setmetatable({}, Router)
	self._limiter = options.limiter
	self._handlers = options.handlers
	return self
end

-- Returns (outcome, detail). `detail` is the validator's reason, or the handler error.
function Router:dispatch(player: any, name: string, payload: any): (Outcome, string?)
	if not KNOWN[name] or self._handlers[name] == nil then
		return "unknown_remote", nil
	end

	local key = tostring(player.UserId)
	if not self._limiter:allow(key, name) then
		return "rate_limited", nil
	end

	local validate = Validators.get(name)
	if validate == nil then
		return "invalid", "no validator for " .. name
	end
	local valid, reason = validate(payload)
	if not valid then
		return "invalid", reason
	end

	local ok, err = pcall(self._handlers[name], player, payload)
	if not ok then
		return "handler_error", tostring(err)
	end
	return "ok", nil
end

return Router
