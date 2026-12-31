# roblox-mcp

[English](README.md) · **Bahasa Indonesia**

**Bikin game Roblox lewat obrolan, dan yang cacat ditolak sebelum masuk Studio.**

Server MCP, plugin Studio, dan 40 panduan kerja untuk AI. Game disimpan sebagai berkas, disinkronkan ke Studio dengan Rojo,
dan **diperiksa sebelum masuk Studio**: z-fighting, celah, part melayang, ruangan buntu, tulisan keluar papan,
skrip jahat di model gratis, tipe, dan tes.

**Baru mulai? Baca `MULAI-DI-SINI.md`**: pasang dari nol, sambungkan ke Claude Code dan Blender, dan panduan untuk genre selain horor.

Dipakai berdampingan dengan Roblox Studio MCP resmi. Yang resmi untuk playtest, tangkapan layar, dan membuat aset;
yang ini untuk membangun dengan rapi dan menolak hasil yang cacat.

## Pasang
Butuh Windows, Node.js 24+, dan Roblox Studio.

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```
Di awal ia bertanya dua hal: mau memasang **Blender** (model dan tekstur yang lebih bagus dari part), dan mau menyambungkan
**Blender MCP** (AI mengendalikan jendela Blender yang terbuka). Keduanya boleh dijawab tidak; yang lain tetap jalan. Tanpa ditanya:
`.\setup.ps1 -Blender ya -BlenderMcp tidak`.

Buka folder ini di Claude Code; server terdaftar lewat `.mcp.json`. Untuk memakainya dari folder lain:
```powershell
claude mcp add roblox-mcp -- node <folder-ini>\server\src\index.ts
```
Lalu minta: *"pasang plugin Studio"*. Mulai ulang Studio, dan izinkan akses ke `localhost` kalau ditanya.

## Pakai
Tinggal minta, misalnya: *"buat game horor di rumah sakit tua, pakai panduan make-game"*. Panduan juga tersedia sebagai
prompt. Yang umum: `make-game`, `build-map`, `write-code`, `horror`, `judge`, `blender`.

Skill horor. Masing-masing berisi panduan, kode yang sudah dites (`kit_add` menyalinnya ke proyek), dan checklist uji:

| Skill | Isi |
|---|---|
| `jumpscare` | muka menerjang, jeritan, dan efek di layar; warnanya bisa hitam atau dimatikan |
| `horror-ai` | monster yang melihat, mendengar, mencari, dan mengejar |
| `scare-director` | kapan menakuti dan kapan diam |
| `sfx-vfx` | suara, lampu, kabut, guncangan |
| `level-puzzle` | kunci, pintu, ending, terbukti tidak bisa buntu |
| `multiplayer-server` | nyawa, ronde, remote yang tahan curang |
| `mobile-performance` | tombol sentuh dan batas lampu |
| `playtest-debug` | pengawas saat Play |
| `cinematic-trailer` | trailer 59 detik, 16:9 dan 9:16, sekali klik |

Panduan lain, tanpa kode, menunjuk ke cuplikan kode di `projects/kursi-turun-lengkap`: `story-endings`, `memory-puzzle`,
`difficulty-balance`, `hide-and-breath`, `set-dressing`, `weather-fog`, `lights-and-radio`, `ghost-animation`, `first-minutes`,
`held-objects-ui`, `old-camera`, `graphics-settings`, `two-languages`, `party-lobby`, `robux-shop`, `achievements`, `easter-eggs`,
`idle-ending`, `playtest-bot`, `studio-capture`, `compare-versions`, `trailer-fx`, `voice-dubbing`, `blender-film`,
`safe-upload`.

Template `lorong` memakai semuanya di satu lorong dengan satu monster: titik awal yang disarankan untuk game horor.

| Alat | Guna |
|---|---|
| `guide` | panduan kerja langkah demi langkah |
| `project_create` `project_status` `project_check` `project_build` | proyek baru, keadaan, gerbang mutu, berkas `.rbxl` |
| `kit_add` | salin kode skill yang sudah dites; berkasmu tidak pernah ditimpa |
| `model_build` `studio_model` | model Blender dari `models/*.py`, dan pratinjaunya di Studio tanpa mengunggah |
| `sync_start` `sync_stop` | sinkron langsung ke Studio; map yang gagal audit ditahan |
| `map_schema` `map_build` `map_preview` | map dari layout JSON, lengkap dengan audit dan gambar denah |
| `asset_audit` `asset_import` | periksa dan bersihkan model dari luar |
| `studio_audit` `studio_fix` `studio_build` | periksa, perbaiki, dan pasang part di place yang terbuka |
| `studio_text` | cari tulisan yang tidak muat atau saling menimpa, juga saat playtest |
| `studio_inspect` `studio_checkpoint` `studio_undo` `studio_status` | ukur, simpan, kembalikan |
| `quality_report` | penghalang, peringatan, dan apa saja yang BELUM terukur |
| `plugin_install` | pasang plugin roblox-mcp dan Rojo |

## Susunan
```
server/     server MCP (TypeScript, dijalankan langsung oleh Node)
engine/     geometri, pembangun map, pemindai skrip (Luau; kode yang sama jalan di CLI dan Studio)
plugin/     plugin Studio
blender/    pembuat dan pemanggang model
skills/     panduan yang dibaca AI, sebagian dengan kode siap pakai
templates/  kosong, horor (contoh game utuh), lorong (semua skill horor), _common (setelan bersama)
projects/   game buatanmu, ditambah cuplikan contoh yang ditunjuk panduan
```

`projects/kursi-turun-lengkap` dan `projects/trailer-sekolah` berisi cuplikan dari game horor sekolah yang dibuat lewat MCP ini.
Keduanya bukan game utuh dan tidak bisa dibangun. Jangan dihapus selama panduannya masih dipakai: `npm test` memeriksa berkasnya ada.

## Batasan
- Bentuk mesh dan union tidak bisa diaudit; jumlahnya dilaporkan sebagai "tidak diperiksa".
- Pemindai skrip mengenali pola umum, bukan jaminan. Karena itu impor membuang semua skrip secara bawaan.
- `studio_text` hanya mengukur teks yang sedang tampil, dan tidak mengukur tombol prompt bawaan Roblox.
- Model Blender dan darah di layar tampil di Studio tanpa mengunggah. Untuk game yang terbit, model harus diunggah, dan darahnya
  butuh Creator Dashboard > Configure > Settings > Enable Mesh / Image APIs.
- **Hati-hati soal darah.** Gambar darah bisa membuat akun Roblox dimoderasi. Hantu contoh di `templates/lorong` teksturnya berdarah:
  hanya untuk pratinjau lokal, jangan diunggah. Baca `safe-upload` sebelum mengunggah apa pun.
- Belum ada panduan khusus untuk obby, tycoon, simulator, atau RPG, dan belum ada kode siap pakai untuk uang, simpan data, atau tas barang.
- `map_build` memeriksa jalan kaki, bukan lompatan, dan menolak pijakan melayang. Cara menyiasatinya untuk obby ada di `MULAI-DI-SINI.md`.
- Rasa takut, keseruan, dan suara tetap perlu dicoba manusia.
- Jembatan ke Studio hanya mendengarkan di komputer ini (port 34910) dan menolak permintaan dari halaman web, tapi
  program lain di komputer yang sama bisa memakainya.

## Mengembangkan
```powershell
npm run typecheck
npm test                                   # server lewat protokol MCP sungguhan
.tools\bin\lune run engine/tests/run       # mesin geometri dan map
npm run test:live                          # butuh Studio dengan place sekali pakai
node server/dev/call.mjs map_schema         # panggil satu alat langsung dari terminal
```
