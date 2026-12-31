--!strict
--[[
	Gerak hantu wanita, tanpa satu pun panggilan ke Roblox: masukannya laju, belokan, arah tatap, dan state;
	keluarannya sudut tiap sendi. Setiap sendi memakai pegas, jadi rambut dan tangan tertinggal lalu menyusul,
	dan tidak ada pose yang berganti mendadak.

	Sudut dalam radian, sumbu model (menghadap -Z): x positif mengangkat yang menggantung ke depan,
	y menoleh ke kiri, z memiringkan. Pincang: kaki kanannya diseret.
]]

export type Sudut = { x: number, y: number, z: number }
export type Pose = { [string]: Sudut }
export type Masukan = {
	laju: number, -- stud/detik
	belok: number, -- radian/detik, positif ke kiri
	toleh: number, -- radian terhadap badan, positif ke kiri
	state: string?, -- state Otak; kosong = diam
	rasa: string?, -- perasaan dari Rasa: nangis, terkikik, tawa
	gaya: string?, -- jalan (atau kosong), rangkak, tiarap, terbang; khusus adegan lucu: joget, bingung
	irama: number?, -- joget: ketukan lagu; bingung: detik sejak mulai
	suara: number?, -- 0..1, kerasnya suara dari mulutnya saat ini; kosong = irama buatan
}

type Pegas = { nilai: number, laju: number }
type Sendi = { x: Pegas, y: Pegas, z: Pegas, kaku: number, redam: number }

local Gerak = {}
Gerak.__index = Gerak

-- kaku, redam. Redaman di bawah 2 * sqrt(kaku) melewati sasarannya sedikit.
local BAHAN: { [string]: { number } } = {
	pinggul = { 90, 17 },
	dada = { 70, 14 },
	leher = { 60, 12 },
	kepala = { 60, 11 },
	rahang = { 80, 15 },
	bahuN = { 55, 11 },
	bahuK = { 45, 9 },
	sikuN = { 48, 9 },
	sikuK = { 40, 7.5 },
	tanganN = { 42, 7 },
	tanganK = { 36, 6 },
	jariN = { 60, 10 },
	jariK = { 60, 10 },
	jariUjungN = { 50, 8 },
	jariUjungK = { 50, 8 },
	rokD = { 60, 11 },
	rokB = { 38, 7.5 },
	rokN = { 50, 9 },
	rokK = { 50, 9 },
	rokD2 = { 34, 7 },
	rokB2 = { 24, 5.5 },
	rokN2 = { 30, 6.5 },
	rokK2 = { 30, 6.5 },
	rambutB = { 30, 6 },
	rambutN = { 34, 5.5 },
	rambutK = { 30, 5 },
	rambutB2 = { 20, 4.5 },
	rambutN2 = { 22, 4 },
	rambutK2 = { 19, 3.8 },
}

local TIK = 1 / 120
local MAKS_DT = 0.1

export type Gerak = typeof(setmetatable(
	{} :: {
		acak: () -> number,
		sendi: { [string]: Sendi },
		pose: Pose,
		naik: number, -- stud, ayunan badan ke atas dan bawah
		samping: number, -- stud, berat badannya berpindah ke kaki yang menapak (positif ke kanan)
		maju: number, -- stud, badannya tersentak maju tiap langkah lalu tertahan
		rebah: number, -- radian, seluruh badan condong ke depan di pinggul
		oleng: number, -- radian, badan bergoyang ke samping saat merayap
		turun: number, -- stud, pinggulnya lebih rendah dari saat berdiri; negatif = melayang
		gaya: { rangkak: number, tiarap: number, terbang: number, joget: number, bingung: number }, -- 0..1, seberapa jauh ia sudah di sikap itu
		waktu: number,
		fase: number, -- siklus langkah
		laju: number,
		buru: number, -- 0 berjalan .. 1 mengejar
		sejak: number,
		state: string,
		kejang: number,
		jentik: number,
	},
	Gerak
))

