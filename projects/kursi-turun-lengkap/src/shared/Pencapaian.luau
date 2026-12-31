--!strict
--[[
	Pencapaian yang tidak serius. `id` disimpan selamanya: jangan diganti namanya.
	Yang `dariKlien` hanya terlihat di layar pemain itu, jadi kliennya yang melapor (tidak ada hadiahnya).
]]

export type Pencapaian = { id: string, judul: string, isi: string, dariKlien: boolean? }

local Pencapaian = {}

Pencapaian.daftar = {
	{ id = "satpam", judul = "Satpam Hari Pertama", isi = "Gaji belum turun. Kursinya sudah." },
	{ id = "kaget", judul = "Kaget, Ya?", isi = "Tadi katanya tidak takut." },
	{ id = "kaget5", judul = "Jantung Cadangan", isi = "Tertangkap lima kali. Masih mau lanjut?" },
	{ id = "arwah", judul = "Naik Pangkat", isi = "Dari satpam menjadi arwah penasaran." },
	{ id = "kabur", judul = "Juara Lari Sekecamatan", isi = "Lolos dari kejarannya. Medali menyusul." },
	{ id = "ditarik", judul = "Kalah Tarik Tambang", isi = "Lawanmu latihan dua belas tahun." },
	{ id = "sesak", judul = "Paru-Paru Ekonomis", isi = "Kehabisan napas padahal cuma duduk." },
	{ id = "lemari", judul = "Penghuni Lemari", isi = "Sepuluh kali sembunyi. Sekalian bayar kos." },
	{ id = "salah", judul = "Salah Absen", isi = "Yang duduk di situ bukan murid." },
	{ id = "berjelaga", judul = "Kan Sudah Dibilang", isi = "Kursinya hangus. Tetap dinaikkan." },
	{ id = "ranking", judul = "Ranking Satu", isi = "Satu babak penuh tanpa salah absen." },
	{ id = "senter", judul = "Lupa Beli Baterai", isi = "Senternya padam. Kamu juga hampir." },
	{ id = "teknisi", judul = "Teknisi Dadakan", isi = "Sepuluh kali menyalakan lampu orang." },
	{ id = "tuyul", judul = "Dompetku Mana?", isi = "Ada yang kecil, botak, dan buru-buru.", dariKlien = true },
	{ id = "pocong", judul = "Lompat Jauh Gagal", isi = "Ia tersandung kainnya sendiri.", dariKlien = true },
	{ id = "intip", judul = "Ketahuan Mengintip", isi = "Entah siapa yang lebih kaget.", dariKlien = true },
	{ id = "pisang", judul = "Penunggu Kebun Pisang", isi = "Didekati malah pergi. Seperti mantan.", dariKlien = true },
	{ id = "pesawat", judul = "Terbang Tanpa SIM", isi = "Ia tidak menengok kanan kiri dulu.", dariKlien = true },
	{ id = "ramai", judul = "Ronda Berjamaah", isi = "Berempat. Tetap saja ditinggal lari." },
	{ id = "veteran", judul = "Satpam Veteran", isi = "Menyelesaikan malam di mode Susah." },
	{ id = "bangkit", judul = "Orang Dalam", isi = "Dihidupkan lagi lewat jalur khusus." },
	{ id = "penyiar", judul = "Penyiar Tengah Malam", isi = "Lagu pilihanmu ditujukan untuk yang di belakangmu." },
	{ id = "wtf", judul = "Wtf Bro?", isi = "Kamu bengong. Hantunya bingung, lalu joget." },
	{ id = "lengkap", judul = "Hafal Jalan Pulang", isi = "Semua ending. Bu Sekar kehabisan ide." },
} :: { Pencapaian }

function Pencapaian.cari(id: string): Pencapaian?
	for _, p in Pencapaian.daftar do
		if p.id == id then
			return p
		end
	end
	return nil
end

return Pencapaian
