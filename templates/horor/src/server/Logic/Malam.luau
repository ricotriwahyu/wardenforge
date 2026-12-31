--!strict
--[[
	Satu malam ronda sebagai mesin keadaan murni.
	Masukan: waktu (`langkah`) dan pola ketukan (`dengar`). Keluaran: daftar kejadian.

	Inti permainan adalah serangan putar-ulang: warga memakai sandi jam ini, sedangkan
	peniru hanya bisa mengulang yang PERNAH ia dengar (sandi jam lalu, atau ketukan
	salah milik pemain). Selain dari rumah kosong, sandi jam ini selalu berarti warga.
]]

local Irama = require("./Irama")
local Sandi = require("./Sandi")

export type Rumah = { id: string, nama: string, garduId: string, kosong: boolean }

export type Aturan = {
	jam: { string },
	detikPerJam: number,
	jadwalPertama: { number },
	jadwal: { number },
	batasJawab: number,
	rumahHilangKalah: number,
	alarmPalsuDitoleransi: number,
	ancamanMinimum: { number },
	ancamanMaksimum: number,
	jamMulaiRumahKosong: number,
	peluangRumahKosong: number,
	jamMulaiMelenceng: number,
	peluangMelenceng: number,
	peluangPeniru: number,
}

export type Panggilan = {
	rumah: Rumah,
	peniru: boolean,
	kelompok: { number },
	jeda: { number },
	batas: number,
}

-- Satu bentuk datar: `jenis` menentukan kolom mana yang terisi.
export type Kejadian = {
	jenis: string,
	indeks: number?,
	label: string?,
	panggilan: Panggilan?,
	hasil: string?,
	rumah: Rumah?,
	padam: boolean?,
	usir: boolean?,
	tingkat: number?,
	menang: boolean?,
	menyala: number?,
	total: number?,
}

type Terdengar = { kelompok: { number }, jeda: { number }? }

type Isi = {
	aturan: Aturan,
	acak: () -> number,
	tempo: { dalam: number, antar: number },
	rumah: { Rumah },
	sandi: { { number } },
	menyala: { [string]: boolean },
	alarmPalsu: number,
	ancaman: number,
	jam: number,
	jadwalBerikut: number,
	panggilan: Panggilan?,
	terdengar: { Terdengar },
	beruntun: { peniru: boolean, jumlah: number },
	selesai: boolean,
}

local Malam = {}
Malam.__index = Malam

export type Malam = typeof(setmetatable({} :: Isi, Malam))

