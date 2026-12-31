# Resep game: dari keluhan ke nilai awal

Disadur dari Gamedev. **Diuji di sumber** berarti pembuatnya membangun dan melihat adegannya di Godot 4.8 Forward+ atau Unity 6000.6 HDRP, dalam meter; Make It Matter belum menjalankannya ulang. **Titik awal** berarti belum disetel di sana: ayunan dan lompatan belum diuji, dan untuk ruang tetap bake-nya berjalan tetapi nilainya tidak disetel dengan mata. Beri tahu pengguna bila sebuah nilai adalah titik awal. Pengaturan piksel tidak berlabel di sumbernya. Pasang nilainya, ambil gambar dari kamera tetap, ubah satu per satu. Jika adegannya sudah punya suasana, pinjam rasionya, bukan warnanya. Cocokkan nama properti dengan versi terpasang. Isi: luar ruang, berkas matahari, ruang tetap, ruang berubah, prop, danau, hutan, bayangan HDRP, isi ulang, ayunan, lompatan, piksel, senja 2D.

## Luar ruang yang datar (Godot, diuji di sumber)

| Pengaturan | Nilai |
|---|---|
| Pitch, warna, energi matahari | -28 sampai -36°, (1.0, 0.86, 0.62), 2.3 |
| Langit, ambient | HDRI 0.9; kontribusi langit 0.85, energi 1.15 |
| Tone map | ACES, exposure 0.92 |
| SSAO, SSIL, glow | 2.5, hidup, 0.35 |
| Kabut kedalaman | 0.007 di hutan, 0.004 di atas air, sky affect 0.15 |
| Kabut volumetrik | 0.009 di hutan, 0.004 di atas air, anisotropy 0.4 |
| Kontras, saturasi | 1.06, 1.08 |

Terlalu abu-abu: belah dua kedua kabut sebelum menyentuh kontras. Masih datar: datangkan matahari dari samping pandangan utama.

## Matahari pagi rendah dengan berkas cahaya (diuji di sumber)

| Pengaturan | Godot 4 | Unity HDRP |
|---|---|---|
| Tinggi matahari, ukuran sudut | 11°, 0.55 | sama |
| Warna, kekuatan | (1.0, 0.86, 0.68), 3.0 | warna sama, 9.4 lux, exposure tetap -1.25 |
| Energi matahari di kabut | 2.6 | volumetric dimmer 2.6 |
| Kabut | density 0.0026, length 90 | mean free path 330, base 6, max height 60, depth 100 |
| Anisotropy | 0.55 | 0.55 |
| Tone map | AgX, exposure 1.45, kontras 1.08, saturasi 1.12 | ACES, kontras 4, saturasi 4 |
| AO | radius 0.8, intensity 2.2 | radius 1.2, intensity 1.2 |
| Bayangan kontak | tidak ada sakelar; shadow bias 0.02, normal bias 1.6 | length 0.12, distance 40 |

Matahari kuat dalam kabut tipis menghasilkan berkas; kabut tebal menghasilkan selubung. Tambahkan batang pohon khusus bayangan (shadow-only) di luar pandangan bila tidak ada yang memecah cahayanya.

## Ruang tetap (Godot, titik awal)

| Pengaturan | Nilai |
|---|---|
| LightmapGI | High, 3 bounce, directional, denoiser |
| Texel | 0.04m; 0.1 untuk bake uji |
| Matahari | Mode Dynamic, angular distance 0.5 |
| Lampu tetap | Mode Static, size 0.05 atau lebih |
| Lampu pengisi, SDFGI, SSIL | Mati |
| ReflectionProbe | Seukuran ruang, box projection, interior, update sekali, tanpa ambient |
| SSAO | radius 0.5, intensity 1 sampai 1.5 |

