--!strict
-- Drill kit config (from the Ultimate Drill Progression kit). One entry per tier.
-- Tweak numbers here, not in code. Lives in Shared/DrillSystem so client and server can both read it.

local Config = {}

-- Mesh part names produced by generate_drills.py (Claws only exists on tiers 5-7)
Config.PartNames = { "Bit", "Collar", "Body", "Trim", "Clamps", "Claws" }

-- Grip: if the drill points the wrong way in the hand, change the rotation here.
Config.Grip = CFrame.new(0, 0, 0.6) * CFrame.Angles(0, math.rad(-90), 0) -- drill comes straight out of the fist, bit forward

Config.IdleSpinSpeed = 1.2 -- rad/s while equipped but not drilling
Config.SpinUpRate = 4 -- higher = reaches full speed faster
Config.SpinDownRate = 1.4 -- lower = longer wind-down coast

local WHITE = Color3.fromRGB(235, 240, 255)
local ICE = Color3.fromRGB(150, 175, 255)
local RED = Color3.fromRGB(255, 40, 50)
local DEEPRED = Color3.fromRGB(150, 10, 25)
local GOLD = Color3.fromRGB(255, 205, 40)
local ORANGE = Color3.fromRGB(255, 120, 20)

export type Tier = {
	DisplayName: string,
	BitColor: Color3,
	BitMaterial: Enum.Material,
	BitReflectance: number,
	DarkColor: Color3,
	BodyMaterial: Enum.Material?, -- optional built-in material for the Body and Collar (default Metal)
	TrimColor: Color3,
	FxPrimary: Color3,
	FxSecondary: Color3,
	SpinSpeed: number, -- rad/s at full power
	SparkRate: number, -- sparks/sec at the tip while drilling
	AuraRate: number, -- flame-shard wisps/sec around the body
	RingCount: number, -- orbiting swirl ribbons
	RingTilts: { number }, -- degrees, one per ring (opposite signs = helix)
	Debris: boolean, -- rock chunks + dust
	Starburst: boolean, -- pulsing 4-point star at the tip
	StarSize: number,
	Shake: number, -- camera shake (studs of offset)
	Light: number, -- point light brightness
	Shockwave: boolean, -- expanding ring on activation
}

