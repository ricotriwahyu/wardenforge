---
name: build-map
description: format layout map, aturan geometri, dan urutan membangun map tanpa z-fighting
---
# Membangun map

Map ditulis sebagai layout JSON, lalu `map_build` mengubahnya jadi part dan mengauditnya.
Layout yang gagal tidak pernah menggantikan map lama.

## Urutan
1. Tulis layout kecil: ground, jalan atau lorong utama, spawn.
2. `map_build`. Perbaiki sampai valid. Pesan menyebut letak kesalahannya.
3. `map_preview`. Lihat proporsi, ruang kosong, jalan buntu.
4. Tambah satu bagian, ulangi. Jangan menulis 200 baris lalu baru membangun.
5. Setelah tersinkron, lihat setinggi mata pemain di Studio. Denah bagus belum tentu terasa bagus.

## Aturan ukuran (stud)
Pemain setinggi 5, lebar 2, jalan 16/detik, melompat 7.2. Pintu 3.5–4 × 7.5. Lorong 6–8. Langit-langit 10–12.
X ke timur, Y ke atas, Z ke selatan. `facing` "N" berarti menghadap -Z.
Persegi selalu `[x0, z0, x1, z1]`.

## Format
```json
{
  "name": "Klinik Tua",
  "seed": 7,
  "spawn": [0, -6],
  "ground": { "rect": [-60, -60, 60, 60], "color": "#3b3226", "material": "Ground" },
  "perimeter": { "rect": [-40, -40, 40, 40], "height": 10, "gate": { "side": "N", "from": -5, "to": 5, "label": "KLINIK" } },
  "roads": [{ "rect": [-5, -60, 5, 0], "surface": "paving" }],
  "gutters": [[5, -39, 6, 0]],
  "buildings": [{
    "id": "klinik", "at": [0, 20], "height": 10, "thickness": 1,
    "wall": { "color": "#8b9488", "material": "Plaster" },
    "floor": { "color": "#5b625c", "material": "CeramicTiles" },
    "ceiling": { "color": "#4b4a46" },
    "rooms": [
      { "name": "lorong", "rect": [-3, -15, 3, 15], "light": { "color": "#dfe8d0", "flicker": true } },
      { "name": "periksa", "rect": [4, -10, 16, 4] }
    ],
    "doors": [
      { "at": [0, -15.5], "along": "x", "width": 4, "height": 7.5 },
      { "at": [3.5, 0], "along": "z", "width": 3.5, "height": 7.5 }
    ],
    "windows": [{ "at": [16.5, -3], "along": "z", "width": 4, "height": 3, "bottom": 3.5 }]
  }],
  "lamps": [{ "at": [-8, -30], "facing": "E", "flicker": true, "shadow": true, "dead": false }],
  "cables": [],
  "fences": [{ "points": [[10, -20], [16, -20], [22, -20]], "height": 3.6 }],
  "pieces": [{ "type": "bamboo", "at": [30, 30] }, { "type": "house", "id": "A", "at": [-25, -20], "facing": "E" }],
  "parts": [{ "name": "Meja", "position": [10, 1.8, 14], "size": [4, 3, 2], "color": "#4b3524", "material": "Wood" }]
}
```
`ground.paving` dan `surface` jalan ("paving" atau "cement") mengatur rupa jalannya. Hanya `name`, `seed`, `spawn` yang selalu wajib; `ground` boleh tidak ada kalau map hanya interior.

**buildings**: ruangan ditulis sebagai bagian dalamnya saja. Tembok muncul sendiri: beri jarak sebesar `thickness`
antar ruangan (contoh: lorong berakhir di x=3, kamar mulai di x=4), jadi pintunya berpusat di x=3.5.
`along` = arah bentang temboknya. Permukaan lantai ada di Y 0.3. Koordinat ruangan relatif terhadap `at`.
Rumah punya interior tertutup; pakai `buildings` kalau pemain harus bisa masuk.

