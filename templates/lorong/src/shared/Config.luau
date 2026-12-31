--!strict
-- Semua angka dan data tempat uji ini. Modul skill tidak menyimpan angka milik game.

local Config = {}

Config.TagMonster = "Monster"
Config.Darah = "merah" -- "merah", "hitam" (rating lebih rendah), atau "mati"
Config.TerkamLayar = true -- muka hantu menerjang kamera saat tertangkap; matikan untuk versi yang lebih lembut

-- Batas ruang [x0, z0, x1, z1], sama dengan maps/map.json (dijaga tes).
Config.Ruang = {
	{ nama = "lorong", batas = { -30, -4, 30, 4 } },
	{ nama = "gudang", batas = { -20, -19, -4, -5 } },
	{ nama = "kelas", batas = { 4, 5, 20, 21 } },
	{ nama = "aula", batas = { 31, -12, 51, 12 } },
	{ nama = "serambi", batas = { 52, -12, 58, -4 } },
}

function Config.ruangDi(x: number, z: number): string
	for _, r in Config.Ruang do
		local b = r.batas
		if x >= b[1] - 0.5 and z >= b[2] - 0.5 and x <= b[3] + 0.5 and z <= b[4] + 0.5 then
			return r.nama
		end
	end
	return "luar"
end

Config.Mulai = Vector3.new(-26, 3.5, 0)
Config.Checkpoint = { aula = Vector3.new(34, 3.5, -9) } :: { [string]: Vector3 }

Config.LangkahAman = 5 -- stud dari titik hidup sebelum hantu boleh melihat pemain
Config.Peserta = { nyawa = 3, jedaHidup = 4 }
Config.Gerak = { jalan = 9, lari = 16, bunyiJalan = 6, bunyiLari = 32, tenaga = 5, pulih = 0.7 }

Config.Monster = {
	jarakLihat = 46,
	sudutLihat = 95,
	jarakRasa = 4,
	waktuSadar = 0.9,
	waktuReda = 6,
	waktuCuriga = 1.6,
	waktuIngat = 1.6,
	waktuCari = 18,
	waktuPeriksa = 1.7,
	peluangPeriksa = 0.45,
	radiusCari = 20,
	jedaPatroli = 2.2,
	jarakTangkap = 4,
	redamTembok = 0.55,
	waktuPuas = 14, -- 4 detik menunggu + 10 detik untuk menjauh
	laju = { patroli = 6.5, curiga = 0, investigasi = 10, kejar = 15, cari = 9, kembali = 8 },
}
Config.Patroli = {
	Vector3.new(19, 3, 0),
	Vector3.new(12, 3, 12),
	Vector3.new(-12, 3, -11),
	Vector3.new(-6, 3, 0),
	Vector3.new(47, 3, 0),
	Vector3.new(44, 7, 6),
}
Config.LahirMonster = Vector3.new(19, 3.5, -1)

-- depan: titik monster dan pemain berdiri; dalam: tempat badan pemain saat bersembunyi.
Config.Sembunyi = {
	lemariGudang = {
		depan = Vector3.new(-12, 3, -15),
		dalam = Vector3.new(-12, 3.3, -18.2),
		hadap = Vector3.new(0, 0, 1),
	},
	lemariKelas = { depan = Vector3.new(16, 3, 13), dalam = Vector3.new(19.2, 3.3, 13), hadap = Vector3.new(-1, 0, 0) },
	lemariLorong = { depan = Vector3.new(22, 3, 0), dalam = Vector3.new(22, 3.3, 3.2), hadap = Vector3.new(0, 0, -1) },
} :: { [string]: { depan: Vector3, dalam: Vector3, hadap: Vector3 } }

Config.Sutradara =
	{ tenang = { 14, 26 }, naik = { 10, 20 }, lega = 14, legaKejar = 18, jedaServer = 5, halusSebelumBesar = 2 }
Config.Adegan = {
	{ id = "bisik", kelas = "halus" :: "halus", jeda = 50 },
	{ id = "lampu", kelas = "halus" :: "halus", jeda = 45 },
	{ id = "jatuh", kelas = "sedang" :: "sedang", zona = { "gudang", "kelas", "aula" }, jeda = 60 },
	{ id = "sosok", kelas = "besar" :: "besar", zona = { "lorong", "aula" }, progresMin = 0.3, jeda = 90, bobot = 2 },
}
Config.TitikPenampakan = {
	Vector3.new(28, 0.3, 0),
	Vector3.new(-28, 0.3, 0),
	Vector3.new(48, 0.3, -2),
	Vector3.new(34, 0.3, -9),
}

Config.Suasana = {
	bawaan = { latar = { gemuruh = 0.6 }, kabut = 0.42 },
	luar = { latar = { jangkrik = 1, angin = 0.7 }, kabut = 0.5 },
	lorong = { latar = { dengungLampu = 1, gemuruh = 0.7 }, kabut = 0.46 },
	gudang = { latar = { gemuruh = 1, angin = 0.4 }, kabut = 0.55 },
	kelas = { latar = { dengungLampu = 0.6, angin = 0.8 }, kabut = 0.42 },
	aula = { latar = { angin = 1, gemuruh = 0.5 }, kabut = 0.5 },
	serambi = { latar = { jangkrik = 0.8 }, kabut = 0.38 },
}

return Config
