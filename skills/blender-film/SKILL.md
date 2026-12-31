---
name: blender-film
description: trailer dan cuplikan sinematik yang dirender di Blender dari map, model, dan gerak asli game
---
# blender-film

Untuk video promosi yang butuh kabut bersorot, tokoh yang terlihat, atau saat Studio tidak bisa dipakai. Dunianya tetap milik
game: part dari `generated/Map.model.json`, model dari `generated/models`, gerak hantu dari modul Gerak yang sama.
Contoh jalan: `projects/kursi-turun-lengkap/film/adegan.py`.

Ini film, bukan rekaman permainan. Katakan begitu di keterangannya, dan jangan perlihatkan yang tidak ada di game.

## Susunan
| Berkas | Isi |
|---|---|
| `dunia.py` | sumbu Roblox ke Blender, bahan per Material, pembaca mesh.bin |
| `panggung.py` | bagian sekolah yang terlihat, bangku yang bisa dipindah, lampu, kabut volumetrik |
| `tokoh.py` | rangka dari report.json; hantu, penjaga, murid |
| `pose-hantu.luau` | menjalankan Gerak lewat lune, 24 pose per detik, jadi JSON |
| `adegan.py`, `ending.py` | satu fungsi per gambar: kamera, pelaku, lampu tiap bingkai |
| `suara.py` | semua bunyi dibuat dengan numpy: tidak ada lisensi pustaka yang dibawa keluar Roblox |
| `gabung.py` | bingkai, suara, butir film, tepi gelap, dan tulisan |

## Urutan
1. Tulis daftar gambar dulu: apa yang terlihat, berapa detik, apa yang berubah. Satu gambar satu kejadian.
2. `coba.sh 0.4 a1:1.5,4 b2:3`: bingkai kecil dari beberapa detik, satu lembar. Perbaiki sampai semua gambar terbaca.
3. Baru `render.sh 2 a1 a2 ...`. Bingkai yang sudah ada dilewati, jadi aman dihentikan dan dilanjutkan.
4. `suara.py`, lalu `gabung.py`. Laporan "bingkai hilang" harus 0.

## Yang membuatnya seram
- Penonton melihat hantunya sebelum tokohnya. Tokohnya sibuk di depan, ambang pintunya di belakang.
- Senter yang diletakkan di meja lebih bagus daripada lampu: sumber cahayanya punya alasan.
- Kabut 0,03 per stud di dalam ruangan. Lampu titik yang masuk bingkai diberi `volume_factor` kecil, atau jadi bola terang.
- Gelap total 0,7 detik tanpa suara sebelum terkaman.

## Jebakan
- `normals_split_custom_set_from_vertices` membuat Blender 5.2 berhenti paksa; `shade_smooth` cukup.
- Sorot senter ke lensa memutihkan gambar. Arahkan ke lantai di samping kamera.
- Bobot tulang lengan: bandingkan |x| dengan lebar badan DAN celana di ketinggian itu, atau celananya ikut terangkat.
- Lampu di `maps/imported` tidak ada di `Map.model.json`; baca keduanya.

## Checklist uji
- [ ] Lembar percobaan: tiap gambar punya satu yang dilihat, dan terbaca di layar HP.
- [ ] Tidak ada tangan atau kaki yang menembus, dan kaki tidak meluncur.
- [ ] Bunyi jatuh pada bingkainya; bagian yang harus sunyi benar-benar sunyi di spektrogram.