Atur exposure setelah bake. Terlalu gelap: tambah bounce atau dinding lebih pucat, tidak pernah lampu pengisi baru. Tidak ada kartu grafis untuk bake: pakai Blender Cycles di CPU (set UV kedua, diffuse tanpa warna, cahaya tidak langsung ditambah langsung dengan matahari disembunyikan, dikalikan albedo di shader). Prop kecil yang padat bisa memakai satu nilai cahaya per vertex, bukan peta. Kartu ada tetapi bake lewat skrip tidak bisa jalan: minta pengguna menekan **Bake Lightmaps** pada node LightmapGI. Matikan kabut volumetrik kecuali berkas cahayanya diinginkan, dan naikkan exposure paling akhir. Seluruh ruang oranye: kurangi saturasi dinding dan lampu sebelum grading. Jendela lemah: naikkan energi langit pada bake.

## Ruang yang berubah (Godot, diuji di sumber dengan satu jendela dan satu lampu)

Matahari 3.2, (1.0, 0.8, 0.55), jarak bayangan 20. Lampu 1.7, (1.0, 0.66, 0.34), range 4.5, size 0.05. Pengisi dingin 1.0, (0.6, 0.72, 1.0), range 4, tanpa bayangan. Warna ambient (0.3, 0.34, 0.45) pada 0.5. SDFGI cell 0.08, energi 1.2. SSAO radius 0.5, intensity 3.0. SSIL hidup. Kabut volumetrik 0.025, length 5. Glow 0.3, threshold 1.1. ACES, exposure 1.3. Lampu hangat melawan pengisi dingin mengerjakan sebagian besarnya. Naikkan exposure sebelum ambient.

## Senjata atau prop yang seperti plastik (Godot, diuji di sumber)

Pantulan dari HDRI studio walau latarnya gelap; ambient 0.6. Lampu sorot utama sejauh 0.9m, energi 2.6, size 0.06, **specular 0.12**. Radius kecil: SSAO 0.02, SSIL 0.1, shadow bias 0.01. Metal 0 atau 1. Samakan slide dan rangka ke albedo gelap yang serupa, sekitar 0.22, sebelum menambah keausan.

## Danau tenang (diuji di sumber)

- **HDRP:** pool, ripple wind 1.2, chaos 0.9, smoothness 0.97 dekat dan 0.93 jauh, scattering (0.010, 0.026, 0.020), refraction (0.10, 0.20, 0.16), absorption distance 1.6, ambient scattering 0.15, planar probe 1024 dengan atmospheric scattering mati.
- **Shader sendiri (Godot):** badan air (0.010, 0.022, 0.018), serapan per meter untuk merah, hijau, biru (1.15, 0.62, 0.80), fresnel `0.02 + 0.98 * pow(1 - facing, 5)`, lapisan normal yang bergulir pelan pada skala 0.055, 0.17, 0.61, 3cm pertama kedalaman dipudarkan di tepi.

## Hutan terlalu lambat (Godot, diuji di sumber)

Di sana turun dari 12,0 juta ke 3,3 juta segitiga dan 10,1 ke 7,5ms: sel MultiMesh sekitar 9m (3m dekat dan 12m jauh dengan beberapa LOD); mesh pohon jauh mulai 30m; rumput tanpa bayangan; tanaman berhenti di tempat kabut menyembunyikannya; bayangan matahari paling jauh 80m.

## Bayangan matahari terlalu lambat (Unity HDRP, diuji di sumber)

Pada 1600 kali 900, di sana turun dari 38,9 ke 18,2ms tanpa penurunan yang terlihat: resolusi bayangan 4096 ke 2048 per cascade; empat cascade, 110m, pembagian 0.012, 0.10, 0.40; mutu kabut high ke medium, dengan kedua filter denoising.

## Isi ulang yang kaku (diuji di sumber)

Keyframe menetapkan pose sasaran, pegas mengikuti, benturan menambah kecepatan. Meter dan derajat.

| Pegas | Kekakuan | Redaman |
|---|---|---|
| Posisi | 1500 | 44 |
| Rotasi | 1100 | 34 |
| Kamera | 420 | 22 |

