--!strict
-- Tests for Shared/Config/Spots: the dig spots the server will accept.
return function(t)
	local Spots = require(game:GetService("ReplicatedStorage").Shared.Config.Spots)
	local expect = t.expect

	-- Every spot id is different, so a lookup never finds the wrong spot.
	t.test("spot ids are unique", function()
		local seen = {}
		for _, spot in Spots.ALL do
			expect.falsy(seen[spot.id])
			seen[spot.id] = true
		end
	end)

	-- Each layer of the mine has spots, and every spot sits on layer 1 to 3.
	t.test("every layer has spots", function()
		local count = { [1] = 0, [2] = 0, [3] = 0 }
		for _, spot in Spots.ALL do
			expect.truthy(spot.layer >= 1 and spot.layer <= 3)
			count[spot.layer] += 1
		end
		expect.truthy(count[1] > 0 and count[2] > 0 and count[3] > 0)
	end)

	-- An id that is not in the list is not found.
	t.test("get returns nil for an unknown spot", function()
		expect.falsy(Spots.get("L9_Z"))
	end)
end
