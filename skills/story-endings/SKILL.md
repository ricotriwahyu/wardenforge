---
name: story-endings
description: cerita dengan banyak ending yang berbeda adegannya, termasuk ending rahasia dan ending lucu
---
# story-endings

Cerita ditulis sebagai data, tiap ending punya adegan sendiri, dan tiap ending bisa dicapai dari permainan biasa.
Contoh jalan: `projects/kursi-turun-lengkap/src/shared/Cerita.luau`, `src/client/Sinema.luau` (mesin adegan), `src/client/Penutup.luau` (sepuluh ending).

## Urutan kerja
1. Tulis satu kejadian lampau yang menjelaskan SEMUA aturan main. Kalau sebuah aturan tidak punya alasan di cerita, ganti salah satunya.
2. Bagi malamnya jadi babak. Tiap babak membuka satu ruangan, satu potong cerita, dan satu pilihan.
3. Ending dibedakan oleh yang DILAKUKAN pemain, bukan pilihan dialog: pulang cepat, menyalakan genset, duduk di bangku sendiri.
4. Satu kalimat per ending di layar judul. Kalimat itu harus membuat orang ingin tahu ending lain.

| Jenis | Syarat | Catatan |
| --- | --- | --- |
| baik | menuntut benda yang DITAWARKAN sepanjang jalan | jangan disembunyikan |
| buruk karena pilihan | selalu tersedia, bahkan di menit pertama | ending tercepat mengajari bahwa ending itu banyak |
| kalah | salah menebak, waktu habis | ulangi babaknya saja, bukan dari awal |
| rahasia | mengumpulkan barang yang tersebar, lalu satu tindakan | tampilkan "???" di daftar ending |
| lucu | tidak melakukan apa pun | lihat skill `idle-ending` |

## Adegan
```lua
Sinema.main({
	{ dari = Vector3.new(-5, 6, 70), ke = Vector3.new(-5, 5, 55), lihat = Vector3.new(-5, 6, 4), teks = "...", lama = 4 },
}, { judul = "ABSEN TERAKHIR" }) -- true kalau dilewati
```
- Tiap ending punya warna, bunyi, dan irama sendiri: damai hangat, bersalah biru dingin, marah merah bergetar. Kalau dua ending
  terlihat sama tanpa teksnya, yang satu belum selesai.
- Semua di klien; server hanya memberi tahu id ending dan memberi waktu tetap (`jedaAkhir`).
- Selalu bisa dilewati. Matikan `ProximityPromptService` selama adegan, atau prompt panel listrik muncul di tengah film.

## Yang pernah salah
- Adegan menggerakkan kursi di klien, lalu "mengembalikannya" ke pose sebelum adegan, padahal server sudah menyiapkan ronde baru:
  semua kursi terlihat turun di ronde berikutnya. Jangan simpan pose lama. Server menulis keadaan sebagai atribut, klien menyamakan
  diri dengan atribut itu di akhir adegan dan di awal ronde.
- Layar hitam penutup harus punya satu pemilik. Dua modul yang sama-sama memudarkan hitam saling meninggalkan layar gelap.

- Tokoh yang duduk memakai model berdiri, dan letaknya diambil dari kursi yang masih terbalik di meja: badannya menembus
  meja. Buat model duduk tersendiri dan hitung letaknya dari pose AKHIR kursinya.
- Api tidak terlihat di gambar yang terang dan pucat. Gelapkan dan jenuhkan gambarnya, tipiskan kabutnya, baru besarkan apinya.
- Kabut permainan ikut ke adegan: tokoh yang difilmkan dari jauh tinggal siluet. Beri adegan tebal kabutnya sendiri.

## Checklist uji
- [ ] Bot atau orang mencapai TIAP ending lewat permainan biasa (skill `playtest-bot`).
- [ ] Rekam tiap adegan, lihat tanpa membaca teksnya: masih bisa ditebak endingnya.
- [ ] Sesudah tiap ending, ronde baru bersih: kursi, pintu, lampu, dan prompt kembali.
- [ ] Dilewati di detik pertama dan di detik terakhir: tidak ada kamera yang tertinggal.
- [ ] Tidak ada tokoh yang menembus meja, kursi, atau tembok di bingkai pertama DAN terakhir.
