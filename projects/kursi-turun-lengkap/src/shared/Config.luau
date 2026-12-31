--!strict
-- Semua angka penyetelan game ada di sini. Logika tidak menyimpan angka sendiri.

local Config = {}

Config.TagMonster = "Monster"
-- Yang tertinggal di layar saat diterkam: "lembut" (tepi memerah dan berdenyut), "merah", "hitam", atau "mati".
-- Tetap "lembut": gambar darah pernah membuat akun pemiliknya kena moderasi Roblox.
Config.Darah = "lembut"
Config.TerkamLayar = true

-- Bangku kosong milik pemain di kelas 6. Sudah turun sebelum siapa pun masuk.
Config.kursiku = "6-3-4"

Config.Malam = {
	muridPerKelas = 6,
	-- Nama di denah yang tidak pernah terdaftar. Kursinya hanya pernah diduduki yang bukan murid.
	gaibPerKelas = 2,
	-- Murid yang muncul tiap bel. Jumlahnya harus sama dengan muridPerKelas.
	datang = { 2, 2, 2 },
	titipan = { 0, 1, 1 },
	-- Mulai bel ini, salah satu titipan duduk di kursi murid yang sudah pulang.
	mulaiMeniru = 2,
	detikPerBel = 55,
	-- Kalau semua yang datang sudah pulang, bel berikutnya dipercepat.
	detikKalauBeres = 8,
	salahMaksimum = 3,
}
-- Titipan tiap bel per babak. Babak 1 bel pertama bersih: pemain masih belajar.
Config.TitipanBabak = { { 0, 1, 1 }, { 1, 1, 2 }, { 1, 2, 2 } }

-- Seberapa sering kursi yang diduduki titipan berjelaga, per babak. Kelas pertama mengajarkannya; sesudah itu
-- jelaganya tidak selalu ada, jadi denahnya tetap harus dibaca. Kursi murid tidak pernah berjelaga.
Config.KursiBerjelaga = { 1, 0.55, 0.35 }

-- Papan denah per babak: berapa bagian namanya luntur, dan berapa bagian nama gaib yang ditulis merah.
-- Yang luntur dan yang tidak merah selalu bisa dipastikan dari daftar murid di dinding belakang kelas.
Config.Denah = { { luntur = 0.2, merah = 1 }, { luntur = 0.4, merah = 0.6 }, { luntur = 0.55, merah = 0.35 } }

-- Penyesuaian menurut jumlah pemain, 1 sampai 4. Sendirian: waktu lebih panjang, hantu lebih pelan.
Config.Jumlah = {
	{ detikPerBel = 66, titipan = 0, kejar = 0.92, waktuSadar = 1.2 },
	{ detikPerBel = 55, titipan = 0, kejar = 1, waktuSadar = 0.9 },
	{ detikPerBel = 48, titipan = 1, kejar = 1.03, waktuSadar = 0.8 },
	{ detikPerBel = 42, titipan = 1, kejar = 1.06, waktuSadar = 0.7 },
}

Config.Ronde = {
	jedaAkhir = 30, -- adegan paling lama 19 detik, lalu layar judulnya
	-- Ending pilihan berlaku untuk semua, jadi semua yang masih hidup harus berkumpul.
	jarakKumpul = 26,
}

-- Semua pemain meninggalkan perangkatnya. Klien melapor tiap `lapor` detik tanpa masukan.
Config.Bengong = { detik = 180, tegur = 120, abaikan = 60, lapor = 10, tungguKembali = 600 }

-- Urutan tiap bel: bel berbunyi, gelap, kursi bergeser, terang.
Config.Bel = {
	sebelumGelap = 1.8,
	sebelumGeser = 0.9,
	lamaGeser = 1.8,
	sebelumTerang = 0.9,
}

-- Sesudah bel Bu Sekar memanggil satu nama (server/Logic/Absen.luau). `mulaiBel` dan `gaib` per babak.
Config.Absen = {
	jeda = 6,
	detik = 24, -- dikali `detik` milik mode
	mulaiBel = { 2, 1, 1 },
	gaib = { 0, 0.25, 0.4 }, -- peluang yang dipanggil bukan murid
	luluh = 7, -- detik ia menangis kalau dijawab, juga di tengah kejaran
	terdengar = 600, -- terlambat: ia datang dari ujung mana pun
}

