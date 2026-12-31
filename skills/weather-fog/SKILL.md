---
name: weather-fog
description: hujan, petir, dan kabut yang menebal pelan sepanjang malam tanpa menembus atap
---
# weather-fog

Contoh jalan: `projects/kursi-turun-lengkap/src/client/Cuaca.luau` dan `src/server/Badai.luau` (murni, ada tesnya).

## Kabut yang terlihat sebagai kabut
Kabut gelap di malam hari tidak terbaca sebagai kabut, hanya sebagai gelap. Tiga lapis:

| Lapis | Angka awal | Guna |
| --- | --- | --- |
| `Atmosphere` | Density 0,5, Haze 4,6, Color (0.36, 0.41, 0.48), Decay (0.16, 0.19, 0.24) | yang jauh memudar jadi abu-abu |
| Gumpalan luar | `ParticleEmitter` asap ukuran 9..17, `Squash` -0,6, transparansi 0,8, `LightInfluence` 0,8 | terlihat bergerak dan menangkap senter |
| Lantai dalam | sama, ukuran 4..8, tinggi 0,7 stud, dibatasi kotak ruangannya | setinggi betis; papan dan denah tetap terbaca |

- `LightInfluence` di bawah 1 membuat kabut tetap samar di tempat tanpa lampu.
- Panggil `Emit` saat emitter dipindah. Kalau tidak, udaranya bening delapan detik sesudah pemain pindah tempat.
- Tipiskan di lobi: papan harus terbaca dari tempat pemain datang.
- Tebalkan pelan (sekitar tiga menit). Pemain sadar saat menoleh ke belakang, bukan saat melihat angkanya berubah.

## Hujan yang tidak menembus genting
Bagi sekitar kamera jadi petak 8 x 8. Tiap petak menembakkan sinar ke bawah SEKALI, mengambil yang tertinggi, dan menyimpan hasilnya.
Umur butir = jarak ke permukaan dibagi lajunya. Percikan muncul di permukaan yang sama.

## Petir sebagai aturan main
Server menentukan waktu dan jaraknya supaya semua melihat kilat yang sama. Guntur datang sesudah kilat sesuai jaraknya. Selama
guntur dekat, langkah pemain sulit didengar monster: petir jadi kesempatan lari. Jangan ada petir saat pemain harus mendengarkan.

## Checklist uji
- [ ] Tangkapan layar di luar, koridor, kelas, dan kebun, masing-masing 5 detik sesudah tiba.
- [ ] Berdiri di bawah atap: tidak ada butir yang jatuh di dalam.
- [ ] Tulisan yang harus dibaca tetap terbaca pada kabut paling tebal, dari jarak baca biasa.
- [ ] Setelan mutu rendah: partikel berkurang, bukan hilang.
