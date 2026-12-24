--!strict

local SoundService = game:GetService("SoundService")

local AudioController = {}

local muted = false

-- Built-in client sounds guaranteed to play cleanly in Studio with zero 403 errors.
-- Swap any entry with a custom rbxassetid:// from the Creator Store whenever you add SFX!
local SOUND_BANK: { [string]: { Id: string, Volume: number, PitchMin: number, PitchMax: number } } = {
	Throw = { Id = "rbxasset://sounds/action_get_up.mp3", Volume = 0.45, PitchMin = 1.25, PitchMax = 1.45 },
	Catch = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.4, PitchMin = 1.4, PitchMax = 1.7 },
	RareCatch = { Id = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.35, PitchMin = 1.35, PitchMax = 1.55 },
	DummyHit = { Id = "rbxasset://sounds/action_jump_land.mp3", Volume = 0.4, PitchMin = 0.95, PitchMax = 1.2 },
	Buy = { Id = "rbxasset://sounds/volume_slider.ogg", Volume = 0.55, PitchMin = 1.25, PitchMax = 1.35 },
	Click = { Id = "rbxasset://sounds/volume_slider.ogg", Volume = 0.3, PitchMin = 0.95, PitchMax = 1.05 },
	Error = { Id = "rbxasset://sounds/ouch.ogg", Volume = 0.25, PitchMin = 0.85, PitchMax = 0.95 },
	Rebirth = { Id = "rbxasset://sounds/action_jump.mp3", Volume = 0.55, PitchMin = 1.3, PitchMax = 1.5 },
}

local cache: { [string]: Sound } = {}

function AudioController.Init()
	local folder = SoundService:FindFirstChild("LassoSFX") or Instance.new("Folder")
	folder.Name = "LassoSFX"
	folder.Parent = SoundService

	for name, cfg in SOUND_BANK do
		local snd = Instance.new("Sound")
		snd.Name = name
		snd.SoundId = cfg.Id
		snd.Volume = cfg.Volume
		snd.Parent = folder
		cache[name] = snd
	end
end

function AudioController.Play(name: string)
	if muted then
		return
	end
	local snd = cache[name]
	local cfg = SOUND_BANK[name]
	if not snd or not cfg then
		return
	end
	local pitch = cfg.PitchMin + math.random() * (cfg.PitchMax - cfg.PitchMin)
	snd.PlaybackSpeed = pitch
	pcall(function()
		snd:Play()
	end)
end

function AudioController.ToggleMute(): boolean
	muted = not muted
	return muted
end

function AudioController.IsMuted(): boolean
	return muted
end

return AudioController
