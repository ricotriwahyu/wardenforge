# Sumber dan cakupan

Make It Matter menggabungkan tujuh skill menjadi satu panduan. Aturan yang tumpang tindih digabung, ditulis ulang dan disusun kembali; pertentangan diputuskan dengan mendahulukan tugas pengguna, ketepatan, keamanan dan akses. Ini saduran, bukan bundel: proyek asalnya tetap menjadi rujukan untuk alat masing-masing.

| Sumber pada revisi yang ditinjau | Lisensi | Masuk ke mana |
|---|---|---|
| [Anti-AI-Slop Writing](https://github.com/jalaalrd/anti-ai-slop-writing/tree/63255f9bbb75a265dc5786a04535cd033f487756) | MIT, tertulis di README-nya; arsipnya tidak punya berkas lisensi terpisah | `writing.md`: daftar kata, ritme, format kanal, suara |
| [Stop Slop](https://github.com/hardikpandya/stop-slop/tree/8da1f030185bdfe8471220585162991eaeb970e9) | MIT | `writing.md`: frasa, struktur, skor lima bagian, contoh perbaikan |
| [Unslop UI](https://github.com/felipebasurto/unslop-ui/tree/073666a5afcfdf64d9ad890cbc4ed2d7681a3594) | MIT | `ui-tells.md`: ciri beserta alasan mempertahankan, grafik, pagar pengaman, laporan |
| [Unslop Anything](https://github.com/erkamyaman/unslop-anything/tree/af91cb5ddb1b68b40909aff86a1167b1db761c35) | MIT | `design.md`, `review.md`, `styles.md`, `platforms.md`, `performance.md` |
| [Impeccable](https://github.com/pbakaus/impeccable/tree/98b3a9d307d5e2477bac5fba66b557c8728bf3ad) | Apache 2.0 dengan NOTICE; diubah dan diringkas di sini | `design.md`, `visual-craft.md`, `review.md`, `platforms.md`, `accessibility.md`, `frontend.md` |
| [Gamedev](https://github.com/Serion89/gamedev/tree/659f968849c692ffe05eb830baa7575e76785d64) | MIT | `games.md`, `games-graphics.md`, `games-recipes.md`, `games-optimization.md` |
| [Ponytail](https://github.com/DietrichGebert/ponytail/tree/c01848810e995f356b91dfcf5d1d24fa8c5dda67) | MIT | `engineering.md` |

**Kredit tangan kedua.** Unslop Anything menyadur triase, arah dan urutan tahapnya dari [Unslop](https://github.com/heydamir/unslop) karya Damir Sokolovsky ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)); `design.md` menulis ulang dan memendekkan bahan itu. Unslop UI mengambil aturan tulisannya dari skill unslop milik Lauren Tan di [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT).

Teks lisensi dan pemberitahuan ada di `licenses/`. Tautan di atas menunjukkan sumber; membaca panduan ini tidak butuh jaringan.

## Pertentangan yang sudah diputuskan

| Sumber berbeda pendapat | Di sini |
|---|---|
| Larang semua em dash, atau boleh satu per 500 kata | Hindari; satu per 500 hanya bila gaya penulisnya sendiri memakainya |
| Larang semua kalimat pasif dan semua keterangan | Pasif bila pelakunya tidak diketahui atau tidak patut disalahkan; keterangan tetap bila mengubah fakta |
| Kata biasa, atau kata yang kurang lazim | Kata biasa |
| Pertahankan rupa yang ada, atau dorong yang khas | Penghalusan mempertahankan; desain ulang dan brief terbuka mendapat arah baru |
| Serif, mode gelap atau satu aksen sebagai ciri generik, atau sebagai gaya | Ciri generik hanya bila brief membiarkannya terbuka dan tidak ada yang menjelaskannya di produk |
| Garis tebal di sisi peringatan: selalu dilarang, atau boleh | Peringatan baru memakai tint, garis penuh atau ikon; gaya yang sudah ada di proyek tetap |
| Tingkat P0 sampai P3, atau tiga tingkat | Tiga tingkat ditambah "Tanya dulu"; paling banyak delapan temuan kecil |
| Selalu bertanya sebelum merancang, atau langsung kerjakan | Brief singkat jalan dengan asumsi yang dinyatakan; kasus berat atau identitas baru menyepakati arah dulu |
| Baris paling sedikit, atau status dan akses lengkap | Baris paling sedikit setelah validasi, pemulihan dan akses tercakup |

## Sengaja ditinggalkan

- Hook, launcher, pemasang, pemindai bawaan, telemetri, akun, server latar dan pengunduh aset. Skill ini teks biasa; `ui-tells.md` punya pola pencarian dan `accessibility.md` punya cuplikan hanya-baca sebagai gantinya.
- Skrip Gamedev untuk menangkap, membandingkan, memotong gambar, memeriksa suara, bake dan pengaturan. Referensi menjelaskan caranya sebagai gantinya.
- Nama perintah, berkas status mode, katalog arah acak dan protokol sunting langsung milik sumber. Minta saja dengan kata biasa.
- Putaran mockup buatan, halaman tinjauan rencana dan skor heuristik Nielsen: diganti arah tertulis dan enam dimensi berskor.
- Ilustrasi di tiap keadaan kosong: bertentangan dengan aturan hiasan.
- Saran kecil atau usang yang tercantum di akhir peta cakupan repositori.
- Daftar kata pembuka per model AI: cepat basi dan tidak membantu pembaca.
- Contoh kode panjang dan daftar vendor yang cepat basi. Referensi menyebut API yang perlu dicari.
- Angka pemasaran dan klaim tolok ukur dari sumber. Nilai resep game tetap membawa label siapa yang mengujinya.
