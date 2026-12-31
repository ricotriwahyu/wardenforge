--!strict
--[[
	Menyimpan setelan pemain (grafis, silau, guncangan, bahasa) antar kunjungan. Tidak memengaruhi permainan.
	Kuncinya memuat UserId supaya permintaan penghapusan data bisa ditangani otomatis. Ditulis sekali, saat
	pemain pergi atau beberapa detik sesudah perubahan terakhir.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Setelan = {}

type Isi = { SetMutu: number, SetSilau: boolean, SetGuncang: boolean, SetButir: boolean, Bahasa: string }

local TUNDA = 8
local toko: DataStore? = nil
local belum: { [Player]: Isi } = {}
local giliran: { [Player]: number } = {}

local function kunci(id: number): string
	return `pemain_{id}`
end

local function tulis(player: Player)
	local isi, t = belum[player], toko
	belum[player] = nil
	if not isi or not t then
		return
	end
	local ok, salah = pcall(function()
		t:SetAsync(kunci(player.UserId), isi, { player.UserId })
	end)
	if not ok then
		warn(`Setelan tidak tersimpan: {salah}`)
	end
end

function Setelan.masuk(player: Player)
	local ok, isi = pcall(function()
		local t = DataStoreService:GetDataStore("Setelan")
		local hasil = t:GetAsync(kunci(player.UserId))
		toko = t
		return hasil
	end)
	if ok and type(isi) == "table" and player.Parent then
		player:SetAttribute("SetelanTersimpan", HttpService:JSONEncode(isi))
	end
end

function Setelan.ubah(player: Player, mutu: number, silau: boolean, guncang: boolean, butir: boolean, bahasa: string)
	if mutu ~= mutu // 1 or mutu < 0 or mutu > 3 or (bahasa ~= "id" and bahasa ~= "en") then
		return
	end
	belum[player] = { SetMutu = mutu, SetSilau = silau, SetGuncang = guncang, SetButir = butir, Bahasa = bahasa }
	giliran[player] = (giliran[player] or 0) + 1
	local ini = giliran[player]
	task.delay(TUNDA, function()
		if giliran[player] == ini then
			tulis(player)
		end
	end)
end

function Setelan.keluar(player: Player)
	giliran[player] = nil
	tulis(player)
end

return Setelan