Config.Tiers = {
	[1] = {
		DisplayName = "Starter Drill",
		BitColor = Color3.fromRGB(150, 152, 160),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.05,
		DarkColor = Color3.fromRGB(28, 28, 32),
		TrimColor = Color3.fromRGB(200, 20, 30),
		FxPrimary = WHITE,
		FxSecondary = ICE,
		SpinSpeed = 16,
		SparkRate = 18,
		AuraRate = 0,
		RingCount = 1,
		RingTilts = { 0 },
		Debris = false,
		Starburst = false,
		StarSize = 0,
		Shake = 0.015,
		Light = 0.6,
		Shockwave = false,
	},

	[2] = {
		DisplayName = "Giga Drill",
		BitColor = Color3.fromRGB(175, 180, 195),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.1,
		DarkColor = Color3.fromRGB(24, 24, 28),
		TrimColor = Color3.fromRGB(200, 20, 30),
		FxPrimary = WHITE,
		FxSecondary = ICE,
		SpinSpeed = 20,
		SparkRate = 30,
		AuraRate = 0,
		RingCount = 2,
		RingTilts = { 14, -14 },
		Debris = true,
		Starburst = false,
		StarSize = 0,
		Shake = 0.03,
		Light = 0.9,
		Shockwave = false,
	},

	[3] = {
		DisplayName = "Lagann Drill",
		BitColor = Color3.fromRGB(38, 38, 46),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.12,
		DarkColor = Color3.fromRGB(70, 8, 14),
		TrimColor = RED,
		FxPrimary = RED,
		FxSecondary = DEEPRED,
		SpinSpeed = 24,
		SparkRate = 34,
		AuraRate = 26,
		RingCount = 1,
		RingTilts = { 0 },
		Debris = false,
		Starburst = false,
		StarSize = 0,
		Shake = 0.04,
		Light = 1.4,
		Shockwave = false,
	},

	[4] = {
		DisplayName = "Super Lagann Drill",
		BitColor = GOLD,
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.25,
		DarkColor = Color3.fromRGB(26, 22, 22),
		TrimColor = RED,
		FxPrimary = GOLD,
		FxSecondary = ORANGE,
		SpinSpeed = 28,
		SparkRate = 44,
		AuraRate = 22,
		RingCount = 2,
		RingTilts = { 18, -18 },
		Debris = false,
		Starburst = true,
		StarSize = 3,
		Shake = 0.05,
		Light = 1.8,
		Shockwave = true,
	},

	[5] = {
		DisplayName = "Drill of Hope",
		BitColor = Color3.fromRGB(255, 190, 30),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.25,
		DarkColor = Color3.fromRGB(95, 12, 16),
		TrimColor = RED,
		FxPrimary = RED,
		FxSecondary = WHITE,
		SpinSpeed = 32,
		SparkRate = 56,
		AuraRate = 48,
		RingCount = 2,
		RingTilts = { 10, -10 },
		Debris = false,
		Starburst = true,
		StarSize = 6,
		Shake = 0.06,
		Light = 2.4,
		Shockwave = true,
	},

	[6] = {
		DisplayName = "The Giga Drill",
		BitColor = Color3.fromRGB(255, 205, 50),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.3,
		DarkColor = Color3.fromRGB(70, 10, 14),
		TrimColor = RED,
		FxPrimary = GOLD,
		FxSecondary = ORANGE,
		SpinSpeed = 36,
		SparkRate = 70,
		AuraRate = 40,
		RingCount = 3,
		RingTilts = { 20, 0, -20 },
		Debris = true,
		Starburst = true,
		StarSize = 5,
		Shake = 0.08,
		Light = 3,
		Shockwave = true,
	},

	[7] = {
		DisplayName = "Gurren Drill",
		BitColor = Color3.fromRGB(255, 210, 60),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.35,
		DarkColor = Color3.fromRGB(110, 8, 22),
		TrimColor = Color3.fromRGB(255, 60, 70),
		FxPrimary = RED,
		FxSecondary = WHITE,
		SpinSpeed = 44,
		SparkRate = 90,
		AuraRate = 70,
		RingCount = 4,
		RingTilts = { 28, -28, 12, -12 },
		Debris = true,
		Starburst = true,
		StarSize = 9,
		Shake = 0.11,
		Light = 4,
		Shockwave = true,
	},

	[8] = {
		DisplayName = "Flame Drill",
		BitColor = Color3.fromRGB(230, 70, 30),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.3,
		DarkColor = Color3.fromRGB(40, 12, 8),
		BodyMaterial = Enum.Material.DiamondPlate,
		TrimColor = RED,
		FxPrimary = ORANGE,
		FxSecondary = GOLD,
		SpinSpeed = 48,
		SparkRate = 90,
		AuraRate = 90,
		RingCount = 2,
		RingTilts = { 20, -20 },
		Debris = true,
		Starburst = false,
		StarSize = 0,
		Shake = 0.12,
		Light = 4.5,
		Shockwave = true,
	},

	[9] = {
		DisplayName = "Star Drill",
		BitColor = Color3.fromRGB(255, 120, 200),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.35,
		DarkColor = Color3.fromRGB(60, 10, 40),
		BodyMaterial = Enum.Material.SmoothPlastic,
		TrimColor = Color3.fromRGB(255, 80, 180),
		FxPrimary = Color3.fromRGB(255, 90, 200),
		FxSecondary = WHITE,
		SpinSpeed = 52,
		SparkRate = 100,
		AuraRate = 60,
		RingCount = 2,
		RingTilts = { 15, -15 },
		Debris = false,
		Starburst = true,
		StarSize = 8,
		Shake = 0.13,
		Light = 5,
		Shockwave = true,
	},

	[10] = {
		DisplayName = "Galaxy Drill",
		BitColor = Color3.fromRGB(90, 40, 160),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.3,
		DarkColor = Color3.fromRGB(25, 12, 45),
		BodyMaterial = Enum.Material.Basalt,
		TrimColor = Color3.fromRGB(150, 90, 255),
		FxPrimary = Color3.fromRGB(150, 90, 255),
		FxSecondary = Color3.fromRGB(200, 160, 255),
		SpinSpeed = 56,
		SparkRate = 110,
		AuraRate = 50,
		RingCount = 3,
		RingTilts = { 30, 0, -30 },
		Debris = true,
		Starburst = false,
		StarSize = 0,
		Shake = 0.14,
		Light = 5.5,
		Shockwave = true,
	},

	[11] = {
		DisplayName = "Divine Drill",
		BitColor = Color3.fromRGB(255, 215, 90),
		BitMaterial = Enum.Material.Metal,
		BitReflectance = 0.4,
		DarkColor = Color3.fromRGB(235, 228, 210),
		BodyMaterial = Enum.Material.Foil,
		TrimColor = GOLD,
		FxPrimary = GOLD,
		FxSecondary = WHITE,
		SpinSpeed = 64,
		SparkRate = 90,
		AuraRate = 40,
		RingCount = 4,
		RingTilts = { 25, -25, 10, -10 },
		Debris = true,
		Starburst = true,
		StarSize = 10,
		Shake = 0.08,
		Light = 2.5,
		Shockwave = true,
	},
} :: { Tier }

return Config
