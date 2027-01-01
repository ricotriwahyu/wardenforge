# WardenForge: panduan untuk agen AI

Alat untuk membuat game Roblox dari prompt: server MCP `roblox-mcp`, plugin Studio, dan 44 panduan (skill). Game disimpan sebagai berkas di
`projects/<nama>`, disinkronkan ke Studio dengan Rojo, dan diaudit SEBELUM masuk Studio. Balas dalam bahasa yang dipakai
pemiliknya, singkat, tanpa istilah yang tidak dijelaskan. Panduan manusianya `MULAI-DI-SINI.md`.

## Isi folder
| Folder | Isi |
|---|---|
| `server/` | server MCP (TypeScript, langsung dijalankan Node 24+). Daftar alat: `server/src/index.ts` |
| `engine/` | pembangun map, audit geometri, pemindai skrip (Luau) |
| `plugin/` | plugin Studio untuk semua alat `studio_*` |
| `blender/` | pembuat model dan bake tekstur, dipakai `model_build` |
| `skills/` | `skills/<nama>/SKILL.md`; sebagian punya `code/` siap salin |
| `templates/` | `kosong` (semua genre), `horor` (contoh utuh), `lorong` (semua kode horor), `_common` |
| `projects/` | game baru masuk sini. `kursi-turun-lengkap` dan `trailer-sekolah` hanya cuplikan yang dirujuk panduan: jangan dihapus, jangan dibangun. `rumah-sakit-contoh` map horor utuh untuk ditiru: jalankan `model_build` tiap model di `models/` dulu, baru `map_build` |

## Pasang dan periksa (Windows, dari akar folder)
```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Blender tidak -BlenderMcp tidak
npm run typecheck
npm test
.tools\bin\lune run engine/tests/run
```
Blender: ulangi setup dengan `-Blender ya`. Butuh sekitar 400 MB, jadi tanya pemilik dulu. `npm run test:live` mengubah place yang terbuka di
Studio; pakai hanya dengan place sekali pakai. Tanpa klien MCP, satu alat bisa dipanggil dari terminal:
`node server/dev/call.mjs project_status`.

## Alat, menurut urutan pakai
| Alat | Guna |
|---|---|
| `project_status` | keadaan toolchain, proyek, sinkron, Studio, Blender. Pertama kali dipanggil kalau ada yang aneh |
| `guide` | membaca panduan: `topic`, dan `part` kalau panduannya punya bagian |
| `project_create` | proyek baru dari template |
| `kit_add` | menyalin kode dan tes skill ke proyek; berkas yang sudah ada tidak ditimpa |
| `map_schema` | format layout map dan daftar potongan; baca sebelum menulis `maps/map.json` |
| `map_build` | layout jadi part, lalu diaudit. Yang gagal tidak ditulis |
| `map_preview` | gambar denah tanpa Studio |
| `asset_audit`, `asset_import` | periksa, lalu masukkan model dari luar; semua skripnya dibuang |
| `model_build` | model dari `models/<nama>.py` lewat Blender |
| `project_check` | gerbang: map, format, lint, tipe, tes. Jalankan sesudah tiap perubahan |
| `plugin_install` | sekali saja; Studio harus dibuka ulang sesudahnya |
| `sync_start`, `sync_stop` | sinkron langsung ke Studio; di Studio tekan Connect di plugin Rojo |
| `studio_status` | jendela Studio yang tersambung |
| `studio_audit`, `studio_inspect` | periksa geometri; hitung part, lampu, skrip mencurigakan |
| `studio_fix`, `studio_build` | perbaiki atau pasang part langsung di place. Jangan untuk part milik Rojo: ubah layoutnya |
| `studio_model` | pratinjau model Blender tanpa mengunggah |
| `studio_text` | tulisan yang tidak muat atau bertumpuk; mode `Client` saat playtest |
| `studio_checkpoint`, `studio_undo` | simpan, kembalikan, batalkan |
| `project_build` | berkas `.rbxl`; `preview_models: true` untuk place pratinjau |
| `quality_report` | penghalang, peringatan, dan yang BELUM terukur |

