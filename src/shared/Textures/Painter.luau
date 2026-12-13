--!strict
-- Paints square RGBA images into a Roblox buffer, one pixel at a time. Every helper wraps around
-- the edges, so a texture repeats with no visible seam. Pure Luau with no Roblox services, so the
-- unit tests can run it on the server. Canvas sizes must be multiples of 16, and spacings must
-- divide the canvas size, so the pattern lines up when the image tiles.

local Painter = {}

export type Canvas = {
	size: number,
	data: buffer,
}

-- An RGB colour, each channel 0 to 255.
export type Color = { number }

function Painter.new(size: number): Canvas
	assert(size > 0 and size % 16 == 0, "canvas size must be a multiple of 16")
	return { size = size, data = buffer.create(size * size * 4) }
end

local function byte(v: number): number
	return math.clamp(math.floor(v + 0.5), 0, 255)
end

local function index(c: Canvas, x: number, y: number): number
	return ((y % c.size) * c.size + (x % c.size)) * 4
end

-- Sets one pixel. Coordinates wrap past the edges.
function Painter.set(c: Canvas, x: number, y: number, col: Color)
	local i = index(c, x, y)
	buffer.writeu8(c.data, i, byte(col[1]))
	buffer.writeu8(c.data, i + 1, byte(col[2]))
	buffer.writeu8(c.data, i + 2, byte(col[3]))
	buffer.writeu8(c.data, i + 3, 255)
end

-- Returns the red, green and blue of one pixel.
function Painter.get(c: Canvas, x: number, y: number): (number, number, number)
	local i = index(c, x, y)
	return buffer.readu8(c.data, i), buffer.readu8(c.data, i + 1), buffer.readu8(c.data, i + 2)
end

function Painter.fill(c: Canvas, col: Color)
	for y = 0, c.size - 1 do
		for x = 0, c.size - 1 do
			Painter.set(c, x, y, col)
		end
	end
end

-- Deterministic value in [0, 1) for a pixel, so the same texture comes out every time.
local function hash(x: number, y: number, seed: number): number
	local h = bit32.bxor(x * 73856093, y * 19349663, seed * 83492791)
	h = bit32.bxor(h, bit32.rshift(h, 15))
	return bit32.band(h, 0xFFFF) / 0x10000
end

-- Adds the same random amount of light or dark to all three channels of every pixel: grain.
function Painter.noise(c: Canvas, seed: number, strength: number)
	for y = 0, c.size - 1 do
		for x = 0, c.size - 1 do
			local r, g, b = Painter.get(c, x, y)
			local n = (hash(x, y, seed) * 2 - 1) * strength
			Painter.set(c, x, y, { r + n, g + n, b + n })
		end
	end
end

-- Diagonal bands where (x + y) falls in the first `width` of every `period`: cel-shading hatch.
function Painter.stripes(c: Canvas, period: number, width: number, col: Color)
	for y = 0, c.size - 1 do
		for x = 0, c.size - 1 do
			if (x + y) % period < width then
				Painter.set(c, x, y, col)
			end
		end
	end
end

-- Straight lines every `spacing` pixels, horizontal or vertical: panel seams, planks, stitching.
function Painter.lines(c: Canvas, spacing: number, thickness: number, col: Color, vertical: boolean)
	for y = 0, c.size - 1 do
		for x = 0, c.size - 1 do
			local pos = if vertical then x else y
			if pos % spacing < thickness then
				Painter.set(c, x, y, col)
			end
		end
	end
end

-- Round dots centred on a grid of `spacing` pixels (spacing must be even): rivets, pebbles.
function Painter.dots(c: Canvas, spacing: number, radius: number, col: Color)
	local half = math.floor(spacing / 2)
	for cy = half, c.size - 1, spacing do
		for cx = half, c.size - 1, spacing do
			for dy = -radius, radius do
				for dx = -radius, radius do
					if dx * dx + dy * dy <= radius * radius then
						Painter.set(c, cx + dx, cy + dy, col)
					end
				end
			end
		end
	end
end

-- A solid frame `thickness` pixels wide around the edge: the ink outline.
function Painter.border(c: Canvas, thickness: number, col: Color)
	for y = 0, c.size - 1 do
		for x = 0, c.size - 1 do
			if x < thickness or y < thickness or x >= c.size - thickness or y >= c.size - thickness then
				Painter.set(c, x, y, col)
			end
		end
	end
end

-- Staggered brick courses: mortar every `rowHeight` rows and every `brickWidth` columns, with
-- alternate rows shifted by half a brick.
function Painter.bricks(c: Canvas, rowHeight: number, brickWidth: number, mortar: number, col: Color)
	for y = 0, c.size - 1 do
		local shift = if math.floor(y / rowHeight) % 2 == 0 then 0 else brickWidth / 2
		for x = 0, c.size - 1 do
			if y % rowHeight < mortar or (x + shift) % brickWidth < mortar then
				Painter.set(c, x, y, col)
			end
		end
	end
end

return Painter
