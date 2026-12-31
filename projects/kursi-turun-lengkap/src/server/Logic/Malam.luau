--!strict
--[[
	Satu malam di sekolah. Murni: waktu dan pengacak diberikan pemanggil, hasilnya daftar
	kejadian. Yang duduk di sebuah kursi (murid atau titipan) hanya diketahui modul ini.

	Janji ke pemain, dijaga tes: kursi yang turun berisi murid kalau dan hanya kalau namanya
	ada di denah dan ia belum pernah dipulangkan.

	`gaib` = nama yang tertulis di papan tapi tidak ada di daftar murid. Kursinya hanya pernah diduduki titipan,
	dan paling sering dipilih mereka. `denah` hanya memuat murid sungguhan.
]]

export type Kursi = { id: string, kelas: string, kolom: number, baris: number }

export type Aturan = {
	muridPerKelas: number,
	datang: { number },
	titipan: { number },
	mulaiMeniru: number,
	detikPerBel: number,
	detikKalauBeres: number,
	salahMaksimum: number,
	gaibPerKelas: number?,
}

-- Yang dibawa dari babak sebelumnya. Kelas yang sudah punya denah tidak diberi murid baru,
-- tapi kursinya tetap bisa diduduki titipan. `tutup` tidak pernah dipakai siapa pun.
export type Lanjut = {
	denah: { [string]: string },
	pulang: { [string]: boolean },
	tutup: { [string]: boolean },
	gaib: { [string]: string }?,
}

export type Kejadian = {
	jenis: string, -- "bel" | "pulang" | "salah" | "selesai"
	indeks: number?,
	turun: { Kursi }?,
	kursi: Kursi?,
	nama: string?,
	menang: boolean?,
	sebab: string?, -- "salah" | "waktu"
}

type Isi = "murid" | "titipan"

type Data = {
	aturan: Aturan,
	acak: () -> number,
	kursi: { Kursi },
	denah: { [string]: string },
	gaib: { [string]: string },
	isi: { [string]: Isi },
	pulang: { [string]: boolean },
	tutup: { [string]: boolean },
	antrean: { Kursi },
	bel: number,
	belBerikut: number,
	-- Titipan yang diangkat akan kembali di bel berikutnya.
	berdiri: number,
	salah: number,
	sisa: number,
	selesai: boolean,
}

local Malam = {}
Malam.__index = Malam

export type Malam = typeof(setmetatable({} :: Data, Malam))

local function kocok<T>(daftar: { T }, acak: () -> number): { T }
	local hasil = table.clone(daftar)
	for i = #hasil, 2, -1 do
		local j = math.floor(acak() * i) + 1
		hasil[i], hasil[j] = hasil[j], hasil[i]
	end
	return hasil
end

