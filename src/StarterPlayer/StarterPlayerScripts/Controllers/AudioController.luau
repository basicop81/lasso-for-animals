--!strict

local SoundService = game:GetService("SoundService")

local AudioController = {}

local sfxMuted = false
local bgmMuted = false
local bgmSound: Sound? = nil

-- Verified free public Creator Store SFX & APMOfficial BGM
local SOUND_BANK: { [string]: { Id: string, Volume: number, PitchMin: number, PitchMax: number } } = {
	Throw = { Id = "rbxassetid://101172822588950", Volume = 0.48, PitchMin = 0.96, PitchMax = 1.12 },
	Catch = { Id = "rbxassetid://72012551195991", Volume = 0.5, PitchMin = 0.98, PitchMax = 1.14 },
	RareCatch = { Id = "rbxassetid://4612374393", Volume = 0.62, PitchMin = 0.98, PitchMax = 1.06 },
	DummyHit = { Id = "rbxassetid://9113573976", Volume = 0.42, PitchMin = 0.92, PitchMax = 1.16 },
	Buy = { Id = "rbxassetid://70423542537419", Volume = 0.5, PitchMin = 0.98, PitchMax = 1.06 },
	Click = { Id = "rbxassetid://88442833509532", Volume = 0.36, PitchMin = 0.96, PitchMax = 1.05 },
	DiceTick = { Id = "rbxassetid://88442833509532", Volume = 0.22, PitchMin = 1.18, PitchMax = 1.45 },
	DiceLock = { Id = "rbxassetid://79130903404606", Volume = 0.38, PitchMin = 0.98, PitchMax = 1.12 },
	Error = { Id = "rbxasset://sounds/ouch.ogg", Volume = 0.24, PitchMin = 0.85, PitchMax = 0.95 },
	Rebirth = { Id = "rbxassetid://1301186018", Volume = 0.58, PitchMin = 0.98, PitchMax = 1.04 },
	Announcement = { Id = "rbxassetid://1301186018", Volume = 0.45, PitchMin = 1.08, PitchMax = 1.14 },
}

local BGM_ID = "rbxassetid://1841273263" -- Cheerful upbeat acoustic loop (APMOfficial)
local BGM_VOLUME = 0.16

local cache: { [string]: Sound } = {}

function AudioController.Init()
	local folder = SoundService:FindFirstChild("LassoSFX") or Instance.new("Folder")
	folder.Name = "LassoSFX"
	folder.Parent = SoundService

	for name, cfg in SOUND_BANK do
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("Sound") then
			cache[name] = existing
		else
			local snd = Instance.new("Sound")
			snd.Name = name
			snd.SoundId = cfg.Id
			snd.Volume = cfg.Volume
			snd.Parent = folder
			cache[name] = snd
		end
	end

	-- Looping cheerful background music
	local existingBgm = folder:FindFirstChild("BGM")
	local music: Sound
	if existingBgm and existingBgm:IsA("Sound") then
		music = existingBgm
	else
		music = Instance.new("Sound")
		music.Name = "BGM"
		music.SoundId = BGM_ID
		music.Volume = BGM_VOLUME
		music.Looped = true
		music.Parent = folder
	end
	bgmSound = music
	pcall(function()
		if not music.IsPlaying then
			music:Play()
		end
	end)
end

function AudioController.Play(name: string)
	if sfxMuted then
		return
	end
	local snd = cache[name]
	local cfg = SOUND_BANK[name]
	if not snd or not cfg then
		return
	end
	snd.PlaybackSpeed = cfg.PitchMin + math.random() * (cfg.PitchMax - cfg.PitchMin)
	pcall(function()
		snd:Play()
	end)
end

function AudioController.ToggleMute(): boolean
	sfxMuted = not sfxMuted
	return sfxMuted
end

function AudioController.ToggleMusic(): boolean
	bgmMuted = not bgmMuted
	if bgmSound then
		bgmSound.Volume = if bgmMuted then 0 else BGM_VOLUME
	end
	return bgmMuted
end

function AudioController.IsMuted(): boolean
	return sfxMuted
end

function AudioController.IsMusicMuted(): boolean
	return bgmMuted
end

return AudioController
