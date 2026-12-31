--!strict
--[[
	Ceritanya sebagai data: tiga babak, sepuluh ending, dan kalimat di antaranya. Tidak ada panggilan Roblox,
	jadi tests/ bisa memeriksa bahwa setiap ending ada jalannya.
]]

export type Babak = {
	kelas: string,
	selesai: string, -- benda semu di TekaTeki yang dianggap dimiliki setelah babak ini
	perlu: { string }, -- sebelum belnya boleh dibunyikan
	terbaca: string?, -- benda yang membuat denahnya terbaca; kosong = sejak awal
	buka: { string },
	beres: { string },
}
export type Akhir = { id: string, judul: string, teks: string, pilihan: boolean, rahasia: boolean?, lucu: boolean? }

local Cerita = {}

-- Satu baris per gambar di Pembuka.luau. Siapa yang salah malam itu sengaja tidak disebut: itu isi suratnya.
Cerita.pembuka = {
	{ "19 Desember 2014. Hujan memutus jembatan desa. Delapan belas murid tidak bisa pulang.", 6 },
	{ "Bu Sekar menemani mereka di kelas. Semalaman ia mengabsen, supaya tidak ada yang tertidur.", 6.5 },
	{ "Paginya, tidak satu pun dari mereka bangun.", 5 },
	{ "Dua belas tahun kemudian, tiap malam yang sama, ia masih mengabsen.", 6 },
	{ "Malam ini kamu penjaganya. Naikkan kursi mereka satu per satu, supaya mereka bisa pulang.", 6.5 },
} :: { { any } }

Cerita.babak = {
	{
		kelas = "4",
		selesai = "Babak1",
		perlu = { "BukuPiket" },
		buka = {
			"Kursi yang turun sedang diduduki. Namanya di denah dan terdaftar? Naikkan. Ia pulang.",
			"Tidak terdaftar? Jangan disentuh. Yang sudah pulang tidak pernah kembali.",
		},
		beres = {
			"Kelas 4 kosong. Sesuatu di gedung belakang ikut terbangun.",
			"Ia mendengar larimu. Lemari bisa menyembunyikanmu.",
		},
	},
	{
		kelas = "5",
		selesai = "Babak2",
		perlu = { "Babak1", "BukuAbsen" },
		terbaca = "BukuAbsen",
		buka = {
			"Kursi kelas 4 juga bisa turun lagi. Ingat, mereka sudah pulang.",
			"Denahnya luntur. Daftar murid ada di dinding belakang.",
		},
		beres = {
			"Kelas 5 kosong. Tinggal kelas 6: kelas Bu Sekar.",
			"Bu Sekar berjalan lebih cepat sekarang.",
		},
	},
	{
		kelas = "6",
		selesai = "Babak3",
		perlu = { "Babak2", "KunciKelas6" },
		terbaca = "KunciKelas6",
		buka = {
			"Ini kelas terakhir. Semua kelas bisa turun bersamaan.",
			"Satu bangku di belakang sudah turun sejak tadi. Itu bukan bagian dari hitungannya.",
		},
		beres = {
			"Delapan belas murid sudah pulang. Hujannya berhenti.",
			"Tinggal satu kursi: kursi guru di kelas 6. Atau pulang sekarang, lewat gerbang.",
		},
	},
} :: { Babak }

Cerita.kenangan = { "Foto", "Pita", "Surat" }

-- `lucu` = tidak ada yang bermain; malamnya selesai tanpa siapa pun menang.
-- `pilihan` = diambil pemain dengan sadar. Yang bukan: kekalahan, dan babaknya boleh dicoba lagi.
Cerita.akhir = {
	{
		id = "semua",
		judul = "SEMUA PULANG",
		teks = "Bu Sekar menutup buku absennya. Setelah dua belas tahun, kursinya sendiri yang naik.",
		pilihan = true,
	},
	{
		id = "subuh",
		judul = "SUBUH",
		teks = "Murid-muridnya sudah pulang. Dari jalan kamu melihat lampu kelas 6 masih menyala. Ia masih menghitung.",
		pilihan = true,
	},
	{
		id = "duduk",
		judul = "DUDUK SINI",
		teks = "Nomor sembilan belas, hadir. Besok malam penjaga baru akan melihat satu kursi lagi yang turun.",
		pilihan = true,
	},
	{
		id = "kabur",
		judul = "SATU-SATUNYA YANG PULANG",
		teks = "Seperti dua belas tahun lalu, kamu pulang sendirian. Seperti dulu juga, kamu tidak menoleh.",
		pilihan = true,
	},
	{
		id = "genset",
		judul = "LAMPUNYA MENYALA",
		teks = "Terang sekali. Lalu hangat. Lalu kamu mengantuk, sama seperti mereka.",
		pilihan = true,
	},
	{
		id = "terbakar",
		judul = "ABU",
		teks = "Sesajen itu yang membuatnya tetap di sini, dan tetap tenang. Sekarang tidak ada lagi yang mengabsen mereka.",
		pilihan = true,
		rahasia = true,
	},
	{
		id = "joget",
		judul = "JOGET SENDIRI",
		teks = "Dua belas tahun menakuti orang, baru kali ini ia yang ditinggal. Musiknya lumayan.",
		pilihan = true,
		rahasia = true,
		lucu = true,
	},
	{
		id = "denah",
		judul = "NAMAMU ADA DI DENAH",
		teks = "Tiga kali kamu mengangkat yang bukan murid. Sekarang ada bangku untukmu.",
		pilihan = false,
	},
	{
		id = "dijemput",
		judul = "DIJEMPUT",
		teks = "Bu Sekar menuntunmu kembali ke kelas. Kamu tidak ingat pernah berdiri.",
		pilihan = false,
	},
	{
		id = "bel",
		judul = "BEL TERAKHIR",
		teks = "Tidak ada bel lagi. Yang masih duduk akan menunggu setahun lagi.",
		pilihan = false,
	},
} :: { Akhir }

