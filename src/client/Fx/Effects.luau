--!strict
-- Plays the feedback for a server-sent effect kind: a particle burst and a sound, on the local character.
-- The kinds and their settings live in Shared/Config/Feedback. Purely visual, so nothing here affects the game state.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Feedback = require(ReplicatedStorage.Shared.Config.Feedback)

local Effects = {}

-- A soft built-in particle texture that ships with every Roblox place.
local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

function Effects.play(kind: string)
	local effect = Feedback.EFFECTS[kind]
	if effect == nil then
		return
	end

	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return
	end

	local anchor = Instance.new("Attachment")
	anchor.Parent = root

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURE
	emitter.Color = ColorSequence.new(effect.color)
	emitter.LightEmission = 0.6
	emitter.Lifetime = NumberRange.new(effect.lifetime * 0.6, effect.lifetime)
	emitter.Speed = NumberRange.new(effect.speed * 0.5, effect.speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(effect.size)
	emitter.Transparency = NumberSequence.new(0, 1)
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(effect.count)

	local sound = Instance.new("Sound")
	sound.SoundId = effect.sound
	sound.Volume = 0.6
	sound.Parent = root
	sound:Play()

	Debris:AddItem(anchor, effect.lifetime + 1)
	Debris:AddItem(sound, 6)
end

return Effects
