--!strict
--[[
	Suara lewat Audio API: AudioPlayer -> (AudioReverb) -> AudioEmitter untuk 3D,
	AudioPlayer -> AudioFader -> AudioDeviceOutput untuk 2D.
	Arah dan jarak kentongan adalah informasi permainan, jadi redamannya diatur sendiri.
]]

local SoundService = game:GetService("SoundService")

local Suara = {}

-- Semua dari pustaka Pro Sound Effects / bawaan Roblox (gratis dipakai di Roblox).
local ASET = {
	kentongan = {
		"rbxassetid://9120917813",
		"rbxassetid://9120917438",
		"rbxassetid://9120917861",
		"rbxassetid://9120917609",
	},
	jangkrik = "rbxassetid://9112764573",
	dengung = "rbxassetid://9112795463",
	langkah = "rbxasset://sounds/action_footsteps_plastic.mp3",
}

local REDAMAN_KENTONGAN = { [0] = 1, [12] = 0.95, [40] = 0.62, [90] = 0.32, [170] = 0.14, [320] = 0 }
local REDAMAN_LANGKAH = { [0] = 1, [10] = 0.7, [30] = 0.25, [55] = 0 }

local gudang = Instance.new("Folder")
gudang.Name = "SuaraRonda"
gudang.Parent = SoundService

local keluaran = Instance.new("AudioDeviceOutput")
keluaran.Parent = gudang

local function kawat(dari: Instance, ke: Instance)
	local wire = Instance.new("Wire")
	wire.SourceInstance = dari
	wire.TargetInstance = ke
	wire.Parent = ke
end

local function pemutar(aset: string, induk: Instance): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = aset
	player.Parent = induk
	return player
end

export type Sumber = { bunyikan: (volume: number, kecepatan: number) -> () }

-- Sumber 3D dengan beberapa pemutar bergilir, supaya ketukan cepat tidak saling memotong.
function Suara.sumber(induk: Instance, aset: { string }, redaman: { [number]: number }, gema: boolean): Sumber
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(redaman)
	emitter.Parent = induk
	local tujuan: Instance = emitter
	if gema then
		local reverb = Instance.new("AudioReverb")
		reverb.DecayTime = 2.6
		reverb.WetLevel = -9
		reverb.DryLevel = 0
		reverb.HighCutFrequency = 3800
		reverb.Parent = emitter
		kawat(reverb, emitter)
		tujuan = reverb
	end
	local kolam: { AudioPlayer } = {}
	for i = 1, 4 do
		local player = pemutar(aset[(i - 1) % #aset + 1], emitter)
		kawat(player, tujuan)
		table.insert(kolam, player)
	end
	local giliran = 0
	return {
		bunyikan = function(volume, kecepatan)
			giliran = giliran % #kolam + 1
			local player = kolam[giliran]
			player.TimePosition = 0
			player.Volume = volume
			player.PlaybackSpeed = kecepatan
			player:Play()
		end,
	}
end

function Suara.kentongan(induk: Instance): Sumber
	return Suara.sumber(induk, ASET.kentongan, REDAMAN_KENTONGAN, true)
end

function Suara.langkah(induk: Instance): Sumber
	return Suara.sumber(induk, { ASET.langkah }, REDAMAN_LANGKAH, false)
end

local function latar(aset: string): AudioPlayer
	local player = pemutar(aset, gudang)
	player.Looping = true
	player.Volume = 0
	kawat(player, keluaran)
	player:Play()
	return player
end

local jangkrik = latar(ASET.jangkrik)
local dengung = latar(ASET.dengung)

-- Dipanggil tiap frame dengan target; perubahannya dihaluskan.
function Suara.suasana(dt: number, volumeJangkrik: number, volumeDengung: number)
	local alpha = 1 - math.exp(-dt * 1.6)
	jangkrik.Volume += (volumeJangkrik - jangkrik.Volume) * alpha
	dengung.Volume += (volumeDengung - dengung.Volume) * alpha
end

return Suara