function Malam.new(aturan: Aturan, tempo: { dalam: number, antar: number }, rumah: { Rumah }, acak: () -> number): Malam
	local menyala = {}
	for _, r in rumah do
		if not r.kosong then
			menyala[r.id] = true
		end
	end
	return setmetatable(
		{
			aturan = aturan,
			acak = acak,
			tempo = tempo,
			rumah = rumah,
			sandi = Sandi.buat(#aturan.jam, acak),
			menyala = menyala,
			alarmPalsu = 0,
			ancaman = 0,
			jam = 0,
			jadwalBerikut = 1,
			panggilan = nil,
			terdengar = {},
			beruntun = { peniru = false, jumlah = 0 },
			selesai = false,
		} :: Isi,
		Malam
	)
end

function Malam.jumlahMenyala(self: Malam): (number, number)
	local menyala, total = 0, 0
	for _, r in self.rumah do
		if not r.kosong then
			total += 1
			if self.menyala[r.id] then
				menyala += 1
			end
		end
	end
	return menyala, total
end

local function pilih<T>(self: Malam, daftar: { T }): T
	return daftar[math.min(#daftar, 1 + math.floor(self.acak() * #daftar))]
end

local function aturAncaman(self: Malam, tingkat: number, keluar: { Kejadian })
	local minimum = self.aturan.ancamanMinimum[math.max(1, self.jam)] or 0
	local baru = math.clamp(tingkat, minimum, self.aturan.ancamanMaksimum)
	if baru ~= self.ancaman then
		self.ancaman = baru
		table.insert(keluar, { jenis = "ancaman", tingkat = baru })
	end
end

local function periksaAkhir(self: Malam, keluar: { Kejadian }, subuh: boolean)
	local menyala, total = self:jumlahMenyala()
	local kalah = total - menyala >= self.aturan.rumahHilangKalah
	if kalah or subuh then
		self.selesai = true
		self.panggilan = nil
		table.insert(keluar, { jenis = "selesai", menang = not kalah, menyala = menyala, total = total })
	end
end

local function padamkan(self: Malam, rumah: Rumah): boolean
	if self.menyala[rumah.id] then
		self.menyala[rumah.id] = false
		return true
	end
	return false
end

local function tutup(self: Malam, hasil: string, padam: boolean, usir: boolean, keluar: { Kejadian })
	local panggilan = self.panggilan :: Panggilan
	self.panggilan = nil
	table.insert(keluar, {
		jenis = "hasil",
		hasil = hasil,
		rumah = panggilan.rumah,
		padam = padam and padamkan(self, panggilan.rumah),
		usir = usir,
	})
end

-- Isi mulut peniru. nil = belum ada yang bisa ia tiru.
local function tiruan(self: Malam): (Terdengar?, Rumah?)
	local sekarang = self.sandi[self.jam]
	local kosong: Rumah? = nil
	for _, r in self.rumah do
		if r.kosong then
			kosong = r
		end
	end
	if kosong and self.jam >= self.aturan.jamMulaiRumahKosong and self.acak() < self.aturan.peluangRumahKosong then
		-- Sandinya benar, rumahnya yang salah: tak ada yang tinggal di sana.
		return { kelompok = sekarang } :: Terdengar, kosong
	end
	local calon: { Terdengar } = {}
	for _, t in self.terdengar do
		if Irama.kunci(t.kelompok) ~= Irama.kunci(sekarang) then
			table.insert(calon, t)
		end
	end
	if #calon == 0 then
		return nil, nil
	end
	local dipilih: Terdengar = pilih(self, calon)
	if self.jam >= self.aturan.jamMulaiMelenceng and self.acak() < self.aturan.peluangMelenceng then
		local geser = Sandi.melenceng(dipilih.kelompok, self.acak)
		if Irama.kunci(geser) ~= Irama.kunci(sekarang) then
			dipilih = { kelompok = geser } :: Terdengar
		end
	end
	return dipilih, nil
end

local function mulaiPanggilan(self: Malam, now: number, keluar: { Kejadian })
	local hidup = {}
	for _, r in self.rumah do
		if self.menyala[r.id] then
			table.insert(hidup, r)
		end
	end
	if #hidup == 0 then
		return
	end

	local peniru = self.acak() < self.aturan.peluangPeniru
	-- Tidak pernah tiga kali berturut-turut jenis yang sama, supaya tak bisa ditebak buta.
	if self.beruntun.jumlah >= 2 and self.beruntun.peniru == peniru then
		peniru = not peniru
	end
	local isi: Terdengar = { kelompok = self.sandi[self.jam] }
	local rumah = pilih(self, hidup)
	if peniru then
		local tiru, dari = tiruan(self)
		if tiru then
			isi = tiru
			rumah = dari or rumah
		else
			peniru = false
		end
	end
	if self.beruntun.peniru == peniru then
		self.beruntun.jumlah += 1
	else
		self.beruntun = { peniru = peniru, jumlah = 1 }
	end

	local panggilan: Panggilan = {
		rumah = rumah,
		peniru = peniru,
		kelompok = isi.kelompok,
		jeda = isi.jeda or Sandi.jeda(isi.kelompok, self.tempo.dalam, self.tempo.antar),
		batas = now + self.aturan.batasJawab,
	}
	self.panggilan = panggilan
	table.insert(keluar, { jenis = "panggilan", panggilan = panggilan })
end

-- `now` = detik sejak malam dimulai. Panggil sesering yang diinginkan.
function Malam.langkah(self: Malam, now: number): { Kejadian }
	local keluar: { Kejadian } = {}
	if self.selesai then
		return keluar
	end

	local panggilan = self.panggilan
	if panggilan and now >= panggilan.batas then
		if panggilan.peniru then
			tutup(self, "diam", false, false, keluar)
			aturAncaman(self, self.ancaman + 1, keluar)
		else
			tutup(self, "terlambat", true, false, keluar)
			periksaAkhir(self, keluar, false)
			if self.selesai then
				return keluar
			end
		end
	end

	local jam = math.floor(now / self.aturan.detikPerJam) + 1
	if jam > #self.aturan.jam then
		periksaAkhir(self, keluar, true)
		return keluar
	end
	if jam ~= self.jam then
		-- Sandi yang baru lewat kini milik umum: peniru sudah mendengarnya.
		if self.jam > 0 then
			table.insert(self.terdengar, { kelompok = self.sandi[self.jam] })
		end
		self.jam = jam
		self.jadwalBerikut = 1
		table.insert(keluar, { jenis = "jam", indeks = jam, label = self.aturan.jam[jam] })
		aturAncaman(self, self.ancaman, keluar)
	end

	local jadwal = if jam == 1 then self.aturan.jadwalPertama else self.aturan.jadwal
	local mulai = jadwal[self.jadwalBerikut]
	if mulai and now - (jam - 1) * self.aturan.detikPerJam >= mulai and self.panggilan == nil then
		self.jadwalBerikut += 1
		mulaiPanggilan(self, now, keluar)
	end
	return keluar
end

-- Pemain menyelesaikan satu pola di sebuah gardu.
function Malam.dengar(self: Malam, garduId: string, pola: Irama.Pola): { Kejadian }
	local keluar: { Kejadian } = {}
	if self.selesai or self.jam == 0 then
		return keluar
	end
	local kunci = Irama.kunci(pola.kelompok)
	local benar = kunci == Irama.kunci(self.sandi[self.jam])
	local panggilan = self.panggilan

	if panggilan and garduId == panggilan.rumah.garduId then
		if panggilan.peniru then
			if pola.titir then
				tutup(self, "terusir", false, true, keluar)
				aturAncaman(self, self.ancaman - 1, keluar)
				return keluar
			elseif benar or kunci == Irama.kunci(panggilan.kelompok) then
				tutup(self, "terjebak", true, false, keluar)
				aturAncaman(self, self.ancaman + 1, keluar)
				periksaAkhir(self, keluar, false)
				return keluar
			end
		elseif benar then
			tutup(self, "aman", false, false, keluar)
			return keluar
		elseif pola.titir then
			self.alarmPalsu += 1
			local padam = self.alarmPalsu > self.aturan.alarmPalsuDitoleransi
			tutup(self, if padam then "alarmPalsuPadam" else "alarmPalsu", padam, false, keluar)
			aturAncaman(self, self.ancaman + 1, keluar)
			periksaAkhir(self, keluar, false)
			return keluar
		end
		table.insert(keluar, { jenis = "catatan", hasil = "salahKetuk" })
	elseif panggilan and (benar or pola.titir) then
		table.insert(keluar, { jenis = "catatan", hasil = "salahGardu" })
	end

	-- Ketukan yang meleset menjadi perbendaharaan peniru, lengkap dengan temponya.
	if not pola.titir and not benar and #pola.jeda > 0 then
		table.insert(self.terdengar, { kelompok = pola.kelompok, jeda = pola.jeda })
	end
	return keluar
end

-- Peniru menyentuh pemain: satu rumah padam, ancaman kembali ke dasar jam ini.
function Malam.tertangkap(self: Malam): { Kejadian }
	local keluar: { Kejadian } = {}
	if self.selesai then
		return keluar
	end
	local hidup = {}
	for _, r in self.rumah do
		if self.menyala[r.id] and not (self.panggilan and self.panggilan.rumah == r) then
			table.insert(hidup, r)
		end
	end
	if #hidup > 0 then
		local korban = pilih(self, hidup)
		padamkan(self, korban)
		table.insert(keluar, { jenis = "hasil", hasil = "tertangkap", rumah = korban, padam = true, usir = false })
	end
	aturAncaman(self, 0, keluar)
	periksaAkhir(self, keluar, false)
	return keluar
end

return Malam
