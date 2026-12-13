--!strict
-- Warm key light, cool fill and a light touch of bloom and colour correction. Runs on this client
-- only, and every value comes from Shared/Config/EnvironmentArt.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnvironmentArt = require(Shared.Config.EnvironmentArt)

local LightingArt = {}

-- Finds an effect of this class under Lighting, or adds one.
local function effect(className: string): Instance
	local existing = Lighting:FindFirstChildOfClass(className :: any)
	if existing then
		return existing
	end
	local created = Instance.new(className :: any)
	created.Parent = Lighting
	return created
end

function LightingArt.apply()
	local cfg = EnvironmentArt.Lighting
	Lighting.ClockTime = cfg.ClockTime
	Lighting.Brightness = cfg.Brightness
	Lighting.Ambient = cfg.Ambient
	Lighting.OutdoorAmbient = cfg.OutdoorAmbient
	Lighting.ColorShift_Top = cfg.ColorShiftTop
	Lighting.GlobalShadows = true
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle[cfg.LightingStyle]
	end)

	local atmosphere = effect("Atmosphere") :: Atmosphere
	atmosphere.Density = cfg.Atmosphere.Density
	atmosphere.Offset = cfg.Atmosphere.Offset
	atmosphere.Color = cfg.Atmosphere.Color
	atmosphere.Decay = cfg.Atmosphere.Decay
	atmosphere.Glare = cfg.Atmosphere.Glare
	atmosphere.Haze = cfg.Atmosphere.Haze

	local bloom = effect("BloomEffect") :: BloomEffect
	bloom.Intensity = cfg.Bloom.Intensity
	bloom.Size = cfg.Bloom.Size
	bloom.Threshold = cfg.Bloom.Threshold

	local correction = effect("ColorCorrectionEffect") :: ColorCorrectionEffect
	correction.Brightness = cfg.ColorCorrection.Brightness
	correction.Contrast = cfg.ColorCorrection.Contrast
	correction.Saturation = cfg.ColorCorrection.Saturation
	correction.TintColor = cfg.ColorCorrection.TintColor

	local rays = effect("SunRaysEffect") :: SunRaysEffect
	rays.Intensity = cfg.SunRays.Intensity
	rays.Spread = cfg.SunRays.Spread
end

return LightingArt
