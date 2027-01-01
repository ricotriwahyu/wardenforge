# Contoh lengkap: kantor pos dua ruangan

Lolos tanpa temuan dan tanpa nasihat. Tiru kepadatannya, jangan isinya.

- **loket** 20 x 14: satu perabot utama (konter), benda di atasnya (lampu, telepon terlepas, catatan), tembok terisi di keempat sisi,
  benda roboh, kertas di lantai, lalu satu benda yang tidak pada tempatnya (koper di dekat bangku).
- **sortir** 12 x 14: lampu utama redup dan dingin, lentera hangat tepat di samping surat yang harus dibaca pemain.
- **luar**: papan nama di atas pintu, lampu dinding, sepeda, papan pengumuman, semak, lalu menara air dan pohon di kejauhan.

```json
{
  "name": "Kantor Pos Lama", "mood": "horror", "seed": 11, "spawn": [0, -34],
  "ground": { "rect": [-60, -60, 60, 60], "color": "#2f2a20", "material": "Ground" },
  "perimeter": { "rect": [-44, -44, 44, 40], "height": 9 },
  "roads": [{ "rect": [-3, -44, 3, -13], "surface": "cement" }],
  "buildings": [{
    "id": "pos", "at": [0, 0], "height": 11, "roof": "genteng",
    "trim": { "color": "#3a2a1c" },
    "wall": { "color": "#8b8a78", "material": "Plaster", "band": { "color": "#3f5a4c", "height": 3.6 } },
    "floor": { "color": "#5b5548", "material": "CeramicTiles" },
    "ceiling": { "color": "#56544c" },
    "rooms": [
      { "name": "loket", "rect": [-16, -7, 4, 7], "light": { "color": "#ffd9a0", "brightness": 0.5, "range": 24 },
        "needs": ["counter", "telephone", "bench_back", "wall_clock", "suitcase"],
        "story": "Loket tutup di tengah antrean: telepon terlepas, jam berhenti 02:13, satu koper ditinggal di bangku." },
      { "name": "sortir", "rect": [5, -7, 17, 7], "light": { "color": "#cfd8c4", "brightness": 0.35, "range": 22, "flicker": true },
        "needs": ["table", "note", "lantern", "wall_shelf"],
        "story": "Tukang sortir membuka surat orang; satu surat untuk dirinya sendiri masih terbuka di meja." }
    ],
    "doors": [
      { "at": [-6, -7.5], "along": "x", "width": 4.5, "height": 7.5 },
      { "at": [4.5, 2], "along": "z", "width": 3.5, "height": 7.5 }
    ],
    "windows": [
      { "at": [-12.5, -7.5], "along": "x", "width": 4, "height": 4, "bottom": 3.2 },
      { "at": [1, -7.5], "along": "x", "width": 4, "height": 4, "bottom": 3.2 },
      { "at": [17.5, 0], "along": "z", "width": 4, "height": 4, "bottom": 3.2 }
    ]
  }],
  "pieces": [
    { "type": "counter", "at": [-8, 1], "facing": "N", "width": 8 },
    { "type": "desk_lamp", "at": [-10.5, 1], "flicker": true },
    { "type": "telephone", "at": [-6, 1], "off": true, "yaw": 20 },
    { "type": "note", "at": [-8, 1], "text": "tutup dulu,\nada yang\nmengetuk" },
    { "type": "sign", "at": [-8, 7], "y": 8.6, "text": "LOKET SURAT" },
    { "type": "wall_clock", "at": [-2, 7], "time": "02:13" },
    { "type": "shelf", "at": [-12.5, 7], "facing": "N", "width": 5, "fill": 0.8 },
    { "type": "chair", "at": [-7, 4.4], "yaw": 25, "fallen": true },
    { "type": "bench_back", "at": [-16, -2], "facing": "E", "width": 6 },
    { "type": "suitcase", "at": [-13.6, -4.4], "yaw": 80 },
    { "type": "poster", "at": [-16, 3], "text": "AWAS\nSURAT PALSU" },
    { "type": "curtain", "at": [-12.5, -7], "width": 4 },
    { "type": "papers", "at": [-5, -3], "count": 9 },
    { "type": "plant_pot", "at": [2.4, -5.6], "dead": true },
    { "type": "picture", "at": [4, -3.5], "tilt": 7 },
    { "type": "peeling", "at": [1.4, 7], "facing": "N", "width": 3.6, "height": 5 },
    { "type": "door", "at": [-6, -7.5], "facing": "S", "open": 60 },

    { "type": "table", "at": [11, 0], "facing": "N" },
    { "type": "note", "at": [11, -0.1], "text": "untuk: kamu\n\njangan pulang" },
    { "type": "lantern", "at": [12.8, 0.3] },
    { "type": "chair", "at": [11, 3], "facing": "N" },
    { "type": "crates", "at": [14.4, 5], "facing": "N", "count": 3 },
    { "type": "bag", "at": [7, -5.4] },
    { "type": "bag", "at": [8.6, -5], "yaw": 40, "color": "#5a4a33" },
    { "type": "wall_shelf", "at": [11, -7], "width": 5 },
    { "type": "coat_rack", "at": [8, 7] },
    { "type": "filing_cabinet", "at": [17, -5], "facing": "W", "open": true },
    { "type": "peeling", "at": [5, -3.5], "facing": "E", "width": 5, "height": 5 },
    { "type": "papers", "at": [9, 3], "count": 12 },

    { "type": "sign", "at": [-6, -8], "facing": "N", "y": 9.2, "text": "KANTOR POS", "width": 7 },
    { "type": "wall_lamp", "at": [-2, -8], "facing": "N", "flicker": true },
    { "type": "bicycle", "at": [6, -11], "yaw": 80 },
    { "type": "notice_board", "at": [-16, -13], "facing": "N", "width": 6, "text": "Surat hilang?\nTanya ke dalam" },
    { "type": "tree", "at": [-28, 14], "height": 19 },
    { "type": "tree", "at": [27, 20], "height": 17 },
    { "type": "tree", "at": [24, -20], "dead": true, "height": 18 },
    { "type": "water_tower", "at": [32, 2] },
    { "type": "bush", "at": [-19.6, -9.4] },
    { "type": "bush", "at": [14, -10] },
    { "type": "undergrowth", "at": [-22, -12] },
    { "type": "grass", "at": [-12, -17] },
    { "type": "undergrowth", "at": [-9, -10.5] },
    { "type": "grass", "at": [9, -16] },
    { "type": "undergrowth", "at": [17, -13] },
    { "type": "grass", "at": [21, -9] },
    { "type": "undergrowth", "at": [-24, -22] },
    { "type": "grass", "at": [-8, -25] },
    { "type": "undergrowth", "at": [8, -27] },
    { "type": "grass", "at": [16, -24] },
    { "type": "puddle", "at": [2, -20], "size": 4 }
  ],
  "parts": [
    { "name": "PalangPatah", "from": [12, 0.1, -13], "to": [15.4, 2.6, -8.2], "thickness": 0.35 },
    { "name": "Paket", "position": [-9.6, 4, 1.3], "on": true, "size": [1.1, 0.7, 0.8], "color": "#7a623d", "material": "Cardboard", "text": "KEMBALI\nKE PENGIRIM" }
  ]
}
```
