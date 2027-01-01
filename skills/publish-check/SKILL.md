---
name: publish-check
description: "pemeriksaan sebelum dan sesudah game terbit"
---
# publish-check

Menerbitkan dan mengunggah selalu butuh izin pemilik, tiap kali. Aset satu per satu: `safe-upload`.

## Sebelum
- `project_check` lolos, `quality_report` tanpa penghalang, satu ronde penuh tanpa galat di konsol.
- Tidak ada jalur berkas lokal di gambar atau suara; semuanya `rbxassetid://`, dan asetnya milik akun atau grup yang sama dengan gamenya.
- Tanda uji dimatikan: `DebugMonster`, `MonsterButa`, hadiah gratis, tombol lompat ronde.
- Tulisan buatan pemain disaring dengan `TextService`. Kuesioner rating diisi jujur sesuai isi terbaru.
- Simpan cap versi: atribut Workspace berisi tanggal bangunan, tampilkan kecil di menu setelan.

## Jebakan
| Gejala | Sebab | Perbaikan |
|---|---|---|
| Sudah diperbaiki, pemain masih kena | menyimpan bukan menerbitkan, dan server lama masih hidup | terbitkan, mulai ulang server, cek cap versinya |
| Perbaikan hilang lagi | jendela Studio lama menimpa versi baru | tutup jendela lama tanpa menyimpan |
| Gambar kosong di server asli | berkas lokal, belum lolos moderasi, atau aset dibatasi | cek dari akun yang bukan pemilik |
| Hanya rusak di server asli | Studio menjalankan server dan klien di satu mesin | baca Developer Console server asli, tambah catatan terarah |

## Sesudah
- [ ] Masuk lewat tombol Play biasa, bukan Studio: satu ronde selesai.
- [ ] Dua pemain di HP sungguhan.
- [ ] Laporan galat dibaca setelah satu jam dan setelah satu hari.
- [ ] Versi sebelumnya diketahui nomornya, kalau perlu dikembalikan.

Sebagian jebakan dirangkum dari roblox-brain karya TabooHarmony (lisensi MIT), ditulis ulang. Angka batas bisa berubah; cek dokumentasi Roblox.
