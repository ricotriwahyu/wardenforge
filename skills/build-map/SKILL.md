---
name: build-map
description: "membangun map yang terlihat jadi: urutan kerja wajib, format layout, isi ruangan, cahaya, dan aturan geometri"
---
# Membangun map

Map ditulis sebagai layout JSON. `map_build` mengubahnya jadi part, mengauditnya, lalu menjawab `ready`.
**Map selesai hanya kalau `ready: true` DAN kamu sudah melihat fotonya.** Valid saja berarti tidak rusak, belum berarti bagus.

## Urutan (jangan dilompati)
1. **Rencana**, sebelum JSON. Untuk tiap ruangan tulis satu baris: siapa pemakainya, apa yang terjadi, 2-3 benda yang membuktikannya.
   Tulis juga apa yang terlihat dari luar: nama gedung, atap, benda di pintu masuk, yang tampak di kejauhan.
   **Salin setiap benda yang diminta pengguna ke `needs` ruangannya**, satu per satu, dengan nama potongan dari `map_schema`:
   `["stairs", "hospital_bed x4", "ceiling_hole"]`. `map_build` lalu menagih yang belum ada. Part bebas ditagih dengan `name`-nya.
   Tulis `"mood": "horror"` atau `"normal"`. Ada gambar acuan? Baca part `tiru-gambar` dulu. Map sudah ada? Baca part `perbaiki` dulu.
   **Cerita horor yang terbaca**: satu korban dengan nama, satu kebohongan, satu orang yang masih di sana. Nama korban itu muncul di empat
   tulisan di empat ruangan berbeda (jadwal, label, tagihan, catatan); tiap tulisan menambah satu fakta, yang terakhir membalik dugaan.
   Tulisannya `poster` selebar 2 stud atau lebih di tembok yang dilihat dari pintu, bukan hanya `note` kecil di meja.
2. **Bentuk**: ground, perimeter, jalan, bangunan, pintu, jendela, `trim`, `story`. `map_build`, perbaiki sampai valid, lihat `map_preview`.
3. **Isi satu ruangan sampai penuh**, `map_build`, baru ruangan berikutnya. Contoh lengkap yang lolos: part `contoh-ruangan`.
4. **Habiskan `advice`.** Tiap baris menyebut tempat dan apa yang kurang. Yang sengaja dibiarkan harus punya alasan.
5. **`map_photo`.** Lihat SETIAP foto dan jawab: terbaca bentuk ruangnya? ada tembok polos? ada yang menutupi pandangan? tulisannya
   terbaca? ceritanya kelihatan tanpa dijelaskan? ada yang bentuknya aneh?
6. Perbaiki yang paling jelek, foto ulang ruangan itu saja (`views`). Ulangi sampai tidak ada jawaban yang memalukan.

## Target
| Hal | Target |
|---|---|
| Jenis benda per ruangan | kecil 5, sedang 8, besar 10 atau lebih; campur besar, sedang, kecil |
| Tembok polos | tidak ada yang lebih dari 9 stud |
| Cerita | tiap ruangan punya `story` dan bendanya benar-benar ada |
| Cahaya | tiap ruangan punya sumber cahaya; terang rata-rata foto 35-80 dari 255 |
| Kerusakan (horor) | 3 jenis atau lebih di TIAP ruangan dengan satu sebab yang jelas (bocor, runtuh, terbakar, ditinggal): `grime`, `peeling`, `crack`, `leak`, `mold`, `cobweb`, `broken_glass`. Tabel sebab dan tandanya di skill `set-dressing` |
| Lorong panjang | tiap 13 stud punya 3 jenis benda; lubang plafon dan puing dekat kedua ujungnya, bukan hanya di tengah |
| Muka gedung | papan nama, atap atau lantai atas, 3 jenis benda di sekitar pintu |
| Kejauhan | 2 jenis benda tinggi atau lebih, tidak ada arah yang berakhir di kosong |
| Jalan | jalur 4 stud ke semua pintu; benda merapat ke tembok dan sudut |

## Cahaya: terang dulu, baru digelapkan
Ada dua kesalahan: semuanya gelap, atau semuanya terang rata seperti kantor. Mulai dengan `light` `brightness` 0.5, `range` 22-26, foto,
lalu ikuti angka di jawaban `map_photo` sekali saja; jangan habiskan putaran untuk selisih kecil. Bentuk ruang harus tetap terbaca.
Lampu `hanging_lamp` dan `wall_lamp` menambah terang: kalau sudah ada, kecilkan atau hapus `light` ruangannya. Seram datang dari kontras: satu kolam cahaya hangat
(`lantern`, `desk_lamp`) dekat benda cerita, lampu utama dingin dan redup, satu sudut gelap. Bukan dari semuanya gelap.
Ruangan panjang pakai `"count": 2`. Tembok pucat memantulkan bentuk; tembok gelap butuh lampu dua kali lipat.

