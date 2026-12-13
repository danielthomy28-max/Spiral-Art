--!strict
-- Feedback for each player action: a sound and a particle burst on the player's character.
-- The server sends the kind; the client plays it. Sound IDs are free Creator Store audio.
-- They were checked to load in Studio, but not listened to; tune or swap them by ear.

local Feedback = {}

export type Effect = {
	sound: string,
	color: Color3,
	count: number, -- particles in the burst
	speed: number,
	lifetime: number, -- seconds
	size: number,
}

Feedback.EFFECTS = {
	dig = {
		sound = "rbxassetid://73168198865721",
		color = Color3.fromRGB(125, 85, 60),
		count = 12,
		speed = 6,
		lifetime = 0.6,
		size = 0.6,
	},
	sell = {
		sound = "rbxassetid://134810204798705",
		color = Color3.fromRGB(255, 215, 80),
		count = 20,
		speed = 8,
		lifetime = 0.8,
		size = 0.5,
	},
	buy = {
		sound = "rbxassetid://106979530295524",
		color = Color3.fromRGB(110, 230, 255),
		count = 18,
		speed = 7,
		lifetime = 0.8,
		size = 0.5,
	},
	fuse = {
		sound = "rbxassetid://106438039031725",
		color = Color3.fromRGB(255, 120, 255),
		count = 40,
		speed = 10,
		lifetime = 1.2,
		size = 0.7,
	},
	hit = {
		sound = "rbxassetid://71649187176989",
		color = Color3.fromRGB(255, 140, 60),
		count = 8,
		speed = 6,
		lifetime = 0.4,
		size = 0.4,
	},
	bossKill = {
		sound = "rbxassetid://78597539698030",
		color = Color3.fromRGB(255, 220, 120),
		count = 60,
		speed = 12,
		lifetime = 1.5,
		size = 0.8,
	},
} :: { [string]: Effect }

return Feedback
