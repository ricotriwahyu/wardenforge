--!strict
--[[
	Perasaan monster, di atas Otak dan tanpa panggilan ke Roblox. Diputuskan server supaya semua pemain melihat
	dan mendengar hal yang sama. Setiap perasaan memberi tahu pemain sesuatu:

	nangis    hanya saat patroli: ia berhenti dan menutup muka. Matanya hampir tidak melihat, telinganya tetap.
	          Tangis yang putus mendadak = ia menyadari sesuatu.
	terkikik  saat mencari: ia tahu kamu di sekitar sini.
	tawa      saat mengejar lama, dan sesudah menangkap.
]]

export type Rasa = "tenang" | "nangis" | "terkikik" | "tawa"
export type Rentang = { number }
export type Aturan = {
	selaNangis: Rentang, -- detik patroli tenang sebelum menangis
	lamaNangis: Rentang,
	lihatSaatNangis: number, -- 0..1, pengali jarak lihat
	selaKikik: Rentang,
	lamaKikik: number,
	selaTawa: Rentang, -- detik mengejar sebelum tertawa
	lamaTawa: number,
}

local Rasa = {}
Rasa.__index = Rasa

export type Perasaan = typeof(setmetatable(
	{} :: {
		aturan: Aturan,
		acak: () -> number,
		rasa: Rasa,
		ke: number, -- naik setiap perasaan baru dimulai; klien memilih rekaman dari angka ini
		sampai: number,
		lagi: number?,
		suasana: string,
	},
	Rasa
))

function Rasa.new(aturan: Aturan, acak: () -> number): Perasaan
	return setmetatable({
		aturan = aturan,
		acak = acak,
		rasa = "tenang" :: Rasa,
		ke = 0,
		sampai = 0,
		lagi = nil,
		suasana = "",
	}, Rasa)
end

local function antara(self: Perasaan, r: Rentang): number
	return r[1] + (r[2] - r[1]) * self.acak()
end

local function mulai(self: Perasaan, rasa: Rasa, sampai: number)
	self.rasa, self.sampai, self.ke, self.lagi = rasa, sampai, self.ke + 1, nil
end

function Rasa.tertangkap(self: Perasaan, waktu: number)
	mulai(self, "tawa", waktu + self.aturan.lamaTawa)
end

-- Namanya dijawab: ia menangis di tempat, juga kalau sedang mengejar.
function Rasa.luluh(self: Perasaan, waktu: number, lama: number)
	mulai(self, "nangis", waktu + lama)
end

function Rasa.langkah(self: Perasaan, waktu: number, state: string): Rasa
	local a = self.aturan
	-- Pulang ke rute sama tenangnya dengan patroli, jadi hitungannya tidak diulang.
	local suasana = if state == "kembali" then "patroli" else state
	if suasana ~= self.suasana then
		self.suasana, self.lagi = suasana, nil
		if self.rasa == "nangis" or self.rasa == "terkikik" then
			self.rasa = "tenang"
		end
	end
	if self.rasa ~= "tenang" then
		if waktu < self.sampai then
			return self.rasa
		end
		self.rasa = "tenang"
	end
	local sela = if suasana == "patroli"
		then a.selaNangis
		elseif suasana == "cari" then a.selaKikik
		elseif suasana == "kejar" then a.selaTawa
		else nil
	if not sela then
		return self.rasa
	end
	local lagi = self.lagi or waktu + antara(self, sela)
	self.lagi = lagi
	-- Menangis menunggu sampai ia benar-benar di rutenya.
	if waktu >= lagi and state ~= "kembali" then
		if state == "patroli" then
			mulai(self, "nangis", waktu + antara(self, a.lamaNangis))
		elseif state == "cari" then
			mulai(self, "terkikik", waktu + a.lamaKikik)
		else
			mulai(self, "tawa", waktu + a.lamaTawa)
		end
	end
	return self.rasa
end

return Rasa