```text
velocity += ((target - value) * stiffness - velocity * damping) * dt
value    += velocity * dt
```

Lebih berat: turunkan kekakuan, redaman = 1.1 * sqrt(kekakuan). Pakai langkah kecil yang tetap atau rasanya berubah mengikuti FPS.

| Kejadian | Posisi m/s | Rotasi °/s | Kamera °/s |
|---|---|---|---|
| Magasin masuk | naik 0.62 | pitch 230, roll 60 | pitch 26, roll 8 |
| Slide ditarik | mundur 0.22 | pitch -70 | tidak ada |
| Slide berhenti | maju 0.5 | pitch -190, yaw 30 | pitch -22, yaw 6 |

Kalikan guncangan kamera dengan 0.35. Slide maju dalam 45ms, makin cepat. Napas 0,8mm ke samping dan 1,4mm ke atas dengan laju berbeda. Seluruh isi ulang sekitar 2,8 detik.

## Ayunan kapak atau senjata jarak dekat yang lemah (titik awal)

| Fase | Waktu | Gerak |
|---|---|---|
| Jawaban | frame yang sama, selalu di bawah 100ms | Tangan sudah menarik ke belakang |
| Ancang-ancang | 0.25 sampai 0.35 detik berat, 0.10 sampai 0.15 detik ringan | Melambat di ujung, kepala kapak datang terakhir |
| Pukulan | 0.12 sampai 0.16 detik | Makin cepat sampai kena |
| Kena | satu frame | Kerusakan, suara, serpihan dan hentakan pada satu event |
| Pemulihan | 0.35 sampai 0.50 detik | Melewati posisi istirahat lalu kembali; tampung input di paruh kedua |

Meleset berarti tanpa hit stop, tanpa hentakan kamera dan follow-through lebih panjang. Saat kena, tambahkan impuls pegas melawan arah ayunan. Tangan atas meluncur turun di gagang selama pukulan. Bilah tersangkut di kayu selama 0,3 detik, lalu tarikan pendek dengan suaranya sendiri, hanya untuk menebang, tidak pernah untuk pertarungan. Putar di sekitar bahu dan tangan bawah.

## Lompatan mengambang, pukulan lemah (titik awal)

- Gravitasi jatuh 1,5 sampai 2 kali gravitasi naik; belah dua kecepatan naik saat tombol dilepas lebih awal.
- Coyote time 80 sampai 120ms; penampung lompatan 100 sampai 150ms.
- Hit stop 40 sampai 60ms ringan, 80 sampai 120ms berat, untuk penyerang dan sasaran, bukan antarmuka.
- Guncangan 100 sampai 200ms menurun ke nol, dengan sakelar.

## Pixel art yang buram

- **Godot 4:** `rendering/textures/canvas_textures/default_texture_filter` Nearest, stretch mode `viewport`, scale mode `integer`, dasar 320 kali 180 atau 640 kali 360.
- **Unity:** filter Point, tanpa kompresi, tanpa mipmap, satu Pixels Per Unit, Pixel Perfect Camera pada dasar yang sama.
- 320 kali 180 naik dengan bilangan bulat ke 720p, 1080p dan 4K.

## Senja 2D yang datar (diuji di sumber pada 320 kali 180)

Pita langit dengan garis dither di antaranya: (38, 30, 74), (66, 42, 98), (112, 58, 112), (176, 82, 110), (228, 124, 98), (248, 180, 112). Punggung bukit dari jauh ke dekat: (146, 84, 122), (98, 62, 108), (56, 44, 82). Latar depan (14, 12, 28). Cahaya sebagai lingkaran datar radius 24, 15 dan 8 pada alpha 0.05, 0.08 dan 0.14. Bayangan kontak setinggi dua piksel pada alpha 0.35. Platform mendapat satu piksel terang di atas dan satu piksel gelap di sisi dan bawah.
