--!strict
-- Per-player request limits. Tune these with playtest data.
-- Each remote gets a burst capacity and a steady refill rate per second.
-- Keys must match Names.requests; the Router denies any request with no limit.

local Limits = {
	RequestDig = { capacity = 20, refillPerSecond = 10 },
	RequestSell = { capacity = 5, refillPerSecond = 1 },
	RequestBuy = { capacity = 10, refillPerSecond = 2 },
	RequestDeposit = { capacity = 5, refillPerSecond = 1 },
	RequestWithdraw = { capacity = 5, refillPerSecond = 1 },
	RequestPlaceGunman = { capacity = 5, refillPerSecond = 1 },
	RequestAttackBoss = { capacity = 10, refillPerSecond = 4 },
	RequestStealStart = { capacity = 3, refillPerSecond = 0.2 },
	RequestStealCancel = { capacity = 3, refillPerSecond = 0.2 },
	RequestBuyGunman = { capacity = 5, refillPerSecond = 1 },
	RequestBuySlot = { capacity = 5, refillPerSecond = 1 },
	RequestState = { capacity = 5, refillPerSecond = 1 }, -- the client retries this once a second until it gets state
	RequestEquip = { capacity = 5, refillPerSecond = 1 },
	RequestFuse = { capacity = 3, refillPerSecond = 0.5 },
}

return Limits
