---
name: judge
description: menilai hasil dengan bukti lalu memperbaikinya sampai layak
---
# Menilai dan memperbaiki

Nilai sebagai orang luar yang tidak ikut membuat. Setiap nilai butuh bukti: angka, tangkapan layar, atau kutipan
konsol. Tanpa bukti, tulis "belum diuji". Jangan memberi skor dari perkiraan.

Tangkapan layar Roblox Studio MCP tidak merekam ProximityPrompt. Kalau promptnya tidak terlihat di gambar, periksa
`PlayerGui.ProximityPrompts` sebelum menyebutnya rusak.

## Langkah
1. `quality_report`. Semua `blockers` diperbaiki dulu, lalu peringatan `map look`.
   Lihat semua foto `map_photo`. Ada gambar acuan? Nilai per ciri: ada, kurang, salah.
2. Saat playtest berjalan, panggil `studio_text` dengan mode Client, di ukuran desktop DAN ponsel (skill
   `rbx-device-simulator-lua`). Panggil saat teks sementara (kartu, pesan) sedang tampil: yang tersembunyi tidak diukur. Kerjakan daftar `notMeasured` dengan Roblox Studio MCP: playtest satu ronde penuh, baca konsol, ambil tangkapan
   layar setinggi mata pemain di 5 titik berbeda termasuk titik paling gelap.
3. Isi tabel di bawah.
4. Ambil SATU baris terlemah, perbaiki, ukur lagi. Ulangi sampai tidak ada yang "gagal".

| Aspek | Lulus kalau | Gagal kalau |
|---|---|---|
| Aturan inti | bisa dijelaskan satu kalimat dan terasa dalam menit pertama | pemain baru tidak tahu harus apa |
| Keadilan | tes simulasi lolos, tiap kekalahan punya sebab yang terlihat | kalah karena acak atau info tak pernah diberikan |
| Kebaruan | ada aturan yang tak bisa ditebak dari genrenya | ganti temanya dan gamenya jadi game lain yang sudah ada |
| Map | 0 temuan audit, semua tempat penting terjangkau | ada kedipan, celah, atau tempat kosong tanpa guna |
| Isi ruangan | `map_build` menjawab `ready: true` dan tiap foto bercerita tanpa dijelaskan | tembok polos, ruangan kosong, benda sama di semua ruangan |
| Tulisan | `studio_text` mode Client melaporkan 0 di layar ponsel dan desktop | ada teks keluar papan, terpotong, atau menimpa teks lain |
| Tampilan | bentuk ruang terbaca di titik tergelap | hitam rata, atau terang merata tanpa fokus |
| Suara | arah dan jarak terdengar jelas, ada lapisan suasana | senyap total atau semua sama keras |
| Keamanan | server memeriksa setiap masukan klien | klien bisa memilih hasilnya sendiri |
| Kestabilan | satu ronde penuh tanpa error konsol, dan ronde kedua juga | error, atau sisa ronde lama terbawa |
| Ponsel | tombol sentuh ada, teks terbaca, jumlah part wajar | hanya bisa dimainkan dengan keyboard |

## Laporan
Pisahkan yang TERUKUR (angka alat), yang DILIHAT (pendapatmu dari foto), dan yang BELUM DIUJI. Jangan mencampurnya dalam satu kalimat. Kalau sesuatu tidak bisa diukur dari sini
(rasa takut, keseruan, suara di telinga manusia), katakan terus terang dan minta pemilik mencobanya.
