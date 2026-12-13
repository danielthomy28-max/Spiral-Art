--!strict
-- Tests for Shared/Config/Feedback: every kind the server sends has a sound and a usable burst.
return function(t)
	local Feedback = require(game:GetService("ReplicatedStorage").Shared.Config.Feedback)
	local expect = t.expect

	local SERVER_KINDS = { "dig", "sell", "buy", "fuse", "hit", "bossKill" }

	-- Each kind the server sends must have an effect, or the client plays nothing.
	t.test("every kind the server sends has an effect", function()
		for _, kind in SERVER_KINDS do
			expect.truthy(Feedback.EFFECTS[kind])
		end
	end)

	-- Sounds must be asset references, not empty strings.
	t.test("every sound is a rbxassetid reference", function()
		for _, effect in Feedback.EFFECTS do
			expect.truthy(string.sub(effect.sound, 1, 13) == "rbxassetid://")
			expect.truthy(#effect.sound > 13)
			expect.truthy(effect.count > 0)
		end
	end)

	-- Lifetimes and sizes must be positive, or the burst is invisible.
	t.test("every burst has positive lifetime, speed, and size", function()
		for _, effect in Feedback.EFFECTS do
			expect.truthy(effect.lifetime > 0)
			expect.truthy(effect.speed > 0)
			expect.truthy(effect.size > 0)
		end
	end)
end
