--!strict
--[[
	Naskah trailer 59 detik untuk lorong uji. Ubah di sini saja: titik = jalur kamera, tatap = yang dilihat,
	pada = detik di dalam adegan itu. Lantai bangunan di Y 0.3, mata pemain sekitar Y 5.4.
]]

local Jalur = require("./Jalur")

local v = vector.create

local NaskahTrailer: { Jalur.Adegan } = {
	{
		nama = "jalanan",
		lama = 10,
		titik = { v(-88, 3.2, 3), v(-70, 3.8, 1.5), v(-52, 4.6, 0.6) },
		tatap = { v(-40, 6.5, 0), v(-31, 5.5, 0) },
		fov = { 52, 44 },
		goyang = 0.25,
		fokus = { jarak = 45, radius = 25, kabur = 0.12 },
		warna = { kontras = 0.04, jenuh = -0.25, terang = 0.05 },
		kejadian = {
			{ pada = 0, jenis = "ruang", nama = "luar" },
			{ pada = 0, jenis = "gelap", nyala = false, lama = 2.5 },
		},
	},
	{
		nama = "masuk",
		lama = 8,
		titik = { v(-46, 4.8, 0.3), v(-36, 5.2, 0), v(-27, 5.4, 0) },
		tatap = { v(-31, 5.2, 0), v(0, 5, 0) },
		fov = { 56, 62 },
		goyang = 0.4,
		kejadian = {
			{ pada = 1, jenis = "pintu", id = "depan", lama = 3 },
			{ pada = 5.6, jenis = "redam", nyala = true },
			{ pada = 5.6, jenis = "ruang", nama = "lorong" },
		},
	},
	{
		nama = "lorong",
		lama = 11,
		titik = { v(-27, 5.4, 0), v(-14, 5.4, 0.5), v(-2, 5.4, -0.3), v(4, 5.4, 0) },
		tatap = { v(10, 5, 0), v(30, 5, 0) },
		fov = { 62, 58 },
		goyang = 0.9,
		fokus = { jarak = 18, radius = 14, kabur = 0.2 },
		kejadian = { { pada = 3.4, jenis = "padam", lama = 0.5 }, { pada = 8, jenis = "padam", lama = 0.9 } },
	},
	{
		nama = "gangguan",
		lama = 9,
		titik = { v(4, 5.4, 0), v(6, 5.4, 0) },
		tatap = { v(20, 5, 1), v(22, 4, 1.5) },
		fov = { 58, 50 },
		goyang = 0.7,
		kejadian = {
			{ pada = 0, jenis = "bahaya", tingkat = 0.35 },
			{ pada = 1.6, jenis = "sosokKe", dari = v(24, 0.3, -3), ke = v(27, 0.3, 3), lama = 0.6, hilang = true },
			{
				pada = 4,
				jenis = "jatuh",
				dari = v(22, 7.8, 2.4),
				ke = v(20.5, 0.7, 0.6),
				ukuran = v(1.6, 0.8, 1.2),
				warna = "#6b5238",
			},
			{ pada = 7, jenis = "bunyi", nama = "bisik", posisi = v(3, 5.6, 0.8) },
		},
	},
	{
		nama = "penampakan",
		lama = 9,
		titik = { v(6, 5.4, 0) },
		tatap = { v(28, 5, 0) },
		fov = { 46, 40 },
		fovTegak = { 58, 52 },
		goyang = 0.5,
		warna = { kontras = 0.05, jenuh = -0.4, terang = 0.03 },
		kejadian = {
			-- Pintu aula terbuka dulu: cahaya dari belakang membuat sosok gelap terbaca sebagai siluet.
			{ pada = 0, jenis = "pintu", id = "aula", lama = 2.2 },
			{ pada = 2.6, jenis = "sosok", posisi = v(33, 0.3, 0), hadap = v(6, 0.3, 0) },
			{ pada = 2.8, jenis = "bahaya", tingkat = 0.6 },
			{ pada = 4.4, jenis = "padam", lama = 1.3 },
			{ pada = 5, jenis = "sosok", posisi = v(12.5, 0.3, 0), hadap = v(6, 0.3, 0) },
			{ pada = 5.7, jenis = "kejut", besar = true },
		},
	},
	{
		nama = "kejar",
		lama = 6,
		titik = { v(4, 5.3, 0), v(-26, 5.3, 0) },
		tatap = { v(12, 5, 0), v(-14, 5, 0) },
		fov = { 68, 76 },
		halus = false,
		goyang = 1.8,
		warna = { kontras = 0.06, jenuh = -0.45, terang = 0.03 },
		kejadian = {
			{ pada = 0, jenis = "bahaya", tingkat = 1 },
			{ pada = 0, jenis = "sosokKe", dari = v(13, 0.3, 0), ke = v(-20, 0.3, 0), lama = 6 },
			{ pada = 2.5, jenis = "padam", lama = 0.3 },
			{ pada = 5, jenis = "terkam", lama = 1 },
		},
	},
	{
		nama = "judul",
		lama = 6,
		titik = { v(-26, 5.3, 0) },
		tatap = { v(0, 5, 0) },
		fov = { 60, 60 },
		kejadian = {
			{ pada = 0, jenis = "gelap", nyala = true, lama = 0 },
			{ pada = 0, jenis = "sosokHilang" },
			{ pada = 0, jenis = "bahaya", tingkat = 0 },
			{ pada = 0, jenis = "kejut", besar = false },
			{ pada = 1.2, jenis = "judul" },
		},
	},
}

return NaskahTrailer
