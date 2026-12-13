--!strict
-- AudioManager.luau
-- Modern Roblox Audio API (AudioPlayer + Wire + AudioDeviceOutput) manager

local SoundService = game:GetService("SoundService")

local AudioManager = {}

local sfxEnabled = true
local musicEnabled = true
local deviceOutput: AudioDeviceOutput? = nil

function AudioManager.Init()
	if deviceOutput then return end
	local ok, out = pcall(function()
		local o = Instance.new("AudioDeviceOutput")
		o.Name = "GameAudioOutput"
		o.Parent = SoundService
		return o
	end)
	if ok then
		deviceOutput = out
	end
end

function AudioManager.SetSettings(sfx: boolean, music: boolean)
	sfxEnabled = sfx
	musicEnabled = music
end

function AudioManager.IsSFXEnabled(): boolean
	return sfxEnabled
end

function AudioManager.IsMusicEnabled(): boolean
	return musicEnabled
end

-- Helper to play an AudioPlayer asset wired to AudioDeviceOutput when valid asset IDs are assigned
function AudioManager.PlayAsset(assetId: string?, volume: number?, playbackSpeed: number?)
	if not sfxEnabled or not deviceOutput or not assetId or assetId == "" then
		return
	end
	local player = Instance.new("AudioPlayer")
	player.Asset = assetId
	player.Volume = volume or 0.5
	player.PlaybackSpeed = playbackSpeed or 1.0
	player.Parent = SoundService

	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = deviceOutput
	wire.Parent = player

	player.Ended:Connect(function()
		player:Destroy()
	end)
	player:Play()
end

return AudioManager
