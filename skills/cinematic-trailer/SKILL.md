---
name: cinematic-trailer
description: membuat trailer promosi 45-60 detik di Studio dengan map dan monster asli game, sekali klik, 16:9 dan 9:16
needs: sfx-vfx
---
# cinematic-trailer

Trailer 45–60 detik dari game yang sebenarnya, satu kali klik, urutannya selalu sama, untuk 16:9 dan 9:16.

## Pakai
1. Di Studio, isi atribut Workspace `Trailer` = `16:9` (YouTube) atau `9:16` (TikTok, Reels, Shorts).
2. Tekan Play. Tidak ada ronde dan tidak ada karakter; trailer mulai sendiri setelah dunia termuat.
3. Rekam: lihat "Merekam jadi video". Yang diserahkan ke pemilik game adalah berkas videonya, bukan foto adegan.
4. Hapus atributnya untuk bermain normal.

## Merekam jadi video
Perekam Studio (`video_capture`) ikut merekam suara tetapi berhenti di 30 detik, jadi trailer direkam dua kali lalu disambung
di batas adegan. Urutannya selalu sama, jadi sambungannya tidak terlihat.
1. Jendela Studio terbuka penuh dan di depan. Kalau tertutup, gambar bisa membeku sementara suara jalan terus.
2. Simulator perangkat: `hd_1080` untuk 16:9; perangkat sendiri 1080x1920 untuk 9:16.
3. Atribut `TrailerTahan` = true (layar hitam menunggu), lalu Play. Dari Client kunci `QualityLevel` ke Level21, tunggu 10 detik.
4. Babak 1: mulai rekam, hapus `TrailerTahan`, berhenti sedikit setelah batas adegan (baca `TrailerDetik`).
5. Babak 2: Play ulang, hapus `TrailerTahan`, mulai rekam 1,5 detik sebelum batas adegan, berhenti saat `TrailerSelesai`.
6. Sambung dengan ffmpeg tepat di potongan adegan. Lewati beberapa bingkai pertama: tulisan di papan baru muncul satu bingkai kemudian.
7. Kembalikan simulator dan kualitas grafis, hapus perangkat buatan sendiri.

## Lapisan horor dan dubbing
Setelah videonya jadi, dua alat di `alat/` (perlu ffmpeg, python, numpy, Pillow). Salin ke folder proyek bersama berkas suaranya,
lalu ubah daftar detik di atas tiap berkas; angka bawaannya milik trailer contoh.
1. `efek.py masuk.mp4 efek.mp4 [skala]`: gangguan sinyal, wajah yang menyelip, denyut merah, dengung, bisikan terbalik, detak
   jantung, dentuman. Perlu `wajah.png` (satu bingkai wajah monster tanpa darah layar) dan satu suara monster. Coba skala 0.4 dulu.
2. `gabung.py efek.mp4 akhir.mp4`: menaruh tiap kalimat di detiknya; musik turun hanya selama ada yang bicara.
- Naskah dubbing: satu berkas per tokoh, kalimat dipisah `[long pause]`, tag Eleven v3 seperti `[whispers]`. Beri batas detik tiap kalimat.
- Sunyi dulu, baru kejutan. Wajah menyelip paling lama 0,15 detik, atau samar di dalam gelap; kilatan di bawah tiga per detik.
- Gangguan sinyal hanya di awal kejutan. Kalau sepanjang kejutan, wajahnya malah tertutup.

## Mengedit
Semua ada di `shared/NaskahTrailer.luau`. Satu adegan:
```lua
{
	nama = "lorong", lama = 11,
	titik = { v(-26, 5.4, 0), v(-4, 5.4, 0) }, -- jalur kamera, dilewati halus
	tatap = { v(0, 5, 0), v(30, 4.6, 0) }, -- yang dilihat kamera
	fov = { 62, 50 }, fovTegak = { 74, 62 }, -- awal, akhir; fovTegak untuk 9:16
	goyang = 0.4, -- 0 di rel, 1 dipegang sambil lari
	kejadian = { { pada = 3.4, jenis = "padam", lama = 1.2 } }, -- pada = detik di dalam adegan ini
}
```
Jenis bawaan: `ruang gelap pintu redam padam bahaya sosok sosokKe sosokHilang jatuh bunyi kejut judul`. Jenis milik game
sendiri (misalnya `terkam`) dikirim lewat parameter keempat `Trailer.putar`.
`Jalur.periksa` menolak total di luar 45–60 detik, jenis yang salah ketik, dan kejadian di luar adegannya.

## Dari game yang sudah punya adegan sendiri
Kalau gamenya sudah punya mesin adegan (pembuka, ending), jangan buat dunia kedua. Contoh jalan: `projects/kursi-turun-lengkap`.
1. `src/client/Trailer.luau`: tiga bagian di bawah 23 detik, tiap gambar memakai mesin adegan game dan hantu aslinya. Potongan
   langsung antargambar, kalimat di pita hitam bawah.
2. Rekam tiap bagian sekali, simpan sebagai `trailer/mentah/lebar1..3.mp4` dan `tegak1..3.mp4`.
3. `trailer/susun.py` memotong dan menyambung; hitam 0,7 detik tanpa suara sebelum terkaman. Lalu `trailer/efek.py`.
- Nama akun yang merekam jangan tampil di video umum: ganti di adegannya, bukan disensor sesudahnya.
- Layar tegak: papan tulis dan benda lebar perlu kamera mundur, dan hurufnya kira-kira 1,7 kali lebih besar.
- Benda di tangan (senter) disembunyikan saat terkaman; ia menembus badan hantu.

## Bentuk yang terbukti
Tempat (10) → masuk (8) → sunyi (11) → ada yang salah (9) → terlihat (9) → dikejar (6) → judul (6).
Tiga detik pertama menentukan orang lanjut atau tidak: mulai dari gambar yang bertanya, bukan logo. Monster utuh hanya sekali.
Jangan menampilkan yang tidak ada di game; iklan Roblox menolaknya, pemain juga.

## Checklist uji
- [ ] Putar dua kali: teks atribut `TrailerCatatan` persis sama.
- [ ] Putar 9:16: wajah dan judul tidak terpotong.
- [ ] Panjang gambar dan suara tiap rekaman sama (`ffprobe`). Kalau gambar lebih pendek, rekamannya macet: ulangi.
- [ ] Tulisan yang harus dibaca muat utuh di 9:16 sampai akhir gerakan kamera.
- [ ] Dialog terdengar di atas musik: transkripsikan hasil akhirnya, semua kalimat harus terbaca.
- [ ] Tidak ada kamera menembus tembok, part yang belum termuat, atau GUI game yang ikut tampil.
- [ ] Konsol bersih. Hapus atribut `Trailer`, game jalan normal.