`"wall": { "color": ..., "band": { "color": "#3f5a4c", "height": 3.4 } }` mengecat bagian bawah tembok dengan warna lain
(sekolah, klinik, kantor lama). `"roof": "genteng"` atau `"seng"` memberi atap pelana; ruangannya harus bersama-sama membentuk persegi.

**pieces** di dalam bangunan otomatis berdiri di lantainya. `at` memakai koordinat dunia, bukan koordinat bangunan.
Depan potongan mengikuti `facing`; perabot tembok (`blackboard`, `cupboard`) punya punggung tepat di `at`, jadi beri titik di
muka tembok dan hadapkan ke ruangan. Deretan benda pakai `grid`, jangan ditulis satu-satu:
```json
{ "type": "school_desk", "at": [-23, -15], "facing": "W", "grid": { "count": [4, 3], "step": [4.6, 5.5] }, "attributes": { "Kelas": "4" } }
```
`count` = [kolom, baris], `step` = [jarak menyamping, jarak ke belakang], `at` = pusat deretan. Tiap salinan mendapat atribut
`Kolom` (1 = paling kiri bagi yang menghadap depan) dan `Baris` (1 = paling depan). Sisakan lorong 2 stud atau lebih.
Semua potongan menerima `tags` dan `attributes` untuk dikenali skrip.

**parts**: untuk benda yang belum ada potongannya. `position` adalah titik pusat. Benda di atas lantai bangunan:
Y pusat = 0.3 + tinggi/2. Di atas tanah: tinggi/2. `rotation` dalam derajat. Silinder berbaring di sumbu X;
untuk tegak pakai `rotation: [0, 0, 90]`. Boleh juga `shape`, `transparency`, `canCollide`, `castShadow`, `tags`,
`attributes`, dan `group` (nama Model pembungkus).

## Yang ditolak audit
- **z-fight**: dua muka searah kurang dari 0.04 terpisah dan bertumpuk. Poster di tembok harus menonjol 0.05 atau lebih.
- **celah**: dua muka berhadapan berjarak di bawah 0.08 tapi tidak menempel. Tempelkan persis.
- **melayang**: tidak tersambung ke tanah. Lampu gantung butuh tali.
- **reach**: ruangan, pintu rumah, atau gardu tak bisa didatangi. Biasanya pintu terlupa atau terhalang benda.
- **leak**: pemain bisa keluar dari `perimeter`.
- **road**: benda berdiri di jalan. Geser ke tepi. `"onRoad": true` hanya untuk yang memang di jalan (gerobak, portal).
- **overlap**: dua potongan saling menembus, misalnya papan masuk ke lemari. `"overlaps": true` hanya kalau disengaja.
- **doorway**: ada benda di depan pintu. Sisakan 3 stud di kedua sisi.
- **sign**: tidak ada tempat berdiri 3–6 stud di depan papan, atau mukanya menghadap tembok. Papan pengumuman dibaca sambil
  lewat: taruh di tepi jalan (bukan di atasnya) dan hadapkan ke jalan itu.

Jangan akali dengan menggeser 0.05 di mana-mana. Kalau dua part berebut tempat, salah satunya tidak perlu ada
atau harus dipotong. Untuk permukaan rata yang bersebelahan, sentuhkan tepi ke tepi.

## Supaya tidak terlihat buatan mesin
- Tiap ruangan punya satu benda yang menjelaskan siapa pemakainya.
- Pecah simetri: satu lampu mati, satu pintu terpalang, satu kursi salah tempat.
- Satu lampu per ruangan sudah terlalu terang untuk horor kalau `brightness` 1 ke atas dan temboknya pucat. Mulai dari
  `brightness` 0.4–0.6 dan tembok gelap, lalu lihat lewat tangkapan layar di dalam ruangan.
- Bagian terang adalah penunjuk jalan. Taruh cahaya di tempat yang ingin didatangi atau dicurigai pemain.
- Batasi palet: 3 warna utama, 1 aksen.

## Aset dari luar
`asset_audit` dulu, baru `asset_import`. Semua skrip dibuang secara bawaan; model gratis sering membawa pintu belakang.
Bentuk mesh tidak bisa diaudit, jadi periksa lewat tangkapan layar.
