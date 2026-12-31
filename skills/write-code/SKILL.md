---
name: write-code
description: susunan dan aturan kode Luau, server yang memutuskan, logika murni yang bisa dites
---
# Menulis kode

Pengetahuan API Roblox cepat basi. Sebelum memakai API mesin, panggil `get_best_practices` dan skill yang cocok
dari Roblox Studio MCP. Jangan mengandalkan ingatan.

## Susunan
```
src/shared/Config.luau     semua angka penyetelan
src/server/Logic/          aturan main MURNI: tanpa game:GetService, tanpa task.wait, tanpa os.clock
src/server/Main.server.luau  menghubungkan Logic ke Roblox
src/client/                suara, cahaya, UI
tests/*.spec.luau          tes untuk Logic
```
Logic menerima waktu dan pengacak sebagai argumen, lalu mengembalikan daftar kejadian. Karena itu satu ronde
sepuluh menit bisa disimulasikan ratusan kali dalam sedetik.

## Aturan
- Klien hanya mengirim niat. Server memeriksa tipe, jarak, dan laju setiap RemoteEvent.
- Jangan kirim rahasia ke klien (siapa pengkhianatnya, jawaban yang benar). Pemain bisa membacanya.
- Kenali benda di map lewat tag CollectionService, bukan jalur nama.
- Kejadian penting lewat RemoteEvent; hanya posisi yang terus diperbarui boleh lewat UnreliableRemoteEvent.
- Umpan balik untuk aksi pemain sendiri dimainkan lokal, tanpa menunggu server.
- Tiap Connect, Instance, dan thread punya saat berakhir yang jelas.
- Setiap teks harus muat di bidangnya: `TextWrapped` + `AutomaticSize.Y` untuk kalimat, `TextScaled` +
  `UITextSizeConstraint` untuk judul. Jangan memecah kalimat dengan tangan.
  Teks yang harus satu baris (sandi, angka, nama tombol) pakai `TextWrapped = false`, supaya `studio_text` melaporkannya
  kalau tidak muat, bukan diam-diam terbelah. Uji dengan isi terpanjang yang mungkin.
  Simbol di luar font (●, panah, emoji) diukur kurang tepat oleh Roblox; beri ruang lebih dan periksa lewat tangkapan layar. Buktikan dengan `studio_text`
  (mode Client saat playtest), juga di ukuran layar ponsel.
- `--!strict` di semua file. Komentar menjelaskan alasan, bukan mengulang kode.

## Tes yang wajib ada
- Ronde penuh oleh pemain yang bermain benar: menang.
- Ronde penuh oleh pemain yang diam, dan oleh pemain yang selalu memilih jawaban sama: kalah.
- Setiap keputusan bisa dinalar dari informasi yang benar-benar diterima pemain.

Jalankan `project_check` setelah tiap perubahan. Tes yang gagal diperbaiki di kodenya; ubah tesnya hanya kalau
harapannya memang keliru, dan jelaskan kenapa.

## Memakai map
Lampu dengan tag `FlickerLight` punya anak `Cahaya` (Light). Lampu ruangan bernama `RoomLight` dengan atribut `Room`.
Rumah bertag `Rumah` dengan atribut `RumahId`, `Nama`, `Kosong`.
