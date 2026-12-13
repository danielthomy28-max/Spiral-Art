--!strict
-- Colours of the greybox map. World builds its parts with these values, and the client uses the
-- same values to pick each part's surface art (Shared/Textures/Styles).

local MapColors: { [string]: Color3 } = {
	GRASS = Color3.fromRGB(120, 205, 140),
	DIRT = Color3.fromRGB(125, 85, 60),
	ROCK = Color3.fromRGB(80, 65, 100),
	ROAD = Color3.fromRGB(205, 195, 175),
	TOWER = Color3.fromRGB(190, 70, 60),
	ROOF = Color3.fromRGB(205, 85, 75),
	WALL = Color3.fromRGB(95, 70, 60),
	PLOT = Color3.fromRGB(150, 225, 160),
	FENCE = Color3.fromRGB(170, 115, 70),
	GLOW = Color3.fromRGB(110, 230, 255),
	TRIM = Color3.fromRGB(255, 170, 70),
	PAD = Color3.fromRGB(150, 160, 185),
	EARTH = Color3.fromRGB(90, 60, 35), -- the dug layers of the pit
	BLOCK = Color3.fromRGB(170, 40, 40), -- the red blocks of the pit
	SLOT = Color3.fromRGB(70, 72, 85), -- empty base slots
}

return MapColors
