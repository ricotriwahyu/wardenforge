--!strict
-- Semua angka penyetelan game ada di sini. Logika tidak menyimpan angka sendiri.

local Config = {}

Config.Malam = {
	jam = { "22.00", "23.00", "00.00", "01.00", "02.00", "03.00" },
	detikPerJam = 76,
	persiapan = 20,
	jedaAkhir = 14,
	-- Detik dalam jam saat panggilan mulai. Jam pertama hanya satu: pemain masih belajar.
	jadwalPertama = { 12 },
	jadwal = { 7, 42 },
	batasJawab = 31,
	rumahHilangKalah = 3,
	-- Titir ke warga asli: sekali diperingatkan, berikutnya warga berhenti percaya.
	alarmPalsuDitoleransi = 1,
	-- Ancaman minimum per jam: malam tetap menekan walau pemain sempurna.
	ancamanMinimum = { 0, 0, 1, 1, 2, 2 },
	ancamanMaksimum = 4,
	jamMulaiRumahKosong = 4,
	peluangRumahKosong = 0.4,
	jamMulaiMelenceng = 5,
	peluangMelenceng = 0.4,
	peluangPeniru = 0.5,
}

Config.Irama = {
	-- Jeda <= ini masih satu kelompok ketukan.
	jedaKelompok = 0.5,
	-- Diam selama ini = pesan selesai.
	jedaSelesai = 1.5,
	titir = 7,
	-- Batas bawah wajar antar ketukan dari satu pemain (penangkal makro).
	jedaMinimum = 0.07,
	maksimumKetukan = 24,
}

Config.Panggilan = {
	ulang = 3,
	jedaUlang = 4.2,
	jedaDalam = 0.27,
	jedaAntar = 0.85,
}

Config.Peniru = {
	-- Peniru menapaki jejak pemain sekian detik di belakangnya, per tingkat ancaman.
	jarakWaktu = { 18, 12, 8, 5.5 },
	-- Seberapa cepat ia mengejar selisih waktu saat ancaman naik.
	lajuKejar = 0.6,
	radiusTangkap = 3.2,
	-- Ia hanya muncul di titik yang cukup jauh, tidak pernah tiba-tiba di punggung.
	jarakMuncul = 26,
	jedaSetelahUsir = 14,
	jedaSetelahTangkap = 10,
	kirimPerDetik = 12,
}

Config.Gardu = {
	jarakKetuk = 9,
	-- Toleransi server untuk selisih posisi akibat latensi.
	jarakMaksimumServer = 14,
}

return Config
