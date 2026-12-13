--!strict
-- Surface art for the greybox world and the Gunman. Each style is painted once into a square
-- image in a Gurren Lagann look: flat saturated colour, hard cel-shaded bands, bold ink borders
-- and rivets, with a little grain so flat areas do not read as plastic.

local Painter = require(script.Parent.Painter)

local Styles = {}

Styles.SIZE = 256

-- Which map colour (Config/MapColors) gets which style.
Styles.byMapColor = {
	GRASS = "grass",
	DIRT = "dirt",
	ROCK = "rock",
	ROAD = "road",
	TOWER = "tower",
	ROOF = "roof",
	WALL = "wall",
	PLOT = "plot",
	FENCE = "fence",
	TRIM = "trim",
	PAD = "pad",
	EARTH = "dirt",
	BLOCK = "tower",
	SLOT = "steel",
}

local painters: { [string]: () -> Painter.Canvas } = {}

painters.grass = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 104, 196, 120 })
	Painter.stripes(c, 32, 5, { 86, 176, 104 })
	Painter.stripes(c, 64, 2, { 156, 230, 156 })
	Painter.noise(c, 1, 8)
	return c
end

painters.dirt = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 146, 98, 66 })
	Painter.dots(c, 32, 2, { 100, 64, 42 })
	Painter.noise(c, 2, 16)
	return c
end

painters.rock = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 96, 78, 128 })
	Painter.stripes(c, 64, 24, { 78, 62, 106 })
	Painter.noise(c, 3, 10)
	Painter.border(c, 3, { 34, 26, 46 })
	return c
end

painters.road = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 226, 214, 190 })
	Painter.lines(c, 64, 3, { 172, 152, 128 }, false)
	Painter.lines(c, 64, 3, { 172, 152, 128 }, true)
	Painter.noise(c, 4, 4)
	return c
end

painters.tower = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 206, 64, 54 })
	Painter.stripes(c, 32, 10, { 250, 190, 60 })
	Painter.noise(c, 5, 6)
	Painter.border(c, 4, { 40, 14, 16 })
	return c
end

painters.roof = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 226, 100, 84 })
	Painter.stripes(c, 32, 6, { 246, 136, 104 })
	Painter.noise(c, 6, 5)
	Painter.border(c, 3, { 40, 14, 16 })
	return c
end

painters.wall = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 112, 82, 70 })
	Painter.bricks(c, 32, 64, 3, { 64, 46, 40 })
	Painter.noise(c, 7, 8)
	return c
end

painters.plot = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 170, 236, 172 })
	Painter.lines(c, 64, 2, { 140, 210, 150 }, false)
	Painter.lines(c, 64, 2, { 140, 210, 150 }, true)
	Painter.dots(c, 32, 3, { 118, 198, 128 })
	Painter.noise(c, 8, 5)
	return c
end

painters.fence = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 190, 130, 82 })
	Painter.lines(c, 32, 3, { 140, 92, 56 }, true)
	Painter.noise(c, 9, 8)
	return c
end

painters.trim = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 255, 186, 74 })
	Painter.stripes(c, 32, 10, { 255, 236, 150 })
	Painter.noise(c, 10, 4)
	Painter.border(c, 3, { 120, 58, 20 })
	return c
end

painters.pad = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 152, 162, 192 })
	Painter.lines(c, 64, 3, { 104, 114, 146 }, false)
	Painter.lines(c, 64, 3, { 104, 114, 146 }, true)
	Painter.dots(c, 32, 2, { 236, 240, 252 })
	Painter.noise(c, 11, 4)
	return c
end

-- Gunman styles, used by the Gunman's parts rather than the map.
painters.cloth = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 86, 110, 70 })
	Painter.lines(c, 16, 2, { 68, 90, 56 }, true)
	Painter.lines(c, 16, 2, { 68, 90, 56 }, false)
	Painter.noise(c, 12, 8)
	return c
end

painters.steel = function()
	local c = Painter.new(Styles.SIZE)
	Painter.fill(c, { 56, 58, 70 })
	Painter.stripes(c, 32, 3, { 96, 100, 116 })
	Painter.dots(c, 64, 2, { 146, 152, 170 })
	Painter.noise(c, 13, 4)
	return c
end

-- Paints the named style into a new canvas.
function Styles.paint(name: string): Painter.Canvas
	local build = painters[name]
	assert(build, "unknown surface style: " .. name)
	return build()
end

return Styles
