--!strict
-- Keadaan teka-teki satu ronde, milik bersama semua pemain. Murni; Interaksi yang menyentuh dunia.

local Rancangan = require("./Rancangan")

export type Kejadian = { jenis: "benda" | "pintu" | "tujuan" | "checkpoint" | "akhir", id: string }
export type Hasil = { ok: boolean, alasan: string?, kejadian: { Kejadian } }

local Misi = {}
Misi.__index = Misi

export type Misi = typeof(setmetatable(
	{} :: {
		r: Rancangan.Rancangan,
		milik: { [string]: boolean },
		terbuka: { [string]: boolean },
		tujuanSelesai: { [string]: boolean },
		checkpoint: string?,
		akhir: string?,
	},
	Misi
))

-- Pembuktiannya mencoba ribuan urutan; sekali per rancangan cukup, ronde berikutnya tidak perlu menunggu.
local terbukti: { [Rancangan.Rancangan]: boolean } = {}

function Misi.new(r: Rancangan.Rancangan): Misi
	if not terbukti[r] then
		local masalah = Rancangan.periksa(r)
		assert(#masalah == 0, "rancangan teka-teki cacat: " .. table.concat(masalah, "; "))
		terbukti[r] = true
	end
	return setmetatable({ r = r, milik = {}, terbuka = {}, tujuanSelesai = {}, checkpoint = nil, akhir = nil }, Misi)
end

local function cari(daftar: { any }, id: string): any
	for _, x in daftar do
		if x.id == id then
			return x
		end
	end
	return nil
end

-- Tanpa alasan = ditolak diam-diam, tidak ada yang perlu dibaca pemain.
local function tolak(alasan: string?): Hasil
	return { ok = false, alasan = alasan, kejadian = {} }
end

local function namaKurang(self: Misi, butuh: { string }?): string
	local kurang = {}
	for _, id in butuh or {} do
		if not self.milik[id] then
			table.insert(kurang, cari(self.r.benda, id).nama)
		end
	end
	return table.concat(kurang, ", ")
end

local function periksaTujuan(self: Misi, kejadian: { Kejadian })
	for _, t in self.r.tujuan do
		if not self.tujuanSelesai[t.id] and Rancangan.punya(self.milik, t.selesai) then
			self.tujuanSelesai[t.id] = true
			table.insert(kejadian, { jenis = "tujuan", id = t.id } :: Kejadian)
		end
	end
end

function Misi.ambil(self: Misi, id: string): Hasil
	local b = cari(self.r.benda, id)
	if self.akhir or not b or self.milik[id] then
		return tolak()
	end
	if not Rancangan.punya(self.milik, b.butuh) then
		return tolak(`Butuh {namaKurang(self, b.butuh)}`)
	end
	self.milik[id] = true
	local kejadian: { Kejadian } = { { jenis = "benda", id = id } }
	periksaTujuan(self, kejadian)
	return { ok = true, kejadian = kejadian }
end

function Misi.buka(self: Misi, id: string): Hasil
	local p = cari(self.r.pintu, id)
	if self.akhir or not p then
		return tolak()
	end
	if not Rancangan.punya(self.milik, p.butuh) then
		return tolak(`Terkunci. Butuh {namaKurang(self, p.butuh)}`)
	end
	self.terbuka[id] = true
	return { ok = true, kejadian = { { jenis = "pintu", id = id } } }
end

function Misi.simpan(self: Misi, id: string): Hasil
	if self.akhir or self.checkpoint == id then
		return tolak()
	end
	self.checkpoint = id
	return { ok = true, kejadian = { { jenis = "checkpoint", id = id } } }
end

-- Ending ditentukan oleh yang dibawa, bukan pilihan di menu. Yang pertama cocok menang.
function Misi.keluar(self: Misi, ruang: string): Hasil
	if self.akhir then
		return tolak()
	end
	for _, a in self.r.akhir do
		if a.ruang == ruang and Rancangan.akhirTerpenuhi(a, self.milik) then
			self.akhir = a.id
			return { ok = true, kejadian = { { jenis = "akhir", id = a.id } } }
		end
	end
	return tolak("Belum bisa pergi")
end

function Misi.tujuanKini(self: Misi): Rancangan.Tujuan?
	for _, t in self.r.tujuan do
		if not self.tujuanSelesai[t.id] then
			return t
		end
	end
	return nil
end

-- 0..1, dipakai scare-director.
function Misi.progres(self: Misi): number
	local selesai = 0
	for _ in self.tujuanSelesai do
		selesai += 1
	end
	return if #self.r.tujuan == 0 then 0 else selesai / #self.r.tujuan
end

return Misi