Config.Kursi = {
	jarakPrompt = 6.5,
	tahan = 0.4,
	-- Toleransi server untuk selisih posisi akibat latensi.
	jarakMaksimumServer = 12,
	jedaPemain = 0.3,
}

Config.Sosok = {
	-- Hanya berdiri di titik yang jauh dari semua pemain.
	jarakMuncul = 24,
	jarakHilang = 15,
	lama = 9,
}

-- Suara tempatnya sendiri. Letak: di luar pagar, di kebun, dan di pohon; `jatuh` memakai barang di dekat pemain.
local SEMAK = {
	vector.create(-10, 1, -126),
	vector.create(28, 1, -104),
	vector.create(-46, 1, -104),
	vector.create(-88, 1, 25),
	vector.create(50, 1, -60),
	vector.create(30, 1, 30),
	vector.create(-30, 1, 26),
	vector.create(-60, 1, -8),
	vector.create(52, 1, 6),
}
Config.Gangguan = {
	aturan = { sela = { 16, 34 }, awal = 22 },
	sumber = {
		{
			id = "anjing",
			bunyi = { "anjing1", "anjing2", "lolong" },
			tempat = {
				vector.create(-135, 3, 34),
				vector.create(122, 3, 10),
				vector.create(20, 3, 76),
				vector.create(-135, 3, -60),
				vector.create(122, 3, -100),
			},
			jarak = { 45, 170 },
			jeda = 55,
			bobot = 1.4,
		},
		{
			id = "teriak",
			bunyi = { "teriakJauh" },
			tempat = { vector.create(-52, 4, -142), vector.create(4, 4, -145), vector.create(38, 4, -140) },
			jarak = { 50, 200 },
			jeda = 150,
			bobot = 0.6,
		},
		{ id = "semak", bunyi = { "semak", "semakJalan" }, tempat = SEMAK, jarak = { 9, 46 }, jeda = 24, bobot = 1.6 },
		{ id = "ranting", bunyi = { "ranting" }, tempat = SEMAK, jarak = { 9, 46 }, jeda = 45 },
		{
			id = "burung",
			bunyi = { "burungHantu" },
			tempat = {
				vector.create(24, 9, 12),
				vector.create(-86, 9, 8),
				vector.create(-34, 9, -92),
				vector.create(72, 9, 4),
			},
			jarak = { 14, 95 },
			jeda = 70,
			bobot = 0.8,
		},
		{ id = "jatuh", bunyi = { "jatuhKayu" }, jarak = { 7, 34 }, jeda = 60, bobot = 1.5 },
		-- Pintu sungguhan di dekat pemain: diketuk dari baliknya, atau membuka sendiri lalu terbanting.
		{ id = "ketuk", bunyi = { "ketuk1", "ketuk2", "ketuk3" }, jarak = { 8, 34 }, jeda = 55, bobot = 1.7 },
		{ id = "pintu", bunyi = { "pintu" }, jarak = { 9, 34 }, jeda = 70, bobot = 1.4 },
	},
}

-- Hujan mulai gerimis di awal malam dan jadi badai di babak terakhir, seperti malam kejadiannya.
Config.Cuaca = {
	deras = { 0.25, 0.65, 1 }, -- per babak
	petir = { sela = { 14, 32 }, selaTenang = { 28, 55 }, dekat = 0.5, jedaDekat = 40 },
	-- Guntur dekat menutup suara: selama ini (detik) langkahmu hanya terdengar dari sebagian jarak biasanya.
	tutupSuara = 4.5,
	sisaDengar = 0.3,
	-- Kabutnya sudah ada sejak awal (`awal`), lalu menebal mengikuti hujan: sampai penuh butuh sekitar tiga menit.
	kabut = { awal = 0.45, tebal = 0.18, laju = 1 / 180, haze = 3.6, adegan = 0.3 },
	peluangSosok = 0.35, -- hanya pada petir dekat
}

-- Voice chat: di luar jarak ini (stud) teman tidak terdengar.
Config.JangkauSuara = 60

