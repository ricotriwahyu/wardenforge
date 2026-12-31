---
name: difficulty-balance
description: mode mudah, normal, susah dan angka kejar-kejaran yang terbukti adil lewat simulasi
---
# difficulty-balance

Contoh jalan: `Config.Mode` di `projects/kursi-turun-lengkap/src/shared/Config.luau`, `tests/seimbang.spec.luau`, `tests/horror-ai.spec.luau`.

## Angka yang harus berhubungan
| Hubungan | Kenapa |
| --- | --- |
| jalan (12) < kejar hantu (16,5) < lari (18,5) | lari menolong, tapi tenaganya habis dalam 7 detik |
| tenaga x selisih laju > jarak ke tempat sembunyi terdekat | selalu ada satu jalan keluar |
| waktu ia mencari < napas pemain | sembunyi dengan benar harus berhasil |
| waktu kalah > waktu pemain yang bermain benar x 1,3 | tegang tanpa mustahil |

## Mode
Mode adalah pengali di atas angka normal, dalam SATU tabel. Jangan menulis `if mode == "susah"` di modul lain.
- Mudah menambah kejelasan (merah selalu merah, baca dua kali), bukan hanya nyawa.
- Susah mengurangi waktu dan kepastian, bukan membuat petunjuknya bohong.
- Pasang batas bawah: laju kejar di mode susah tetap di bawah laju lari.

## Buktikan
Simulasikan satu malam penuh dengan modul murni: pemain teliti menang di semua mode, pemain yang asal menekan kalah, yang diam kalah.
Tangga persentase menangnya harus turun dari mudah ke susah.

## Peta untuk kabur
Tiap ruangan punya dua jalan keluar atau satu tempat sembunyi. Putaran (lorong yang menyambung kembali) lebih baik daripada jalan buntu.

## Checklist uji
- [ ] Tes simulasi untuk ketiga mode.
- [ ] Orang sungguhan di mode normal: mati sekali atau dua kali di malam pertama, bukan nol dan bukan sepuluh.
