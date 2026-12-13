--!strict
-- Paints the space backdrop from a view direction. A pixel's colour depends only on the direction
-- it looks along, so the faces of the sky cube agree along their shared edges. Pure Luau with no
-- Roblox services, so the unit tests can run it on the server.

local Painter = require(script.Parent.Painter)

local SkyPainter = {}

export type Face = { n: Vector3, u: Vector3, v: Vector3 }

-- The six faces of a cube around the origin. A pixel on a face looks along n + u*x + v*y, where
-- x and y run from -1 to 1 across the face (v points up).
SkyPainter.FACES = {
	{ n = Vector3.new(1, 0, 0), u = Vector3.new(0, 0, -1), v = Vector3.new(0, 1, 0) },
	{ n = Vector3.new(-1, 0, 0), u = Vector3.new(0, 0, 1), v = Vector3.new(0, 1, 0) },
	{ n = Vector3.new(0, 1, 0), u = Vector3.new(1, 0, 0), v = Vector3.new(0, 0, -1) },
	{ n = Vector3.new(0, -1, 0), u = Vector3.new(1, 0, 0), v = Vector3.new(0, 0, 1) },
	{ n = Vector3.new(0, 0, 1), u = Vector3.new(-1, 0, 0), v = Vector3.new(0, 1, 0) },
	{ n = Vector3.new(0, 0, -1), u = Vector3.new(1, 0, 0), v = Vector3.new(0, 1, 0) },
} :: { Face }

local STAR_GRID = 90 -- star cells per unit of direction
local PLANET_LIGHT = Vector3.new(0.5, 0.6, 0.6).Unit
local HORIZON_GOLD = Vector3.new(0.3, 0, -1).Unit

local function basisOf(c: Vector3): (Vector3, Vector3)
	local u = c:Cross(Vector3.yAxis)
	if u.Magnitude < 1e-3 then
		u = c:Cross(Vector3.xAxis)
	end
	u = u.Unit
	return u, c:Cross(u).Unit
end

-- Feature directions: two spiral galaxies, a blue planet and a ringed planet.
local CYAN_CENTER = Vector3.new(-0.55, 0.32, -0.77).Unit
local PINK_CENTER = Vector3.new(0.72, 0.38, 0.58).Unit
local BLUE_PLANET = Vector3.new(0.9, 0.35, -0.25).Unit
local RING_PLANET = Vector3.new(-0.9, 0.22, 0.4).Unit
local CYAN_U, CYAN_V = basisOf(CYAN_CENTER)
local PINK_U, PINK_V = basisOf(PINK_CENTER)
local RING_U, RING_V = basisOf(RING_PLANET)

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Deterministic value in [0, 1) for an integer lattice point.
local function hash3(x: number, y: number, z: number): number
	local h = bit32.bxor(x * 374761393, y * 668265263, z * 1442695041)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	return bit32.band(h, 0xFFFF) / 0xFFFF
end

-- Smooth value noise in [0, 1].
local function vnoise(x: number, y: number, z: number): number
	local xi, yi, zi = math.floor(x), math.floor(y), math.floor(z)
	local tx, ty, tz = x - xi, y - yi, z - zi
	tx = tx * tx * (3 - 2 * tx)
	ty = ty * ty * (3 - 2 * ty)
	tz = tz * tz * (3 - 2 * tz)
	local c00 = lerp(hash3(xi, yi, zi), hash3(xi + 1, yi, zi), tx)
	local c10 = lerp(hash3(xi, yi + 1, zi), hash3(xi + 1, yi + 1, zi), tx)
	local c01 = lerp(hash3(xi, yi, zi + 1), hash3(xi + 1, yi, zi + 1), tx)
	local c11 = lerp(hash3(xi, yi + 1, zi + 1), hash3(xi + 1, yi + 1, zi + 1), tx)
	return lerp(lerp(c00, c10, ty), lerp(c01, c11, ty), tz)
end

local function fbm(x: number, y: number, z: number): number
	return vnoise(x, y, z) * 0.65 + vnoise(x * 2.03, y * 2.03, z * 2.03) * 0.35
end

-- How much a spiral galaxy centred on c covers direction d. Two arms wind out from the core.
local function galaxy(d: Vector3, c: Vector3, u: Vector3, v: Vector3): number
	local r = 1 - d:Dot(c)
	if r > 0.09 then
		return 0
	end
	local rad = math.sqrt(math.max(r, 0))
	local phi = math.atan2(d:Dot(v), d:Dot(u))
	local arm = 0.5 + 0.5 * math.cos(2 * phi - 7 * math.log(rad + 0.03))
	local disk = math.exp(-rad * 26) * (0.35 + 0.65 * arm)
	local core = math.exp(-rad * rad * 2500)
	return math.clamp(disk + core, 0, 1)
end

-- Whether d is on a planet centred on c with an angular radius. Returns coverage (0 or 1) and
-- how lit the sphere is at that point.
local function sphere(d: Vector3, c: Vector3, radius: number): (number, number)
	local o = d - c * d:Dot(c)
	local s = math.sin(radius)
	if o.Magnitude > s then
		return 0, 0
	end
	local rel = o / s
	local h = math.sqrt(math.max(0, 1 - rel:Dot(rel)))
	local normal = rel + c * h
	return 1, math.max(0, normal:Dot(PLANET_LIGHT))