-- Gerak dan sentuhan di klien. Tidak satu pun memengaruhi aturan main.
Config.Rasa = {
	kursiNaik = 0.42,
	kursiTurun = 0.5,
	-- Jarak antar langkah (stud) dan ayunan kepala.
	jarakLangkah = 5.6,
	ayunan = 0.075,
	-- Pegas senter: kekakuan dan redaman.
	pegas = 130,
	redam = 17,
}

-- Batas ruang [x0, z0, x1, z1], sama dengan maps/map.json (dijaga tes).
Config.Ruang = {
	{ nama = "koridor", batas = { -47, -4, 37, 4 } },
	{ nama = "penjaga", batas = { -47, -25, -38, -5 } },
	{ nama = "4", batas = { -37, -25, -13, -5 } },
	{ nama = "5", batas = { -12, -25, 12, -5 } },
	{ nama = "6", batas = { 13, -25, 37, -5 } },
	{ nama = "selasar", batas = { -47, -56, 37, -49 } },
	{ nama = "perpustakaan", batas = { -47, -79, -24, -57 } },
	{ nama = "guru", batas = { -23, -79, -6, -57 } },
	{ nama = "uks", batas = { -5, -79, 8, -57 } },
	{ nama = "gudang", batas = { 9, -79, 22, -57 } },
	{ nama = "genset", batas = { 23, -79, 37, -57 } },
	{ nama = "aula", batas = { -106, -44, -68, -16 } },
	{ nama = "panggung", batas = { -106, -56, -68, -45 } },
	{ nama = "kantin", batas = { 62, -36, 96, -10 } },
	{ nama = "dapur", batas = { 62, -50, 78, -37 } },
	{ nama = "wc", batas = { 79, -50, 96, -37 } },
	{ nama = "kebun", batas = { -62, -146, 44, -101 } },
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

Config.Mulai = Vector3.new(-5, 3.5, 33)
Config.Checkpoint = {
	penjaga = Vector3.new(-42.5, 3.5, -10),
	uks = Vector3.new(1.5, 3.5, -61),
} :: { [string]: Vector3 }

-- Halaman depan: tempat regu berkumpul sebelum malamnya dimulai. `regu`: orang per lingkaran, `hitung`: detik
-- sesudah semua siap, `tunggu`: detik server malam menunggu anggota yang masih memuat.
Config.Lobi = { mulai = Vector3.new(-5, 3.5, 94), regu = 4, hitung = 4, tunggu = 25 }
-- Diketuk lalu membuka sendiri; tidak pernah kalau ada orang sedekat `aman`.
Config.PintuUsil = { peluangBuka = 0.4, diam = { 2.5, 5 }, aman = 5 }
-- Rekaman kamera genggam lama. `butir` dan `garis` 0..1; `nyala` mematikan semuanya.
Config.KameraJadul = { nyala = true, butir = 0.2, garis = 0.16 }

export type Mode = {
	nyawa: number,
	titipan: number,
	kejar: number,
	sadar: number,
	intip: number,
	detik: number,
	baterai: number,
	gelap: number,
	berjelaga: { number },
	luntur: number,
	merah: number,
	baca: number, -- berapa kali daftar murid tiap kelas bisa dibaca, per pemain
	hafal: number, -- detik sebelum kertasnya terbakar
}
-- Dipilih regu di halaman depan. Pengali di atas angka biasa; `nyawa` dan `titipan` bukan pengali.
Config.Mode = (
	{
		mudah = {
			nyawa = 5,
			titipan = 0,
			kejar = 0.88,
			sadar = 1.4,
			intip = 1.35,
			detik = 1.25,
			baterai = 1.5,
			gelap = 0.4,
			berjelaga = { 1, 1, 1 },
			luntur = 0.5,
			merah = 3, -- selalu merah
			baca = 2,
			hafal = 14,
		},
		normal = {
			nyawa = 3,
			titipan = 0,
			kejar = 1,
			sadar = 1,
			intip = 1,
			detik = 1,
			baterai = 1,
			gelap = 1,
			berjelaga = Config.KursiBerjelaga,
			luntur = 1,
			merah = 1,
			baca = 1,
			hafal = 10,
		},
		susah = {
			nyawa = 2,
			titipan = 1,
			kejar = 1.07,
			sadar = 0.75,
			intip = 0.8,
			detik = 0.85,
			baterai = 0.75,
			gelap = 1.8,
			berjelaga = { 1, 0.25, 0.1 },
			luntur = 1.4,
			merah = 0.5,
			baca = 1,
			hafal = 6,
		},
	} :: any
) :: { [string]: Mode }
Config.UrutanMode = { "mudah", "normal", "susah" }
-- Cara Bu Sekar bergerak, bobot per state (server/Logic/Gaya.luau). Hanya rupa; lajunya sama.
Config.GayaHantu = {
	lama = { 9, 18 },
	peluang = {
		patroli = { jalan = 5, rangkak = 2, terbang = 3 },
		kejar = { jalan = 4, rangkak = 4, terbang = 3 },
		cari = { jalan = 3, tiarap = 4, rangkak = 3 },
	},
}

--[[
	Radio tua, hidup sejak awal malam. Yang baru dihidupkan (oleh pemain, atau sendiri) didatangi hantunya.
	Jadi ia ancaman kalau kamu di dekatnya, dan umpan kalau kamu sudah pergi.
]]
Config.Radio = {
	pancing = 14, -- detik ia masih tertarik
	jeda = 45, -- detik sebelum radio yang sama bisa memancingnya lagi
	keras = 48, -- stud terdengar olehnya
	tiap = 3,
	sendiri = { 80, 170 }, -- detik antar menyala sendiri
	jarakSendiri = { 8, 45 }, -- stud dari pemain
}

Config.SelisihLari = 0.6 -- hantu tidak pernah secepat pemain yang berlari, di mode dan jumlah pemain mana pun

--[[
	Produk Robux. Isi `id` dengan Developer Product dari Creator Dashboard yang harganya sama; 0 = belum dijual,
	tombolnya tidak muncul. Donasi tidak memberi keuntungan apa pun, hanya nama di papan.
]]
Config.Produk = {
	donasi = {
		{ robux = 10, id = 0 },
		{ robux = 50, id = 0 },
		{ robux = 100, id = 0 },
		{ robux = 500, id = 0 },
		{ robux = 666, id = 0 },
		{ robux = 1000, id = 0 },
	},
	nyawa = { robux = 25, id = 0 }, -- satu nyawa cadangan: untuk diri sendiri atau teman
	tungguGugur = 12, -- detik sebelum malam berakhir saat semuanya gugur, selama nyawa cadangan dijual
	papan = 90, -- detik antara pembaruan papan donatur
}

-- Sakelar tiap ruangan; aturan padamnya di server/Listrik.luau.
Config.Listrik = {
	sela = { 32, 70 },
	jarak = 42,
	jeda = 14,
	peluangHantu = 0.45,
	awalGelap = 0.45,
	terang = { "koridor", "penjaga", "4" },
	macet = 0.18,
}

Config.LangkahAman = 5 -- stud dari titik hidup sebelum hantu boleh melihat pemain
-- sekarat: detik sesudah ditarik keluar dari lemari. Tertangkap lagi sebelum reda = mati.
Config.Peserta = { nyawa = 3, jedaHidup = 4, sekarat = 60 }
Config.Gerak = { jalan = 12, lari = 18.5, bunyiJalan = 6, bunyiLari = 32 }
-- Detik, kecuali bisaLagi (0..1). Angkanya dipakai server dan tests/seimbang.spec.luau.
Config.Bekal = { tenaga = 7, pulih = 0.6, jedaPulih = 0.6, bisaLagi = 0.4, baterai = 240 }
Config.Senter = { isi = 0.6, munculLagi = 100, lemah = 20, tampakMati = 0.6 }

-- Menahan napas di lemari. `tahan` harus melewati Config.Monster.waktuCari (dijaga tes).
Config.Napas =
	{ tahan = 30, panik = 1.25, pulih = 12, bisaMasuk = 0.35, jarakPanik = 18, bunyiHabis = 26, terdengar = 0.25 }

Config.Monster = {
	jarakLihat = 42,
	sudutLihat = 95,
	jarakRasa = 4,
	waktuSadar = 0.9,
	waktuReda = 6,
	waktuCuriga = 1.6,
	waktuIngat = 1.6,
	waktuCari = 16,
	waktuPeriksa = 1.7,
	peluangPeriksa = 0.4,
	radiusCari = 20,
	jedaPatroli = 2,
	peluangMendekat = 0.45,
	jarakTangkap = 4,
	redamTembok = 0.55,
	-- Lemari melindungi: ia mengintip dulu, dan hanya menarik keluar kalau melihatmu masuk atau mendengar napasmu.
	waktuIntip = 4.5,
	waktuLepas = 5, -- diam tertawa sesudah menarikmu; itu kesempatan larimu
	peluangHafal = 0.2, -- lemari yang pernah kamu pakai lebih sering ia periksa
	waktuPuas = 14, -- 4 detik menunggu + 10 detik untuk menjauh
	laju = { patroli = 9, curiga = 0, investigasi = 11.5, kejar = 16.5, cari = 10, kembali = 10 },
}
Config.peluangNgomong = 0.75 -- saat mengintip lemari yang tidak ia yakini ada orangnya
-- Perasaannya memberi tahu pemain: menangis = matanya tertutup, terkikik = ia mencarimu, tertawa = kamu dikejar.
Config.Perasaan = {
	selaNangis = { 14, 28 },
	lamaNangis = { 7, 11 }, -- cukup untuk menyeberangi satu ruangan sambil jalan
	lihatSaatNangis = 0.25,
	selaKikik = { 2.5, 6 },
	lamaKikik = 3,
	selaTawa = { 6, 11 },
	lamaTawa = 3.6,
}
-- Satu putaran lewat semua gedung, kebun jagung, dan halaman. Titik di balik pintu terkunci dilewati sendiri.
Config.Patroli = {
	Vector3.new(24, 3, -52.5),
	Vector3.new(15.5, 3, -63),
	Vector3.new(-15.5, 3, -68),
	Vector3.new(-35, 3, -60),
	Vector3.new(-28.5, 3, -86),
	Vector3.new(-9, 3, -114),
	Vector3.new(40, 3, -90),
	Vector3.new(50, 3, -52),
	Vector3.new(56, 3, -44),
	Vector3.new(79, 3, -23),
	Vector3.new(79, 3, -3),
	Vector3.new(46, 3, 8),
	Vector3.new(20, 3, 0),
	Vector3.new(-8.5, 3, -8),
	Vector3.new(-26, 3, 0),
	Vector3.new(-56, 3, 0),
	Vector3.new(-87, 3, -8),
	Vector3.new(-87, 3, -30),
	Vector3.new(-87, 3, -49),
	Vector3.new(-87, 3, -64),
	Vector3.new(-56, 3, -52.5),
	Vector3.new(-40, 3, -52.5),
	Vector3.new(-15, 3, -40),
}
Config.LahirMonster = Vector3.new(24, 3.5, -52.5)

-- depan: titik hantu dan pemain berdiri; dalam: tempat badan pemain saat bersembunyi.
local function lemari(x: number, z: number, hadapX: number, hadapZ: number)
	local hadap = Vector3.new(hadapX, 0, hadapZ)
	return { depan = Vector3.new(x, 3, z) + hadap * 4, dalam = Vector3.new(x, 3.3, z) + hadap * 0.8, hadap = hadap }
end
-- Selain lemari. Letaknya sama dengan penanda di tools/usang.mjs. `maju`: badan dari tengah penanda ke arah hadap;
-- `tinggi`: letak badan; yang rendah membuat kakinya masuk ke lantai supaya matanya setinggi orang meringkuk.
local function sela(x: number, z: number, hadapX: number, hadapZ: number, jarak: number, maju: number, tinggi: number)
	local hadap = Vector3.new(hadapX, 0, hadapZ)
	return {
		depan = Vector3.new(x, 3, z) + hadap * jarak,
		dalam = Vector3.new(x, tinggi, z) + hadap * maju,
		hadap = hadap,
	}
end
Config.Sembunyi = {
	tiraiPanggung = sela(-97.65, -37.4, 0, 1, 4.2, -0.6, 5),
	bilikWc = sela(92.2, -39.75, -1, 0, 4.6, 0.3, 3.3),
	kolongMejaGuru = sela(-19.4, -63.5, 0, -1, 5.1, 0.3, 0.4),
	kolongRanjangUks = sela(3, -75.2, 0, 1, 6, 2, -0.75),
	jeramiKebun = sela(36, -94, 0, 1, 5, 0.7, 1.2),
	jeramiBarat = sela(-112, 8, 1, 0, 5, 0.7, 1.2),
	jeramiTimur = sela(98, -66, -1, 0, 5, 0.7, 1.2),
	lemariKelas4 = lemari(-29.4, -5, 0, -1),
	lemariKelas5 = lemari(-4.4, -5, 0, -1),
	lemariKelas6 = lemari(20.6, -5, 0, -1),
	lemariPenjaga = lemari(-47, -9, 1, 0),
	lemariPerpustakaan = lemari(-24, -76, -1, 0),
	lemariGuru = lemari(-6, -68, -1, 0),
	lemariUks = lemari(8, -65, -1, 0),
	lemariGudang = lemari(14.5, -79, 0, 1),
	lemariGenset = lemari(37, -74.5, -1, 0),
	lemariPanggung = lemari(-68, -51, -1, 0),
	lemariAula = lemari(-106, -22, 1, 0),
	lemariDapur = lemari(72, -37, 0, -1),
} :: { [string]: { depan: Vector3, dalam: Vector3, hadap: Vector3 } }

Config.Sutradara =
	{ tenang = { 16, 30 }, naik = { 10, 20 }, lega = 14, legaKejar = 18, jedaServer = 5, halusSebelumBesar = 2 }
Config.Adegan = {
	{ id = "bisik", kelas = "halus" :: "halus", jeda = 50 },
	{ id = "lampu", kelas = "halus" :: "halus", jeda = 45 },
	{ id = "jatuh", kelas = "sedang" :: "sedang", jeda = 60 },
	-- Yang lucu; lihat client/TelurPaskah.luau. Jarang, supaya tetap ditunjuk-tunjuk orang.
	{ id = "tuyul", kelas = "halus" :: "halus", jeda = 150, bobot = 1.1 },
	{ id = "intip", kelas = "sedang" :: "sedang", jeda = 110, bobot = 1.3 },
	{
		id = "pocong",
		kelas = "halus" :: "halus",
		zona = { "luar", "kebun", "aula", "selasar" },
		jeda = 210,
		bobot = 0.7,
	},
	{ id = "pesawat", kelas = "halus" :: "halus", zona = { "luar", "kebun" }, jeda = 420, bobot = 0.9 },
	{
		id = "sosok",
		kelas = "besar" :: "besar",
		zona = { "koridor", "selasar", "perpustakaan", "4", "6", "aula", "kantin", "kebun", "luar" },
		progresMin = 0.2,
		jeda = 90,
		bobot = 2,
	},
}

-- Jangkrik dan angin sudah dari sekolahnya; di sini hanya yang ditambahkan tiap ruang.
Config.Suasana = {
	bawaan = { latar = {} },
	koridor = { latar = { gemuruh = 0.5, dengungLampu = 0.6 } },
	selasar = { latar = { gemuruh = 0.9, dengungLampu = 0.5 } },
	perpustakaan = { latar = { gemuruh = 0.8, angin = 0.5 } },
	guru = { latar = { gemuruh = 0.7, dengungLampu = 0.7 } },
	uks = { latar = { gemuruh = 0.8, angin = 0.7 } },
	gudang = { latar = { gemuruh = 1 } },
	genset = { latar = { gemuruh = 1.2 } },
	aula = { latar = { gemuruh = 0.9, angin = 0.6 } },
	panggung = { latar = { gemuruh = 1.1 } },
	kantin = { latar = { gemuruh = 0.6, dengungLampu = 0.8 } },
	dapur = { latar = { gemuruh = 0.8, dengungLampu = 0.6 } },
	wc = { latar = { gemuruh = 0.7, dengungLampu = 0.9 } },
	kebun = { latar = { gemuruh = 0.7, angin = 1 } },
}

return Config
