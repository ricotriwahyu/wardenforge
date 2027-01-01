---
name: make-game
description: dari satu prompt sampai game yang bisa dimainkan, urutan kerja lengkap
---
# Dari prompt ke game

Jangan mulai dengan menaruh part atau menulis skrip. Kerjakan berurutan; tiap tahap punya bukti selesai.
Sebelum tiap tahap tulis syarat lulusnya. Sesudahnya buktikan dengan alat, bukan ingatan; belum lulus berarti belum pindah tahap.

## 1. Rumuskan
Tulis `DESAIN.md` di proyek, maksimal satu halaman:
- **Satu kalimat inti**: apa yang dilakukan pemain berulang-ulang, dan kenapa itu tegang/seru.
- **Satu aturan yang jarang dipakai game lain.** Kalau idenya bisa ditebak dari genrenya saja, cari lagi.
- Cara menang, cara kalah, lama satu ronde, jumlah pemain.
- Informasi apa yang pemain butuhkan, dan dari mana ia mendapatkannya di dunia game.
- Yang sengaja TIDAK dibuat.

Tanya pemilik hanya kalau jawabannya mengubah aturan inti. Selebihnya pilih dan catat.
Genre horor: baca panduan `horror` dulu.

## 2. Proyek
`project_create` (template `kosong`; `horor` contoh game utuh; `lorong` satu lorong dan satu monster dengan semua skill horor terpasang), lalu `sync_start`.
Selesai kalau `project_check` lolos sebelum ada perubahan apa pun.

## 3. Map
Ikuti `build-map`. Bangun yang terkecil yang bisa memuat aturan inti, bukan yang terbesar.
Selesai kalau `map_build` menjawab `ready: true` dan semua foto `map_photo` sudah dilihat.

## 4. Aturan main dulu, Roblox belakangan
Ikuti `write-code`. Tulis logika sebagai modul murni dengan tes, termasuk simulasi satu ronde penuh:
- pemain yang bermain benar harus bisa menang,
- pemain yang diam atau asal menjawab harus kalah.

Selesai kalau tes itu lolos. Ini menangkap game yang mustahil atau terlalu mudah sebelum ada satu pun UI.

## 5. Hubungkan ke Roblox
Server memutuskan, klien menampilkan. Lalu suara, cahaya, UI.

Jangan menulis ulang yang sudah ada. `kit_add` menyalin modul yang sudah dites ke proyek; baca panduannya dulu:

| Butuh | Skill |
| --- | --- |
| suara, lampu, kabut | `sfx-vfx` |
| monster | `horror-ai` |
| kapan menakuti | `scare-director` |
| tertangkap, darah di layar | `jumpscare` |
| kunci, pintu, ending | `level-puzzle` |
| nyawa, remote, ronde | `multiplayer-server` |
| tombol HP, lampu hemat | `mobile-performance` |
| uji otomatis | `playtest-debug` |
| video promosi | `cinematic-trailer` |

Panduan tanpa kode, masing-masing menunjuk ke contoh yang jalan di `projects/kursi-turun-lengkap`:

| Tahap | Panduan |
| --- | --- |
| cerita dan aturan | `story-endings`, `memory-puzzle`, `difficulty-balance`, `hide-and-breath` |
| dunia | `set-dressing`, `weather-fog`, `lights-and-radio`, `ghost-animation` |
| layar | `first-minutes`, `held-objects-ui`, `old-camera`, `graphics-settings`, `two-languages` |
| bersama | `party-lobby`, `robux-shop`, `achievements` |
| lucu | `easter-eggs`, `idle-ending` |
| bukti | `playtest-bot`, `studio-capture`, `compare-versions` |
| promosi | `trailer-fx`, `voice-dubbing`, `blender-film` |
| data dan curang | `save-data`, `security` |
| mengunggah ke Roblox | `safe-upload`, `publish-check` |

Uji di satu lorong dengan satu monster dulu. Baru setelah itu ke seluruh map.

Benda yang dilihat dekat boleh dibuat di Blender (`blender`). Tanyakan sekali di awal proyek apakah pemilik mau memakainya,
lalu ingat jawabannya. Mengunggah aset selalu butuh izin tersendiri.

## 6. Mainkan
Pakai Roblox Studio MCP: mulai playtest, baca konsol, ambil tangkapan layar setinggi mata pemain.
Selesai kalau satu ronde berjalan dari awal sampai akhir tanpa error di konsol.

## 7. Nilai dan perbaiki
Ikuti `judge`, lalu `make-it-matter`. Ulangi sampai tidak ada penghalang.