end

-- Whether d is on the thin ring around the planet at c, which lies in the plane spanned by u, v.
local function ring(d: Vector3, c: Vector3, radius: number, u: Vector3, v: Vector3): number
	local o = d - c * d:Dot(c)
	local s = math.sin(radius)
	local along = o:Dot(u) / s
	local across = o:Dot(v) / s
	if math.abs(across) > 0.2 or math.abs(along) < 1.15 or math.abs(along) > 1.9 then
		return 0
	end
	return 1
end

-- The backdrop colour looking along direction d. Returns red, green and blue, 0 to 255.
function SkyPainter.sample(d: Vector3): (number, number, number)
	-- Deep violet, a little lighter toward the horizon.
	local horizon = 1 - math.min(1, math.abs(d.Y) * 2.2)
	local r = lerp(50, 96, horizon)
	local g = lerp(22, 44, horizon)
	local b = lerp(104, 150, horizon)

	-- Magenta nebula clouds, and a pinker wisp over them.
	local cloud = math.clamp((fbm(d.X * 2.6 + 11, d.Y * 2.6 + 5, d.Z * 2.6 + 3) - 0.45) * 2.4, 0, 1) * 0.7
	r, g, b = lerp(r, 176, cloud), lerp(g, 46, cloud), lerp(b, 150, cloud)
	local wisp = math.clamp((fbm(d.X * 6.5 - 4, d.Y * 6.5 + 9, d.Z * 6.5 + 2) - 0.5) * 2.5, 0, 1) * 0.25
	r, g, b = lerp(r, 230, wisp), lerp(g, 120, wisp), lerp(b, 210, wisp)

	-- Golden horizon glow, strongest toward the far side.
	local toward = math.max(0, d:Dot(HORIZON_GOLD))
	local gold = (1 - math.min(1, math.abs(d.Y) / 0.22)) ^ 2 * (0.35 + 0.65 * toward) * 0.9
	r, g, b = lerp(r, 255, gold), lerp(g, 180, gold), lerp(b, 90, gold)

	-- Stars: one candidate per grid cell, and most cells stay empty.
	local s = d * STAR_GRID
	local cx, cy, cz = math.floor(s.X), math.floor(s.Y), math.floor(s.Z)
	if hash3(cx, cy, cz) > 0.985 then
		local centre = Vector3.new(
			cx + 0.25 + 0.5 * hash3(cx + 1, cy, cz),
			cy + 0.25 + 0.5 * hash3(cx, cy + 1, cz),
			cz + 0.25 + 0.5 * hash3(cx, cy, cz + 1)
		)
		local bright = math.clamp(1 - (s - centre).Magnitude / 0.45, 0, 1)
		if hash3(cx, cy + 5, cz) > 0.7 then
			r, g, b = lerp(r, 255, bright), lerp(g, 214, bright), lerp(b, 150, bright)
		else
			r, g, b = lerp(r, 255, bright), lerp(g, 255, bright), lerp(b, 255, bright)
		end
	end

	-- Two spiral galaxies, cyan and pink.
	local cyan = galaxy(d, CYAN_CENTER, CYAN_U, CYAN_V)
	r, g, b = lerp(r, 90, cyan * 0.95), lerp(g, 235, cyan * 0.95), lerp(b, 255, cyan * 0.95)
	local pink = galaxy(d, PINK_CENTER, PINK_U, PINK_V)
	r, g, b = lerp(r, 255, pink * 0.9), lerp(g, 120, pink * 0.9), lerp(b, 210, pink * 0.9)

	-- A blue planet, and a warm ringed planet.
	local blueCover, blueLit = sphere(d, BLUE_PLANET, 0.075)
	if blueCover > 0 then
		local lit = blueLit
		r, g, b = lerp(30, 120, lit), lerp(50, 190, lit), lerp(120, 255, lit)
	end
	local ringCover, ringLit = sphere(d, RING_PLANET, 0.06)
	if ringCover > 0 then
		r, g, b = lerp(200, 255, ringLit), lerp(140, 190, ringLit), lerp(90, 120, ringLit)
	end
	if ring(d, RING_PLANET, 0.06, RING_U, RING_V) > 0 then
		r, g, b = lerp(r, 255, 0.85), lerp(g, 214, 0.85), lerp(b, 140, 0.85)
	end

	return math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255)
end

-- Paints rows y0 (inclusive) to y1 (exclusive) of one face of the sky cube into the canvas.
function SkyPainter.paintRows(canvas: Painter.Canvas, face: Face, y0: number, y1: number)
	local size = canvas.size
	for y = y0, y1 - 1 do
		local v = 1 - (y + 0.5) / size * 2
		for x = 0, size - 1 do
			local uu = (x + 0.5) / size * 2 - 1
			local d = (face.n + face.u * uu + face.v * v).Unit
			local r, g, b = SkyPainter.sample(d)
			local i = (y * size + x) * 4
			buffer.writeu8(canvas.data, i, math.floor(r + 0.5))
			buffer.writeu8(canvas.data, i + 1, math.floor(g + 0.5))
			buffer.writeu8(canvas.data, i + 2, math.floor(b + 0.5))
			buffer.writeu8(canvas.data, i + 3, 255)
		end
	end
end

return SkyPainter
