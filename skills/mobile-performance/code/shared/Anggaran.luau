--!strict
-- Tingkat mutu yang turun cepat dan naik pelan, supaya tidak bolak-balik. Murni.

export type Tingkat = { nama: string, lampu: number, bayangan: number, partikel: number, jangkauLampu: number }

local Anggaran = {}
Anggaran.__index = Anggaran

Anggaran.TINGKAT = {
	{ nama = "rendah", lampu = 8, bayangan = 0, partikel = 0.25, jangkauLampu = 60 },
	{ nama = "sedang", lampu = 14, bayangan = 2, partikel = 0.6, jangkauLampu = 90 },
	{ nama = "tinggi", lampu = 28, bayangan = 6, partikel = 1, jangkauLampu = 160 },
} :: { Tingkat }

export type Anggaran = typeof(setmetatable(
	{} :: { indeks: number, atap: number, buruk: number, baik: number, jatuh: { [number]: number }, tetap: boolean },
	Anggaran
))

local BURUK, BAIK = 40, 56 -- fps
local TURUN, NAIK = 3, 12 -- detik

function Anggaran.new(sentuh: boolean): Anggaran
	-- Ponsel mulai dari sedang: lebih baik naik pelan daripada tersendat di menit pertama.
	return setmetatable(
		{ indeks = if sentuh then 2 else 3, atap = 3, buruk = 0, baik = 0, jatuh = {}, tetap = false },
		Anggaran
	)
end

function Anggaran.kini(self: Anggaran): Tingkat
	return Anggaran.TINGKAT[self.indeks]
end

-- Pilihan pemain menang atas pengukuran. nil = kembali otomatis.
function Anggaran.tetapkan(self: Anggaran, indeks: number?)
	self.tetap = indeks ~= nil
	self.buruk, self.baik = 0, 0
	if indeks then
		self.indeks = math.clamp(indeks, 1, #Anggaran.TINGKAT)
	end
end

-- true kalau tingkatnya berubah.
function Anggaran.langkah(self: Anggaran, dt: number, fps: number): boolean
	if self.tetap then
		return false
	end
	self.buruk = if fps < BURUK then self.buruk + dt else 0
	self.baik = if fps > BAIK then self.baik + dt else 0
	if self.buruk >= TURUN and self.indeks > 1 then
		self.jatuh[self.indeks] = (self.jatuh[self.indeks] or 0) + 1
		if self.jatuh[self.indeks] >= 2 then
			self.atap = self.indeks - 1 -- sudah dua kali gagal di sini; jangan dicoba lagi
		end
		self.indeks -= 1
		self.buruk, self.baik = 0, 0
		return true
	elseif self.baik >= NAIK and self.indeks < self.atap then
		self.indeks += 1
		self.buruk, self.baik = 0, 0
		return true
	end
	return false
end

return Anggaran
