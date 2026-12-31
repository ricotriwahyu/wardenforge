--!strict
--[[
	Ending yang pernah ditemukan tiap pemain, tersimpan antar sesi. Kuncinya memuat UserId, supaya permintaan
	penghapusan data bisa ditangani otomatis. Kalau DataStore tidak tersedia (Studio tanpa izin API),
	catatannya hanya bertahan selama sesi dan gamenya tetap jalan.
]]

local DataStoreService = game:GetService("DataStoreService")

local Arsip = {}

local punya: { [number]: { [string]: boolean } } = {}
local toko: DataStore? = nil

local function kunci(id: number): string
	return `pemain_{id}`
end

local function gabung(id: number, lama: any)
	if type(lama) == "table" and punya[id] then
		for _, nama in lama do
			if type(nama) == "string" then
				punya[id][nama] = true
			end
		end
	end
end

function Arsip.masuk(player: Player)
	local id = player.UserId
	punya[id] = {}
	local ok, hasil = pcall(function()
		toko = toko or DataStoreService:GetDataStore("Ending")
		return (toko :: DataStore):GetAsync(kunci(id))
	end)
	if ok then
		gabung(id, hasil)
	else
		toko = nil
		warn(`Ending tidak bisa dimuat, dicatat untuk sesi ini saja: {hasil}`)
	end
end

function Arsip.keluar(player: Player)
	punya[player.UserId] = nil
end

function Arsip.daftar(player: Player): { string }
	local daftar = {}
	for id in punya[player.UserId] or {} do
		if not string.find(id, ".", 1, true) then
			table.insert(daftar, id)
		end
	end
	return daftar
end

-- Catatan lain di berkas yang sama, namanya berawalan (misalnya "capai."); dikembalikan tanpa awalannya.
function Arsip.capaian(player: Player, awalan: string): { string }
	local daftar = {}
	for id in punya[player.UserId] or {} do
		if string.sub(id, 1, #awalan) == awalan then
			table.insert(daftar, string.sub(id, #awalan + 1))
		end
	end
	table.sort(daftar)
	return daftar
end

-- true = baru pertama kali ditemukan pemain itu.
function Arsip.tambah(player: Player, ending: string): boolean
	local id = player.UserId
	local milik = punya[id]
	if not milik or milik[ending] then
		return false
	end
	milik[ending] = true
	local t = toko
	if not t then
		return true
	end
	task.spawn(function()
		local ok, salah = pcall(function()
			t:UpdateAsync(kunci(id), function(lama)
				local daftar = if type(lama) == "table" then lama else {}
				if not table.find(daftar, ending) then
					table.insert(daftar, ending)
				end
				return daftar, { id }
			end)
		end)
		if not ok then
			warn(`Ending tidak tersimpan: {salah}`)
		end
	end)
	return true
end

return Arsip
