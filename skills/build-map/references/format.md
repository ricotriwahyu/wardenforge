# Format lengkap

Wajib: `name`, `seed`, `spawn`. `mood`: "horror" atau "normal", menentukan batas terang dan kerusakan yang ditagih. `ground` boleh tidak ada kalau map hanya interior.

## Bangunan
```json
{ "id": "rs", "at": [0, 0], "height": 11, "thickness": 1,
  "wall": { "color": "#8f948c", "material": "Plaster", "band": { "color": "#3d5f66", "height": 3.6 } },
  "trim": { "color": "#2e3a3c" },
  "ceiling": { "color": "#4b4a46", "holes": [[-2, -6, 2, 0]], "sky": "#aebccb" },
  "upper": { "floors": 3, "bays": 4, "front": "N", "sign": "RS HARAPAN", "symbol": "cross", "signColor": "#5a2020", "lit": [[3, 2]], "vines": 0.6 } }
```
- `roof`: "genteng" atau "seng"; ruangannya harus bersama-sama membentuk persegi. Jangan dipakai bersama `upper`.
- `upper`: lantai atas yang hanya dilihat dari luar. `floors` jumlah lantai, `bays` jumlah kolom balkon, `lit` jendela menyala
  [[lantai, kolom]], `vines` 0-1. Papan nama ada di tepi atap sisi `front`.
- `ceiling.holes`: plafon jebol, relatif terhadap `at`; cahaya langit masuk dari situ. Taruh `debris` dan `fallen_panels` di bawahnya.
- `rooms[].light`: `color`, `brightness`, `range`, `flicker`, `count`. `rooms[].story`: satu kalimat.
  `rooms[].needs`: daftar potongan yang wajib ada, `"hospital_bed x4"` untuk jumlah, `"ceiling_hole"` untuk plafon jebol.
- `doors` dan `windows`: `at` di tengah tembok, `along` arah bentangnya ("x" atau "z"), `width`, `height`, `bottom` untuk jendela. `"broken": true` pada jendela: kacanya tinggal gerigi di kusen.
- Lantai di Y 0.3.

## Potongan
Semua menerima `facing`, `yaw` (derajat tambahan), `id`, `tags`, `attributes`, `y` untuk yang menempel. Deretan memakai `grid`:
```json
{ "type": "school_desk", "at": [-23, -15], "facing": "W", "grid": { "count": [4, 3], "step": [4.6, 5.5] }, "attributes": { "Kelas": "4" } }
```
`count` = [kolom, baris], `step` = [jarak menyamping, jarak ke belakang], `at` = pusat deretan. Tiap salinan mendapat atribut `Kolom` dan
`Baris` (1 = kiri depan). Sisakan lorong 2 stud atau lebih. `"onRoad": true` untuk benda yang memang di jalan, `"overlaps": true` hanya
kalau tembusnya disengaja.

## Part bebas
`name`, `position` + `size` (boleh `rotation` dalam derajat, `shape`), atau `from` + `to` + `thickness`. Lalu `color`, `material`,
`transparency`, `canCollide`, `castShadow`, `tags`, `attributes`, `group`, `on`, `text`, `textColor`, `textFace`, `light`.
Di atas lantai: Y pusat = 0.3 + tinggi/2. Silinder berbaring di sumbu X; untuk tegak `rotation: [0, 0, 90]`.

## Luar
```json
{ "gutters": [[5, -39, 6, 0]],
  "perimeter": { "rect": [-40, -40, 40, 40], "height": 10, "gate": { "side": "N", "from": -5, "to": 5, "label": "KLINIK" } },
  "lamps": [{ "at": [-8, -30], "facing": "E", "flicker": true, "shadow": true, "dead": false }],
  "fences": [{ "points": [[10, -20], [16, -20], [22, -20]], "height": 3.6 }] }
```
`roads[].surface`: "paving" atau "cement". Papan pengumuman berdiri di tepi jalan dan menghadap jalan itu.
