--!strict
-- Tests for the space backdrop painter (Shared/Textures/SkyPainter). Pure Luau, so these run on
-- the server with no Roblox services.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Shared = ReplicatedStorage.Shared
	local Painter = require(Shared.Textures.Painter)
	local SkyPainter = require(Shared.Textures.SkyPainter)
	local expect = t.expect

	-- The six faces are unit normals with a pair of perpendicular, unit-length in-plane axes.
	t.test("each sky face has perpendicular unit axes", function()
		for _, face in SkyPainter.FACES do
			expect.truthy(math.abs(face.n.Magnitude - 1) < 1e-6)
			expect.truthy(math.abs(face.n:Dot(face.u)) < 1e-6)
			expect.truthy(math.abs(face.n:Dot(face.v)) < 1e-6)
			expect.truthy(math.abs(face.u:Dot(face.v)) < 1e-6)
		end
	end)

	-- Adjacent faces share an edge. Looking along that edge from either face gives the same
	-- direction, so the cube has no visible seam there. Checks +X against -Z along their shared edge.
	t.test("adjacent cube faces agree along their shared edge", function()
		local plusX, minusZ
		for _, face in SkyPainter.FACES do
			if face.n == Vector3.new(1, 0, 0) then
				plusX = face
			elseif face.n == Vector3.new(0, 0, -1) then
				minusZ = face
			end
		end
		assert(plusX and minusZ, "faces missing")
		local a = (plusX.n + plusX.u * 1 + plusX.v * 0.3).Unit
		local b = (minusZ.n + minusZ.u * 1 + minusZ.v * 0.3).Unit
		expect.truthy((a - b).Magnitude < 1e-6)
	end)

	-- Sampled colours are whole bytes in range.
	t.test("sampled colours stay inside the byte range", function()
		local dirs = {
			Vector3.new(0, 1, 0),
			Vector3.new(0, -1, 0),
			Vector3.new(0.3, 0, -1).Unit,
			Vector3.new(-0.55, 0.32, -0.77).Unit,
		}
		for _, d in dirs do
			local r, g, b = SkyPainter.sample(d.Unit)
			expect.truthy(r >= 0 and r <= 255 and g >= 0 and g <= 255 and b >= 0 and b <= 255)
		end
	end)

	-- The same direction always paints the same colour, so the sky does not shimmer.
	t.test("the same direction samples the same colour", function()
		local d = Vector3.new(0.4, 0.2, -0.9).Unit
		local r1, g1, b1 = SkyPainter.sample(d)
		local r2, g2, b2 = SkyPainter.sample(d)
		expect.truthy(r1 == r2 and g1 == g2 and b1 == b2)
	end)

	-- Painting a slice writes opaque pixels into exactly those rows.
	t.test("paintRows fills only the rows asked for", function()
		local canvas = Painter.new(16)
		SkyPainter.paintRows(canvas, SkyPainter.FACES[5], 0, 4)
		expect.truthy(buffer.readu8(canvas.data, 3) == 255)
		expect.truthy(buffer.readu8(canvas.data, (15 * 16) * 4 + 3) == 0)
	end)
end
