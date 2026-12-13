--!strict
-- Remote names shared by client and server, so they cannot drift apart.
-- See docs/architecture.md section 5.
-- requests: client -> server. events: server -> client.

local Names = {}

Names.requests = {
	"RequestDig",
	"RequestSell",
	"RequestBuy",
	"RequestDeposit",
	"RequestWithdraw",
	"RequestPlaceGunman",
	"RequestAttackBoss",
	"RequestStealStart",
	"RequestStealCancel",
	"RequestBuyGunman",
	"RequestBuySlot",
	"RequestState",
	"RequestEquip",
	"RequestFuse",
} :: { string }

Names.events = {
	"StateSync",
	"StateDelta",
	"Notify",
	"Effect",
} :: { string }

-- Name of the folder under ReplicatedStorage that holds the remotes.
Names.FOLDER = "Remotes"

return Names