function Gerak.new(acak: () -> number): Gerak
	local self = setmetatable({
		acak = acak,
		sendi = {},
		pose = {},
		naik = 0,
		samping = 0,
		maju = 0,
		rebah = 0,
		oleng = 0,
		turun = 0,
		gaya = { rangkak = 0, tiarap = 0, terbang = 0, joget = 0, bingung = 0 },
		waktu = acak() * 20,
		fase = 0,
		laju = 0,
		buru = 0,
		sejak = 0,
		state = "",
		kejang = 2,
		jentik = 1,
	}, Gerak)
	for nama, b in BAHAN do
		self.sendi[nama] = {
			x = { nilai = 0, laju = 0 },
			y = { nilai = 0, laju = 0 },
			z = { nilai = 0, laju = 0 },
			kaku = b[1],
			redam = b[2],
		}
		self.pose[nama] = { x = 0, y = 0, z = 0 }
	end
	return self
end

local function campur(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function dorong(p: Pegas, tuju: number, kaku: number, redam: number)
	p.laju += ((tuju - p.nilai) * kaku - p.laju * redam) * TIK
	p.nilai += p.laju * TIK
end

local function hentak(self: Gerak, nama: string, sumbu: string, kuat: number)
	(self.sendi[nama] :: any)[sumbu].laju += kuat
end

-- Menimpa sasaran sendi dengan sikap lain, sebanyak `n` (0..1).
local function timpa(hasil: { [string]: { number } }, sikap: { [string]: { number } }, n: number)
	for nama, tuju in sikap do
		local s = hasil[nama]
		for i = 1, 3 do
			s[i] = campur(s[i], tuju[i], n)
		end
	end
end

-- Tiga jurus, delapan ketuk masing-masing. `k` = ketukan; pinggulnya pindah sisi tiap ketuk.
local function sikapJoget(k: number): { [string]: { number } }
	local g, turun = math.sin(k * math.pi), math.abs(math.cos(k * math.pi))
	local jurus = (k // 8) % 3
	local sikap: { [string]: { number } } = {
		pinggul = { 0.04, g * 0.35, g * 0.3 },
		dada = { 0.06 - turun * 0.1, -g * 0.3, -g * 0.26 },
		leher = { 0, 0, -g * 0.1 },
		kepala = { 0.1 + turun * 0.16, g * 0.25, -g * 0.42 },
		rahang = { -0.28, 0, 0 },
		rokN = { g * 0.2, 0, g * 0.3 },
		rokK = { -g * 0.2, 0, g * 0.3 },
		rokD = { 0.1, 0, g * 0.25 },
		rokB = { -0.1, 0, g * 0.25 },
	}
	if jurus == 0 then
		-- Dua jempol di depan dada, naik turun bergantian.
		sikap.bahuN, sikap.bahuK = { 0.85 + g * 0.5, 0.1, 0.12 }, { 0.85 - g * 0.5, -0.1, -0.12 }
		sikap.sikuN, sikap.sikuK = { 1.25 - g * 0.3, 0, 0 }, { 1.25 + g * 0.3, 0, 0 }
		sikap.jariN, sikap.jariK = { 1, 0, 0 }, { 1, 0, 0 }
	elseif jurus == 1 then
		-- Kedua tangan di atas, melambai searah.
		sikap.bahuN, sikap.bahuK = { 2.7, 0, 0.3 + g * 0.45 }, { 2.7, 0, -0.3 + g * 0.45 }
		sikap.sikuN, sikap.sikuK = { 0.35, 0, 0 }, { 0.35, 0, 0 }
		sikap.jariN, sikap.jariK = { -0.1, 0, 0 }, { -0.1, 0, 0 }
	else
		-- Satu menunjuk langit lalu lantai, satu bertolak pinggang.
		sikap.bahuN, sikap.sikuN = { 1.6 + g * 1.05, 0, 0.45 }, { 0.12, 0, 0 }
		sikap.bahuK, sikap.sikuK = { -0.35, 0, -0.75 }, { 1.35, 0.6, 0 }
		sikap.jariN = { 0.9, 0, 0 }
	end
	return sikap
end

-- Kepala rebah ke satu sisi, ke sisi lain, menggaruk kepala; sejak detik kesepuluh melambai di depan muka.
local function sikapBingung(t: number): { [string]: { number } }
	local arah = if t < 1.7 then 1 elseif t < 3 then -1 else 0.7
	local sikap: { [string]: { number } } = {
		dada = { -0.12, 0, arah * 0.05 },
		leher = { 0, 0, arah * 0.18 },
		kepala = { 0.05, 0, arah * 0.62 },
		rahang = { -0.1, 0, 0 },
	}
	if t >= 10 then
		sikap.bahuN, sikap.sikuN = { 1.5, 0, 0.35 + math.sin(t * 7.5) * 0.3 }, { 1.15, 0, 0 }
		sikap.tanganN, sikap.jariN = { -0.2, 0, math.sin(t * 7.5) * 0.5 }, { -0.15, 0, 0 }
		sikap.kepala[3] = 0.4
	elseif t >= 2.6 then
		sikap.bahuN, sikap.sikuN = { 2.1, 0, 0.62 }, { 1.95 + math.sin(t * 13) * 0.12, 0, -0.35 }
		sikap.jariN = { 0.6 + math.sin(t * 13) * 0.35, 0, 0 }
	end
	return sikap
end

-- Sasaran semua sendi untuk saat ini. Pegasnya yang membuat perjalanannya halus.
local function sasaran(self: Gerak, m: Masukan): { [string]: { number } }
	local t, s = self.waktu, self.state
	local buru = self.buru
	local jalan = math.clamp(self.laju / 5, 0, 1)
	-- Langkah pincang: separuh siklus lebih lama dari separuh lainnya.
	local sudut = self.fase * 2 * math.pi
	local ayun = math.sin(sudut + 0.55 * math.sin(sudut) * (1 - buru))
	local seret = math.max(0, ayun) ^ 2 * (1 - buru)
	-- Gelombangnya merambat naik: pinggul dulu, lalu dada, bahu, dan kepala paling akhir.
	local ayunDada, ayunKepala = math.sin(sudut - 0.75), math.sin(sudut - 1.5)
	local jatuhLangkah = math.max(0, math.cos(2 * sudut - 0.5))
	-- Diam pun tidak pernah benar-benar diam: beratnya berpindah dari kaki ke kaki.
	local diam = 1 - jalan
	local goyang = math.sin(t * 0.62) * 0.7 + math.sin(t * 0.27 + 1.3) * 0.5
	local napas = math.sin(t * campur(1.5, 5.2, buru))
	local belok = math.clamp(m.belok, -4, 4)
	local toleh = math.clamp(m.toleh, -1.35, 1.35)

	local condong = -0.06 - 0.36 * buru - 0.05 * jalan
	local miringKepala, angguk = 0.12 + math.sin(t * 0.6) * 0.06, -0.08 + math.sin(t * 0.43) * 0.05
	local bahuN = 0.08 - ayunDada * 0.52 * jalan + goyang * 0.05 * diam
	local bahuK = 0.03 + ayunDada * 0.3 * jalan - goyang * 0.04 * diam
	local sikuN = 0.16 + (0.14 + 0.3 * math.max(0, -ayunKepala)) * jalan
	local sikuK = 0.10 + (0.06 + 0.2 * math.max(0, ayunKepala)) * jalan
	miringKepala += ayunKepala * 0.13 * jalan + goyang * 0.07 * diam
	angguk += jatuhLangkah * 0.09 * jalan
	local lebarN, lebarK = 0.05, -0.03
	local tanganN, tanganK = 0.1 + ayun * 0.12 * jalan, 0.05
	local genggamN, genggamK = 0.18 + math.sin(t * 0.8) * 0.12, 0.14 + math.sin(t * 0.67 + 2) * 0.12
	local rahang = 0.03 + napas * 0.015
	if s == "curiga" then
		-- Berhenti, lalu kepalanya rebah pelan melewati batas yang wajar.
		local rebah = math.clamp((self.sejak - 0.25) / 1.1, 0, 1)
		miringKepala = campur(0.12, 0.74, rebah * rebah * (3 - 2 * rebah))
		angguk, condong = 0.06, -0.02
		genggamN, genggamK = 0.75, 0.6
		sikuN, sikuK = 0.55, 0.3
	elseif s == "investigasi" then
		condong -= 0.2
		angguk = 0.12
		bahuN, bahuK = 0.75 + ayun * 0.12, 0.5 - ayun * 0.12
		sikuN, sikuK = 1.15, 1.25
		tanganN, tanganK = -0.95, -0.85 -- tangannya terkulai dari lengan yang terangkat
		genggamN, genggamK = 0.35, 0.3
	elseif s == "cari" then
		-- Satu tangan meraba di depan, kepala menyapu kiri kanan.
		condong -= 0.14
		toleh = math.clamp(toleh + math.sin(t * 1.15) * 0.45, -1.35, 1.35)
		miringKepala = 0.3 + math.sin(t * 0.8) * 0.2
		bahuN, sikuN = 1.05 + math.sin(t * 1.7) * 0.16, 0.35
		lebarN = math.sin(t * 1.15) * 0.3
		tanganN, genggamN = -0.35, -0.12 + math.sin(t * 3.1) * 0.12
	elseif s == "kejar" then
		-- Kedua tangan mencakar bergantian; yang satu selalu lebih dekat dari yang lain.
		bahuN, bahuK = 1.38 + ayun * 0.34, 1.26 - ayun * 0.34
		sikuN, sikuK = 0.34 - ayun * 0.24, 0.40 + ayun * 0.24
		lebarN, lebarK = 0.16, -0.16
		tanganN, tanganK = -0.28 + ayun * 0.2, -0.28 - ayun * 0.2
		genggamN, genggamK = 0.42 + ayun * 0.36, 0.42 - ayun * 0.36
		miringKepala = 0.16 + math.sin(t * 13) * 0.05
		angguk = 0.30 -- badannya condong, matanya tetap ke pemain
		rahang = 0.30 + math.sin(t * 9) * 0.04
	end

	local kembang, silangN, silangK = 0, 0, 0 -- bahu terangkat; siku menyilang ke depan muka
	local tekukN, tekukK, putarN = 0, 0, 0
	local rasa = m.rasa
	if rasa == "nangis" then
		-- Kedua tangan menutup muka. Isaknya mengangkat bahu, lalu tarikan napas panjang.
		local irama = math.max(0, math.sin(t * 10.5)) * math.max(0, math.sin(t * 1.5))
		local isak = math.clamp(m.suara or irama, 0, 1)
		condong, angguk = -0.24 - isak * 0.10, -0.50 - isak * 0.08
		toleh, miringKepala = 0, 0.07 + math.sin(t * 0.7) * 0.05
		bahuN, bahuK = 0.91 + isak * 0.04, 0.88 + isak * 0.04
		lebarN, lebarK, putarN = 0.11, -0.11, -0.22
		sikuN, sikuK = 1.34, 1.31
		silangN, silangK, tekukN, tekukK = -0.71, 0.71, -0.87, 0.87
		tanganN, tanganK = 0.61 - isak * 0.05, 0.57 - isak * 0.05
		genggamN, genggamK = 0.02, 0.05
		kembang, rahang = 0.10 * isak, 0.04 + 0.10 * isak
	elseif rasa == "terkikik" then
		-- Kepalanya rebah, satu tangan menutup mulut yang tertawa.
		local kikik = math.clamp(m.suara or math.max(0, math.sin(t * 24)), 0, 1)
		miringKepala, angguk = 0.62 + kikik * 0.08, angguk + 0.06
		bahuN, lebarN, sikuN = 0.72, 0.09, 1.38
		silangN, tekukN, tanganN, genggamN = -0.62, -0.93, 0.60, 0.05
		kembang, rahang = 0.13 * kikik, 0.06 + 0.16 * kikik
	elseif rasa == "tawa" then
		-- Tawanya melempar kepala ke belakang; saat mengejar tangannya tetap mencakar.
		local ha = math.clamp(m.suara or math.max(0, math.sin(t * 17)), 0, 1)
		condong += 0.30 * (1 - buru) + 0.08 * ha
		angguk += 0.34 + 0.12 * ha
		miringKepala = -0.22 + math.sin(t * 2.1) * 0.12
		if buru < 0.5 then
			bahuN, bahuK, lebarN, lebarK = 0.28, 0.24, 0.30, -0.30
			sikuN, sikuK, genggamN, genggamK = 0.62, 0.55, 0.62, 0.55
		end
		kembang, rahang = 0.14 * ha, 0.12 + 0.36 * ha
	end

	-- Merangkak, tiarap, melayang: dicampur di atas sikapnya yang biasa.
	local rangkak, tiarap, terbang = self.gaya.rangkak, self.gaya.tiarap, self.gaya.terbang
	local rayap = math.max(rangkak, tiarap)
	local merayap = math.sin(sudut)
	if rayap > 0.001 then
		-- Telapak tangan bergantian menapak; siku menonjol ke luar seperti kaki laba-laba.
		local angkatN, angkatK = math.max(0, merayap), math.max(0, -merayap)
		local jauhN = campur(1.12 + merayap * 0.5, 2.35 + merayap * 0.4, tiarap)
		local jauhK = campur(1.12 - merayap * 0.5, 2.35 - merayap * 0.4, tiarap)
		bahuN = campur(bahuN, jauhN, rayap)
		bahuK = campur(bahuK, jauhK, rayap)
		lebarN = campur(lebarN, 0.25, rayap)
		lebarK = campur(lebarK, -0.25, rayap)
		putarN = campur(putarN, campur(0.42, 0.6, tiarap), rayap)
		sikuN = campur(sikuN, 0.3 + angkatN * 0.55, rayap)
		sikuK = campur(sikuK, 0.3 + angkatK * 0.55, rayap)
		tanganN = campur(tanganN, 0.9 - angkatN * 0.9, rayap)
		tanganK = campur(tanganK, 0.9 - angkatK * 0.9, rayap)
		genggamN = campur(genggamN, -0.1 + angkatN * 0.5, rayap)
		genggamK = campur(genggamK, -0.1 + angkatK * 0.5, rayap)
		-- Kepalanya tetap menatap lurus walau badannya rebah: itu yang membuatnya salah dilihat.
		condong = campur(condong, 0.12, rayap)
		angguk = campur(angguk, campur(0.98, 1.12, tiarap), rayap)
		miringKepala = campur(miringKepala, merayap * 0.3 + 0.25, rayap)
	end
	if terbang > 0.001 then
		-- Kakinya tidak pernah menyentuh lantai. Lengannya terkulai ke belakang, atau terulur saat memburu.
		bahuN = campur(bahuN, campur(0.05 + math.sin(t * 1.1) * 0.08, 2.0, buru), terbang)
		bahuK = campur(bahuK, campur(0.02 + math.sin(t * 1.1 + 1) * 0.08, 1.85, buru), terbang)
		putarN = campur(putarN, 0.22, terbang)
		sikuN = campur(sikuN, 0.2, terbang)
		sikuK = campur(sikuK, 0.28, terbang)
		condong = campur(condong, -0.05, terbang)
		angguk = campur(angguk, campur(-0.05, 0.55, buru), terbang)
		miringKepala = campur(miringKepala, 0.42 + math.sin(t * 0.5) * 0.2, terbang)
	end
	ayun *= 1 - math.max(rayap, terbang) -- selebihnya tentang langkah kaki

	-- Rambut selalu ingin jatuh lurus ke bawah, lalu tertiup ke belakang saat ia lari.
	local tunduk = condong + angguk - self.rebah
	local tertiup = -0.30 * buru - 0.06 * jalan
	local kibas = math.sin(sudut * 2) * 0.07 * jalan
	local geleng = -belok * 0.1 + merayap * 0.22 * rayap + math.sin(t * 1.3) * 0.12 * terbang
	local jatuhKain = 0.22 * rayap - 0.16 * terbang -- gaunnya terseret di lantai, atau berkibar di belakang
	local hasil: { [string]: { number } } = {
		pinggul = {
			condong * 0.35 - jatuhLangkah * 0.04 * jalan,
			ayun * 0.27 * jalan + goyang * 0.04 * diam,
			ayun * 0.11 * jalan - seret * 0.11 * jalan + goyang * 0.045 * diam,
		},
		dada = {
			condong * 0.65 + napas * campur(0.032, 0.05, buru) - jatuhLangkah * 0.07 * jalan,
			-ayunDada * campur(0.36, 0.46, buru) * jalan + toleh * 0.28 + belok * 0.08,
			-ayunDada * 0.12 * jalan - goyang * 0.06 * diam + belok * 0.05,
		},
		leher = { angguk * 0.35, toleh * 0.3, miringKepala * 0.3 },
		kepala = { angguk, toleh * 0.72, miringKepala },
		rahang = { -rahang, 0, 0 },
		bahuN = { bahuN + napas * 0.03, lebarN, 0.03 + napas * 0.03 + kembang + putarN },
		bahuK = { bahuK + napas * 0.03, lebarK, -0.03 - napas * 0.03 - kembang - putarN },
		sikuN = { sikuN, silangN, tekukN },
		sikuK = { sikuK, silangK, tekukK },
		tanganN = { tanganN, 0, 0.05 },
		tanganK = { tanganK, 0, -0.05 },
		jariN = { genggamN, 0, 0 },
		jariK = { genggamK, 0, 0 },
		jariUjungN = { genggamN * 0.9 + 0.1, 0, 0 },
		jariUjungK = { genggamK * 0.9 + 0.1, 0, 0 },
		-- Lutut mendorong kain dari dalam; bagian belakang tertinggal.
		rokD = {
			jatuhKain - condong * 0.35 + (0.05 + math.abs(ayun) * 0.17) * jalan - 0.10 * buru,
			0,
			ayun * 0.10 * jalan,
		},
		rokB = { jatuhKain - condong * 0.35 - (0.05 + math.abs(ayun) * 0.05) * jalan - 0.38 * buru, 0, geleng * 0.5 },
		rokN = { jatuhKain - condong * 0.35 + ayun * 0.22 * jalan - 0.18 * buru, 0, 0.03 * jalan + geleng * 0.5 },
		rokK = { jatuhKain - condong * 0.35 - ayun * 0.22 * jalan - 0.18 * buru, 0, -0.03 * jalan + geleng * 0.5 },
		rokD2 = { -0.06 * jalan + math.abs(ayun) * 0.10 * jalan - 0.12 * buru, 0, ayun * 0.12 * jalan },
		rokB2 = { -0.05 * jalan - 0.30 * buru + kibas, 0, geleng },
		rokN2 = { ayun * 0.14 * jalan - 0.18 * buru, 0, geleng },
		rokK2 = { -ayun * 0.14 * jalan - 0.18 * buru, 0, geleng },
		rambutB = { math.min(-tunduk * 0.5 + tertiup + kibas, 0.04), 0, geleng - miringKepala * 0.55 },
		rambutB2 = { math.min(-tunduk * 0.25 + tertiup * 1.1 + kibas, 0.06), 0, geleng * 1.4 - miringKepala * 0.3 },
		rambutN = { -tunduk * 0.75 + tertiup * 0.5 + kibas, 0, geleng - miringKepala * 0.6 },
		rambutN2 = { -tunduk * 0.3 + tertiup * 0.9 + kibas * 1.4, 0, geleng * 1.5 - miringKepala * 0.35 },
		rambutK = { -tunduk * 0.75 + tertiup * 0.5 - kibas, 0, geleng - miringKepala * 0.6 },
		rambutK2 = { -tunduk * 0.3 + tertiup * 0.9 - kibas * 1.4, 0, geleng * 1.5 - miringKepala * 0.35 },
	}
	local irama = m.irama or t * 1.8
	if self.gaya.joget > 0.001 then
		timpa(hasil, sikapJoget(irama), self.gaya.joget)
	end
	if self.gaya.bingung > 0.001 then
		timpa(hasil, sikapBingung(irama), self.gaya.bingung)
	end
	return hasil
end

function Gerak.langkah(self: Gerak, dt: number, m: Masukan): Pose
	local s = m.state or ""
	if s ~= self.state then
		self.state, self.sejak = s, 0
		if s == "kejar" then
			-- Sebelum melesat seluruh badannya tersentak.
			hentak(self, "kepala", "z", -3.4)
			hentak(self, "dada", "x", 1.6)
			hentak(self, "bahuN", "x", 2.4)
			hentak(self, "bahuK", "x", 2.0)
		end
	end
	local sisa = math.clamp(dt, 0, MAKS_DT)
	-- Langkah kecil tetap: rasanya sama di 30 dan 120 fps.
	local n = math.max(1, math.floor(sisa / TIK + 0.5))
	for _ = 1, n do
		self.waktu += TIK
		self.sejak += TIK
		self.laju += (m.laju - self.laju) * (1 - math.exp(-TIK * 7))
		local ingin = if s == "kejar" then 1 else math.clamp((self.laju - 9) / 8, 0, 1)
		self.buru += (ingin - self.buru) * (1 - math.exp(-TIK * 5))
		-- Panjang siklus mengikuti laju, jadi kainnya melangkah secepat badannya bergeser.
		self.fase += self.laju / campur(campur(5.2, 9.5, self.buru), 4.6, math.max(self.gaya.rangkak, self.gaya.tiarap)) * TIK
		for nama, kini in self.gaya :: any do
			local tuju = if m.gaya == nama then 1 else 0
			(self.gaya :: any)[nama] = kini + (tuju - kini) * (1 - math.exp(-TIK * 4.5))
		end
		self.kejang -= TIK
		if self.kejang <= 0 then
			self.kejang = if s == "kejar" then 1.2 + self.acak() * 1.5 else 2.2 + self.acak() * 4.5
			local arah = if self.acak() < 0.7 then -1 else 1
			hentak(self, "kepala", "z", arah * (3 + self.acak() * 2.5))
			hentak(self, "leher", "y", (self.acak() - 0.5) * 4)
			hentak(self, "bahuK", "z", -1.6 * self.acak())
		end
		self.jentik -= TIK
		if self.jentik <= 0 then
			self.jentik = 0.35 + self.acak() * 1.3
			hentak(self, if self.acak() < 0.5 then "jariN" else "jariK", "x", 2 + self.acak() * 3)
		end
		for nama, tuju in sasaran(self, m) do
			local j = self.sendi[nama]
			dorong(j.x, tuju[1], j.kaku, j.redam)
			dorong(j.y, tuju[2], j.kaku, j.redam)
			dorong(j.z, tuju[3], j.kaku, j.redam)
		end
	end
	for nama, j in self.sendi do
		local p = self.pose[nama]
		p.x, p.y, p.z = j.x.nilai, j.y.nilai, j.z.nilai
	end
	local jalan = math.clamp(self.laju / 5, 0, 1)
	local sudut = self.fase * 2 * math.pi
	self.naik = math.abs(math.cos(sudut)) * campur(0.10, 0.24, self.buru) * jalan
		- math.max(0, math.sin(sudut)) ^ 2 * 0.12 * jalan * (1 - self.buru)
		+ math.sin(self.waktu * 1.4) * 0.025
	local g = self.gaya
	local rayap = math.max(g.rangkak, g.tiarap)
	self.naik *= 1 - 0.75 * math.max(rayap, g.terbang)
	local tegak = 1 - math.max(rayap, g.terbang)
	self.samping = math.sin(sudut) * campur(0.17, 0.1, self.buru) * jalan * tegak
		+ (math.sin(self.waktu * 0.62) * 0.7 + math.sin(self.waktu * 0.27 + 1.3) * 0.5) * 0.09 * (1 - jalan)
	local ketuk = (m.irama or 0) * math.pi
	self.naik += math.abs(math.sin(ketuk)) * 0.22 * g.joget
	self.samping += math.sin(ketuk) * 0.42 * g.joget
	self.maju = math.sin(2 * sudut + 0.6) * campur(0.2, 0.28, self.buru) * jalan * (1 - g.terbang)
	self.rebah = 1.2 * g.rangkak + 1.46 * g.tiarap + campur(0.16, 0.8, self.buru) * g.terbang
	self.oleng = math.sin(sudut) * 0.24 * rayap * jalan
	self.turun = 1.6 * g.rangkak + 2.5 * g.tiarap - (0.95 + 0.22 * math.sin(self.waktu * 1.7)) * g.terbang
	return self.pose
end

return Gerak
