---
name: safe-upload
description: mengunggah model dan gambar ke Roblox tanpa membahayakan akun pemiliknya
---
# safe-upload

Aset yang terunggah permanen, dan satu gambar yang dianggap melanggar menghukum AKUN, bukan asetnya. Pernah terjadi: satu gambar
cipratan darah layar penuh (merah, transparan, tanpa orang) mengunci akun pemiliknya beberapa menit sesudah statusnya "Approved".

## Aturan
1. Buat di dalam game kalau bisa: Frame, UIGradient, Part, partikel bawaan (`rbxasset://`). Yang tidak diunggah tidak bisa ditahan.
2. Jangan mengunggah gambar yang isinya hanya darah, luka, atau daging. Penggantinya: tepi layar yang memerah dan berdenyut,
   jelaga, tinta, asap, retakan. Ketakutannya dari bunyi, gelap, dan jeda.
3. Pemilik melihat `preview.png` dan menyetujui NAMA asetnya satu per satu (`unggah-disetujui.json`). "Unggah semua" tidak
   mencakup aset yang baru dibuat sesudahnya.
4. Satu dulu, tunggu, periksa akunnya, baru berikutnya. "Approved" di awal bukan jaminan.
5. Begitu ada penolakan atau `User is moderated`: berhenti, tutup Studio (Studio mengirim paket tekstur sendiri), beri tahu
   pemiliknya. Jangan mengunggah ulang, memecah gambarnya, atau memakai akun lain: itu mengakali moderasi dan memperberat hukumannya.

## Sesudah diunggah
- `AssetService:CreatePlatformContentAsync(part, Enum.AssetType.Model)` dari Edit menerima MeshPart lengkap dengan
  SurfaceAppearance. Simpan ID-nya segera; mengulang berarti aset ganda.
- Tekstur baru tampil beberapa menit sesudahnya. Putih di awal bukan berarti gagal.
- `EditableImage` MATI di game yang baru terbit. Membuatnya berhasil, `WritePixelsBuffer` yang gagal. Bungkus keduanya, dan
  jangan biarkan satu efek menghentikan skrip utama.
- Place pratinjau tidak boleh memakai ID unggahan: Studio akan mengemas dan mengirim teksturnya lagi.

## Checklist uji
- [ ] Tidak ada nama di luar daftar persetujuan yang ikut terkirim.
- [ ] Game dijalankan dari tempat yang sudah terbit, dengan izin Image/Mesh API mati: pemuatan sampai 100%.
- [ ] Kuesioner isi (Content Maturity) diisi jujur: takut, kejutan, dan darah kalau ada.