Server ini tidak bisa playtest, tangkapan layar, atau menekan tombol. Itu tugas MCP resmi Roblox Studio, kalau tersambung. Pengetahuan API
Roblox cepat basi: sebelum memakai API mesin, baca skill dan praktik terbaik dari MCP resmi itu, atau dokumentasi Roblox.

## Memilih skill
1. Selalu mulai dari `guide` dengan topik `make-game`: isinya urutan kerja dan tabel semua skill. Tanpa MCP, baca `skills/make-game/SKILL.md`.
2. Baca hanya skill yang dibutuhkan tahap itu, tepat sebelum mengerjakannya. Baca panduannya dulu, baru `kit_add`.
3. Semua genre: `build-map`, `write-code`, `judge`, `make-it-matter`, `multiplayer-server`, `mobile-performance`, `playtest-debug`, `playtest-bot`, `first-minutes`,
   `safe-upload`.
4. Khusus horor: `horror`, `horror-ai`, `scare-director`, `jumpscare`, `ghost-animation`, `hide-and-breath`, `memory-puzzle`, `old-camera`,
   `easter-eggs`, `idle-ending`, `trailer-fx`. Jangan menularkan gaya horornya ke genre lain.

## Memulai genre selain horor
Tidak ada skill khusus obby, tycoon, simulator, RPG, balapan, atau pertarungan, dan tidak ada kode siap pakai untuk uang, tas
barang, misi, atau hewan peliharaan. Katakan itu, lalu buat sendiri:
1. Tulis `DESAIN.md` satu halaman di proyeknya (langkah 1 `make-game`).
2. `project_create` dengan template `kosong`, lalu `project_check` harus lolos sebelum ada perubahan.
3. `kit_add` skill `multiplayer-server`, `mobile-performance`, `playtest-debug`; tambah `level-puzzle` untuk kunci, pintu, tujuan, checkpoint.
   `sfx-vfx` kodenya umum, tapi katalog suaranya seram: ganti isinya.
4. Tulis aturan inti sebagai modul murni di `src/server/Logic` dengan tes simulasi, sebelum map dan UI. Untuk ekonomi: buktikan berapa menit
   sampai tiap upgrade.
5. Map paling kecil yang memuat aturan inti, lalu UI, lalu playtest satu putaran penuh.

Obby: `map_build` menolak part yang melayang dan hanya memeriksa jalan kaki, bukan lompatan. Beri tiang sampai tanah, atau buat pijakannya
lewat skrip dari satu tabel, dengan tes jarak lompat.

## Sebelum bilang selesai
- [ ] `project_check` lolos dan `quality_report` tanpa penghalang.
- [ ] Satu putaran penuh dimainkan di Studio sampai menang dan sampai kalah; konsol tanpa galat; putaran kedua juga bersih.
- [ ] `studio_text` mode `Client` 0 temuan di layar desktop dan HP, saat semua teksnya tampil.
- [ ] Tiap tombol ditekan dengan masukan sungguhan (tombol, klik, sentuh), bukan dengan memanggil fungsinya.
- [ ] Laporan memisahkan yang lulus, yang gagal, dan yang BELUM diuji.

## Aturan yang dibayar mahal
- **Jangan mengunggah apa pun ke Roblox** (gambar, model, suara, place) sebelum pemilik melihat gambarnya dan menyetujui NAMA asetnya satu per
  satu. "Unggah semua" tidak mencakup aset yang dibuat sesudahnya. Baca `safe-upload`.
- **Tidak ada gambar darah atau luka.** Satu gambar saja bisa membuat akun pemiliknya dihukum. Hantu bawaan di
  `templates/lorong/generated/models` berdarah: hanya untuk pratinjau lokal, jangan diunggah.
- Ditolak moderasi: berhenti dan beri tahu pemilik. Jangan mencoba lagi atau memakai akun lain.
- Place `-pratinjau.rbxl` tidak boleh diterbitkan.
- Server yang memutuskan; klien hanya mengirim niat. Periksa tipe, jarak, dan laju tiap remote.
- Jangan bilang sesuatu bekerja kalau belum diuji. Suara, rasa seru, HP sungguhan, simpan data, dan pembelian butuh manusia atau game terbit.
- Jangan menutup Studio atau menghapus berkas yang bukan buatanmu tanpa izin.