## Format
Stud. Pemain setinggi 5, lebar 2. Pintu 3.5-4.5 x 7.5. Lorong 6-8. Plafon 10-12. X ke timur, Y ke atas, Z ke selatan.
`facing` "N" menghadap -Z. Persegi `[x0, z0, x1, z1]`.
```json
{
  "name": "Klinik Tua", "mood": "horror", "seed": 7, "spawn": [0, -30],
  "ground": { "rect": [-60, -60, 60, 60], "color": "#3b3226", "material": "Ground" },
  "perimeter": { "rect": [-44, -44, 44, 50], "height": 9 },
  "roads": [{ "rect": [-3, -44, 3, 3], "surface": "cement" }],
  "buildings": [{
    "id": "klinik", "at": [0, 20], "height": 10, "roof": "genteng",
    "trim": { "color": "#3a2a1c" },
    "wall": { "color": "#8b9488", "material": "Plaster", "band": { "color": "#3f5a4c", "height": 3.4 } },
    "floor": { "color": "#5b625c", "material": "CeramicTiles" },
    "ceiling": { "color": "#4b4a46" },
    "rooms": [
      { "name": "lorong", "rect": [-3, -15, 3, 15], "light": { "color": "#dfe8d0", "brightness": 0.5, "range": 24, "count": 2, "flicker": true },
        "needs": ["bench_back x2", "trolley", "poster"],
        "story": "Pasien terakhir menunggu semalaman; bangkunya masih menghadap pintu periksa." },
      { "name": "periksa", "rect": [4, -15, 16, 15], "light": { "color": "#ffd9a0", "brightness": 0.5, "range": 26 },
        "needs": ["table", "chair", "desk_lamp"],
        "story": "Dokternya pergi di tengah pemeriksaan: kursi roboh, lampu meja masih menyala." }
    ],
    "doors": [
      { "at": [0, -15.5], "along": "x", "width": 4, "height": 7.5 },
      { "at": [3.5, 0], "along": "z", "width": 3.5, "height": 7.5 }
    ],
    "windows": [{ "at": [16.5, -3], "along": "z", "width": 4, "height": 3, "bottom": 3.5 }]
  }],
  "pieces": [
    { "type": "table", "at": [12, 28], "facing": "W" },
    { "type": "desk_lamp", "at": [12, 27] },
    { "type": "chair", "at": [9, 30], "yaw": 30, "fallen": true },
    { "type": "sign", "at": [0, 4], "facing": "N", "y": 9, "text": "KLINIK", "width": 6 },
    { "type": "poster", "at": [4, 28], "text": "CUCI TANGAN" }
  ],
  "parts": [
    { "name": "Kotak", "position": [11.6, 3.9, 29.2], "on": true, "size": [0.8, 0.6, 0.8], "color": "#7a2a22", "text": "P3K" },
    { "name": "Tongkat", "from": [15.7, 0.3, 32], "to": [15.9, 5, 33.4], "thickness": 0.25 }
  ]
}
```
- **rooms** = bagian dalam saja, relatif terhadap `at`. Beri jarak 1 stud (`thickness`) antar ruangan; pintunya berpusat di jarak itu.
- **trim** memberi kusen, teralis jendela, plin, dan balok plafon. Hampir selalu dipakai.
- **pieces** memakai koordinat DUNIA (`at` bangunan + koordinat ruangan). Daftar lengkap: `map_schema`. Mesin yang mengurus letak halusnya:
  benda dinding (`mount: wall`) mencari tembok terdekat, benda kecil (`mount: small`) naik ke meja di bawahnya, benda plafon menggantung,
  perabot yang masuk tembok digeser keluar, `door` mengikuti ukuran bukaannya.
- **parts** untuk yang tidak ada potongannya. `position` titik pusat, atau `from`/`to`/`thickness` untuk balok miring. `on: true` = letakkan
  di atas apa pun di bawahnya. `text` menulis di mukanya, `light: { color, brightness, range }` membuatnya menyala.
- Semua field lain (lantai atas, plafon jebol, grid, lampu jalan, pagar, gapura): part `format`.

## Kalau ditolak
| Pesan | Artinya |
|---|---|
| z-fight | dua muka sejajar berebut tempat; buang atau potong salah satunya |
| celah | nyaris menempel; tempelkan persis |
| melayang | tidak tersambung ke tanah |
| reach | tidak bisa didatangi: pintu lupa, atau terhalang benda |
| leak | pemain bisa keluar dari `perimeter` |
| road / doorway | benda di jalan atau dalam 3 stud dari pintu; geser |
| overlap | dua potongan saling menembus; geser salah satunya |
| wall | tidak ada tembok rata di situ (kena pintu atau jendela); geser menyamping atau ubah `y` |
| sign | papan tidak punya tempat berdiri untuk dibaca |

Jangan menggeser 0.05 di mana-mana, dan jangan membuang benda hanya supaya lolos: pindahkan.

Pintu: daunnya membuka ke sisi yang berlawanan dengan `facing`. Buka ke dalam ruangan, supaya tidak menutupi lorong.

## Supaya tidak terlihat buatan mesin
- Pecah simetri: satu kursi roboh, satu lampu mati, satu gambar miring, satu pintu setengah terbuka.
- Kelompokkan: 3 benda yang berhubungan berdekatan lebih hidup daripada 9 benda tersebar rata.
- Palet 3 warna utama dan 1 aksen. Aksen hanya untuk yang ingin dilihat pemain.
- Benda yang sama muncul lagi dengan `yaw`, warna, atau isi berbeda.
- Yang dilihat dari dekat dan paling penting boleh dibuat di Blender (`blender`).

## Aset dari luar
`asset_audit` dulu, baru `asset_import`. Semua skrip dibuang secara bawaan; model gratis sering membawa pintu belakang.
