--!strict
-- Settings for the space backdrop, the lighting and the cosmetic motion. The client reads these
-- when it starts. Lower FaceSize or set Motion.Enabled to false for weaker devices.

local EnvironmentArt = {
	Sky = {
		Distance = 480, -- studs from the island to the sky walls; the far corners must stay inside the camera's far clip (about 1000 studs)
		FaceSize = 384, -- pixels per cube face; higher is sharper and slower to paint
		RowsPerFrame = 8, -- rows painted before yielding, so the client stays responsive
	},
	Lighting = {
		ClockTime = 16.5,
		Brightness = 2.2,
		Ambient = Color3.fromRGB(62, 58, 96),
		OutdoorAmbient = Color3.fromRGB(128, 120, 160),
		ColorShiftTop = Color3.fromRGB(255, 205, 150),
		LightingStyle = "Realistic",
		Atmosphere = {
			Density = 0.12,
			Offset = 0.1,
			Color = Color3.fromRGB(190, 140, 200),
			Decay = Color3.fromRGB(110, 70, 150),
			Glare = 0.15,
			Haze = 0.2,
		},
		Bloom = { Intensity = 0.55, Size = 22, Threshold = 0.95 },
		ColorCorrection = {
			Brightness = 0.02,
			Contrast = 0.06,
			Saturation = 0.12,
			TintColor = Color3.fromRGB(255, 246, 236),
		},
		SunRays = { Intensity = 0.06, Spread = 0.5 },
	},
	Motion = {
		Enabled = true, -- false turns off shooting stars, floating motes and the tower pulse
		ShootingStarDelay = { 9, 16 }, -- seconds between shooting stars, shortest and longest
		MoteRate = 2.5, -- floating motes per second over the island
		PulseTime = 2.4, -- seconds for one tower glow pulse
	},
}

return EnvironmentArt
