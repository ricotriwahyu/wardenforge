--!strict
local Rancangan = require("./Rancangan")

local TekaTeki: Rancangan.Rancangan = {
	mulai = "lorong",
	pintu = {
		{ id = "depan", dari = "lorong", ke = "luar" },
		{ id = "gudang", dari = "lorong", ke = "gudang" },
		{ id = "kelas", dari = "lorong", ke = "kelas" },
		{ id = "aula", dari = "lorong", ke = "aula", butuh = { "KunciAula" } },
		{ id = "serambi", dari = "aula", ke = "serambi", butuh = { "KunciSerambi" } },
	},
	benda = {
		{ id = "KunciAula", ruang = "kelas", nama = "Kunci aula" },
		{ id = "KunciSerambi", ruang = "aula", nama = "Kunci serambi" },
		{
			id = "Foto",
			ruang = "gudang",
			nama = "Foto kelas",
			petunjuk = "Dua belas anak. Yang ketiga belas berdiri di belakang, terlalu tinggi.",
		},
	},
	tujuan = {
		{ id = "aula", teks = "Cari kunci aula di ruang kelas", selesai = { "KunciAula" } },
		{ id = "serambi", teks = "Ambil kunci serambi di atas panggung", selesai = { "KunciSerambi" } },
	},
	akhir = {
		{
			id = "bawa",
			ruang = "serambi",
			judul = "KAMU MEMBAWANYA",
			teks = "Fotonya kosong sekarang.",
			butuh = { "Foto" },
		},
		{
			id = "kabur",
			ruang = "serambi",
			judul = "KAMU LOLOS",
			teks = "Tapi ada yang tertinggal di gudang.",
			tanpa = { "Foto" },
		},
	},
}

return TekaTeki
