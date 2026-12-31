--!strict
-- Kalimat yang dibaca pemain, terpisah dari logika supaya mudah disunting/diterjemahkan.

local Teks = {}

Teks.hasil = {
	aman = "%s membalas. Lampunya masih menyala.",
	terusir = "Suara itu berhenti di tengah ketukan.",
	terjebak = "Yang menjawab bukan warga. Lampu %s padam.",
	terlambat = "%s menunggu jawaban terlalu lama, lalu keluar mencari.",
	diam = "Kentongan itu berhenti sendiri. Ada langkah yang mulai ikut langkahmu.",
	alarmPalsu = "Titir untuk %s? Itu warga asli. Kampung mulai ragu padamu.",
	alarmPalsuPadam = "%s tidak percaya lagi. Pintunya terbuka, lampunya mati.",
	salahGardu = "Terlalu jauh. Jawab dari gardu terdekat dengan rumahnya.",
	salahKetuk = "Bukan itu. Dan sekarang sudah ada yang mendengarnya.",
}

Teks.tertangkap = "Kamu menyusul dirimu sendiri."
Teks.menang = "Adzan subuh. %d dari %d rumah masih menyala."
Teks.kalah = "Kampung ini sudah gelap. Tapi kentongannya masih ada yang memukul."
Teks.persiapan = "Baca papan sandi di pos ronda sebelum jam sepuluh."
Teks.bawaan = "Ronda dimulai. Dengarkan dari rumah mana kentongan dipukul."

Teks.aturan = {
	"Warga memukul sandi JAM INI. Balas sama persis dari gardu terdekat dengan rumahnya.",
	"Sandi yang sudah lewat? Itu bukan warga.",
	"TITIR: pukul 7 kali cepat.",
	"Jangan berdiri lama di satu tempat.",
}

return Teks