-- Satu baris per gambar di Penutup.luau.
Cerita.adegan = {
	semua = {
		"Delapan belas nama, dan namanya sendiri. Bu Sekar membacanya sampai habis.",
		"Kursi terakhir naik tanpa ada yang mengangkatnya.",
		"Pagi itu, untuk pertama kalinya, sekolah ini benar-benar kosong.",
	},
	subuh = {
		"Murid-muridnya sudah pulang. Kamu juga.",
		"Tinggal satu lampu yang menyala. Satu orang yang belum dijemput.",
	},
	duduk = { "Nomor sembilan belas?", "Hadir.", "Akhirnya kelasnya lengkap." },
	kabur = { "Kamu mendengar mereka memanggil. Kamu tidak menoleh.", "Mereka berdiri di gerbang sampai kamu hilang." },
	genset = {
		"Mesinnya menyala pada tarikan pertama.",
		"Semua lampu hidup. Hangat sekali.",
		"Sebentar saja. Kamu cuma mau tidur sebentar.",
	},
	terbakar = {
		"Tujuh sesajen. Dupanya menyala sendiri.",
		"KENAPAAA KAMU MEMBAKARKUUU!",
		"Ibu cuma menunggu mereka dijemput...",
		"Apinya padam. Delapan belas kursi masih turun.",
	},
	joget = {
		"Kamu tidak lari. Tidak teriak. Tidak berkedip. Bu Sekar jadi bingung.",
		"Halo? Masih ada orang di dalam?",
		"Ya sudah. Ibu joget saja.",
		"...Kamu tidak lihat apa-apa, ya.",
	},
	denah = {
		"Ada tulisan baru di denahnya.",
		"Satu bangku sudah disiapkan untukmu.",
		"Dan sudah ada yang mendudukinya.",
	},
	dijemput = { "Tangannya dingin, dan ia tidak melepaskanmu.", "Duduk yang rapi. Sebentar lagi diabsen." },
	bel = { "Bel terakhir malam ini.", "Yang belum pulang duduk lagi. Setahun lagi." },
} :: { [string]: { string } }

function Cerita.cari(id: string): Akhir
	for _, a in Cerita.akhir do
		if a.id == id then
			return a
		end
	end
	error(`ending "{id}" tidak ada`)
end

-- Kekalahan di babak 2 atau 3 mengulang babak itu saja; sisanya mulai dari awal.
function Cerita.ulangBabak(id: string, babak: number): boolean
	return not Cerita.cari(id).pilihan and babak > 1
end

function Cerita.siap(babak: number, milik: { [string]: boolean }): boolean
	for _, id in Cerita.babak[babak].perlu do
		if not milik[id] then
			return false
		end
	end
	return true
end

function Cerita.terbaca(milik: { [string]: boolean }): { [string]: boolean }
	local hasil: { [string]: boolean } = {}
	for _, b in Cerita.babak do
		hasil[b.kelas] = b.terbaca == nil or milik[b.terbaca] == true
	end
	return hasil
end

type Dasar = {
	muridPerKelas: number,
	datang: { number },
	titipan: { number },
	mulaiMeniru: number,
	detikPerBel: number,
	detikKalauBeres: number,
	salahMaksimum: number,
	gaibPerKelas: number?,
}

-- Aturan satu babak untuk 1 sampai 4 pemain.
function Cerita.aturan(
	dasar: Dasar,
	titipan: { { number } },
	jumlah: { { detikPerBel: number, titipan: number } },
	babak: number,
	pemain: number
): Dasar
	local j = jumlah[math.clamp(pemain, 1, #jumlah)]
	local hasil = table.clone(dasar)
	hasil.detikPerBel = j.detikPerBel
	hasil.titipan = {}
	for i, n in titipan[babak] do
		-- Bel pertama tidak pernah dibuat lebih sulit.
		hasil.titipan[i] = if i == 1 then n else n + j.titipan
	end
	if babak > 1 then
		hasil.mulaiMeniru = 1 -- sudah ada yang pulang, jadi sudah ada yang bisa ditiru
	end
	return hasil
end

return Cerita
