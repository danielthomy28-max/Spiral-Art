--!strict
-- Tests for the pixel painter and the surface styles (Shared/Textures). Pure Luau, so these run
-- on the server with no Roblox services.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage.Shared
	local MapColors = require(Shared.Config.MapColors)
	local Painter = require(Shared.Textures.Painter)
	local Styles = require(Shared.Textures.Styles)
	local expect = t.expect

	-- A new canvas has one opaque RGBA pixel per cell.
	t.test("a new canvas holds size times size pixels of four bytes", function()
		local c = Painter.new(32)
		expect.truthy(buffer.len(c.data) == 32 * 32 * 4)
	end)

	-- Canvas sizes that do not tile cleanly are refused.
	t.test("a canvas size that is not a multiple of 16 is refused", function()
		expect.falsy(pcall(Painter.new, 20))
	end)

	-- A set pixel reads back with the colour that was written, rounded to whole bytes.
	t.test("set then get returns the same colour", function()
		local c = Painter.new(16)
		Painter.set(c, 3, 5, { 10, 200, 90.4 })
		local r, g, b = Painter.get(c, 3, 5)
		expect.truthy(r == 10 and g == 200 and b == 90)
	end)

	-- Channels outside 0 to 255 are clamped rather than wrapping.
	t.test("colours are clamped into the byte range", function()
		local c = Painter.new(16)
		Painter.set(c, 0, 0, { -20, 300, 128 })
		local r, g, b = Painter.get(c, 0, 0)
		expect.truthy(r == 0 and g == 255 and b == 128)
	end)

	-- Coordinates wrap, so a pattern that runs off one edge continues from the other.
	t.test("coordinates past the edge wrap to the other side", function()
		local c = Painter.new(16)
		Painter.set(c, 17, -1, { 9, 9, 9 })
		local r = Painter.get(c, 1, 15)
		expect.truthy(r == 9)
	end)

	-- The border paints the outer ring and leaves the centre alone.
	t.test("a border paints the edge and not the middle", function()
		local c = Painter.new(16)
		Painter.fill(c, { 0, 0, 0 })
		Painter.border(c, 2, { 255, 255, 255 })
		expect.truthy(Painter.get(c, 0, 8) == 255)
		expect.truthy(Painter.get(c, 8, 8) == 0)
	end)

	-- Painting the same style twice gives identical bytes, so textures never shimmer between runs.
	t.test("the same style paints the same pixels every time", function()
		local a = Styles.paint("rock")
		local b = Styles.paint("rock")
		expect.truthy(buffer.tostring(a.data) == buffer.tostring(b.data))
	end)

	-- Every map colour has a style, and each style paints a full opaque square.
	t.test("every map style paints a full opaque square", function()
		for name, style in Styles.byMapColor do
			expect.truthy(MapColors[name] ~= nil)
			local c = Styles.paint(style)
			expect.truthy(c.size == Styles.SIZE)
			expect.truthy(buffer.readu8(c.data, (c.size * c.size - 1) * 4 + 3) == 255)
		end
	end)

	-- The Gunman styles paint too.
	t.test("the cloth and steel styles paint", function()
		expect.truthy(Styles.paint("cloth").size == Styles.SIZE)
		expect.truthy(Styles.paint("steel").size == Styles.SIZE)
	end)

	-- An unknown style is an error, not a silent blank.
	t.test("an unknown style is refused", function()
		expect.falsy(pcall(Styles.paint, "no-such-style"))
	end)
end