function Malam.new(
	aturan: Aturan,
	kursi: { Kursi },
	nama: { string },
	acak: () -> number,
	lanjut: Lanjut?,
	namaGaib: { string }?
): Malam
	local lama: Lanjut = lanjut or { denah = {}, pulang = {}, tutup = {} }
	local denah = table.clone(lama.denah)
	local gaib: { [string]: string } = table.clone(lama.gaib or {})
	local kelasLama: { [string]: boolean }, namaLama: { [string]: boolean } = {}, {}
	for _, k in kursi do
		if denah[k.id] then
			kelasLama[k.kelas], namaLama[denah[k.id]] = true, true
		end
	end
	local perKelas: { [string]: { Kursi } } = {}
	local kelas: { string } = {}
	for _, k in kursi do
		if kelasLama[k.kelas] or lama.tutup[k.id] then
			continue
		end
		if not perKelas[k.kelas] then
			perKelas[k.kelas] = {}
			table.insert(kelas, k.kelas)
		end
		table.insert(perKelas[k.kelas], k)
	end
	local jumlah = 0
	for _, n in aturan.datang do
		jumlah += n
	end
	assert(jumlah == #kelas * aturan.muridPerKelas, `datang berjumlah {jumlah}, murid {#kelas * aturan.muridPerKelas}`)
	local sisaNama: { string } = {}
	for _, n in nama do
		if not namaLama[n] then
			table.insert(sisaNama, n)
		end
	end
	assert(#sisaNama >= jumlah, "nama kurang dari jumlah murid")

	local murid: { Kursi } = {}
	local dipakai = kocok(sisaNama, acak)
	local sisaGaib: { string } = {}
	for _, n in namaGaib or {} do
		local terpakai = false
		for _, ada in gaib do
			terpakai = terpakai or ada == n
		end
		if not terpakai then
			table.insert(sisaGaib, n)
		end
	end
	sisaGaib = kocok(sisaGaib, acak)
	for _, k in kelas do
		local acakKursi = kocok(perKelas[k], acak)
		for i = 1, aturan.muridPerKelas do
			table.insert(murid, acakKursi[i])
			denah[acakKursi[i].id] = dipakai[#murid]
		end
		for i = 1, aturan.gaibPerKelas or 0 do
			-- Selalu tersisa kursi yang benar-benar kosong di denah.
			local bangku = acakKursi[aturan.muridPerKelas + i]
			local n = table.remove(sisaGaib)
			if bangku and n then
				gaib[bangku.id] = n
			end
		end
	end
	return setmetatable({
		aturan = aturan,
		acak = acak,
		kursi = kursi,
		denah = denah,
		gaib = gaib,
		isi = {},
		pulang = table.clone(lama.pulang),
		tutup = lama.tutup,
		antrean = kocok(murid, acak),
		bel = 0,
		belBerikut = 0,
		berdiri = 0,
		salah = 0,
		sisa = jumlah,
		selesai = false,
	}, Malam)
end

local function menunggu(self: Malam): boolean
	for _, isi in self.isi do
		if isi == "murid" then
			return true
		end
	end
	return false
end

-- Kursi naik yang boleh diduduki titipan tanpa melanggar janji di atas.
local function tempatTitipan(self: Malam, meniru: boolean): Kursi?
	local calon: { Kursi }, gaib: { Kursi } = {}, {}
	for _, k in self.kursi do
		local bernama = self.denah[k.id] ~= nil
		local boleh = if meniru then self.pulang[k.id] == true else not bernama
		if boleh and self.isi[k.id] == nil and not self.tutup[k.id] then
			table.insert(calon, k)
			if self.gaib[k.id] then
				table.insert(gaib, k)
			end
		end
	end
	if #gaib > 0 and self.acak() < 0.6 then
		calon = gaib
	end
	return if #calon > 0 then calon[math.floor(self.acak() * #calon) + 1] else nil
end

local function bunyikan(self: Malam, now: number): Kejadian
	self.bel += 1
	self.belBerikut = now + self.aturan.detikPerBel
	local turun: { Kursi } = {}
	for _ = 1, self.aturan.datang[self.bel] do
		local k = table.remove(self.antrean) :: Kursi
		self.isi[k.id] = "murid"
		table.insert(turun, k)
	end
	local titipan = self.aturan.titipan[self.bel] + self.berdiri
	self.berdiri = 0
	for i = 1, titipan do
		local meniru = i == 1 and self.bel >= self.aturan.mulaiMeniru
		local k = tempatTitipan(self, meniru) or tempatTitipan(self, not meniru)
		if k then
			self.isi[k.id] = "titipan"
			table.insert(turun, k)
		end
	end
	-- Urutan bunyi geser tidak boleh membocorkan siapa yang titipan.
	return { jenis = "bel", indeks = self.bel, turun = kocok(turun, self.acak) }
end

function Malam.langkah(self: Malam, now: number): { Kejadian }
	if self.selesai then
		return {}
	end
	if self.bel > 0 and self.bel < #self.aturan.datang and not menunggu(self) then
		self.belBerikut = math.min(self.belBerikut, now + self.aturan.detikKalauBeres)
	end
	if now < self.belBerikut then
		return {}
	end
	if self.bel >= #self.aturan.datang then
		self.selesai = true
		return { { jenis = "selesai", menang = false, sebab = "waktu" } }
	end
	return { bunyikan(self, now) }
end

function Malam.angkat(self: Malam, id: string): { Kejadian }
	local isi = self.isi[id]
	if self.selesai or isi == nil then
		return {}
	end
	local kursi: Kursi? = nil
	for _, k in self.kursi do
		if k.id == id then
			kursi = k
		end
	end
	self.isi[id] = nil
	if isi == "murid" then
		self.pulang[id] = true
		self.sisa -= 1
		local hasil: { Kejadian } = { { jenis = "pulang", kursi = kursi, nama = self.denah[id] } }
		if self.sisa == 0 then
			self.selesai = true
			table.insert(hasil, { jenis = "selesai", menang = true })
		end
		return hasil
	end
	self.salah += 1
	self.berdiri += 1
	local hasil: { Kejadian } = { { jenis = "salah", kursi = kursi } }
	if self.salah >= self.aturan.salahMaksimum then
		self.selesai = true
		table.insert(hasil, { jenis = "selesai", menang = false, sebab = "salah", kursi = kursi })
	end
	return hasil
end

function Malam.jumlahTurun(self: Malam): number
	local jumlah = 0
	for _ in self.isi do
		jumlah += 1
	end
	return jumlah
end

return Malam
