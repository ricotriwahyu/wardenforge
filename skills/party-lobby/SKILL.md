---
name: party-lobby
description: halaman depan tempat pemain berkumpul, memilih mode, lalu berangkat sendiri atau berempat
---
# party-lobby

Contoh jalan: `projects/kursi-turun-lengkap/src/server/Lobi.luau`, `src/server/Regu.luau` (murni, ada tesnya), `src/client/LobiLayar.luau`.

## Alur
memuat → peringatan → lobi → siap → pembuka → main → ending → lobi

- Sendiri: lewat gerbang. Bersama: masuk satu lingkaran, semua menekan siap, hitung mundur. Keluar lingkaran membatalkan siap.
- Lobinya bagian dari dunia game (halaman depan sekolah), bukan menu. Papan ending dan papan donatur dipasang di temboknya.
- Server umum hanya lobi. Tiap regu dipindah ke server pesanan (`TeleportOptions.ShouldReserveServer`), lalu dipulangkan sesudah ending.
- Pilihan mode milik regunya, dan ditampilkan sebelum berangkat.

## Yang mudah terlewat
- Prompt malam ("Pulang" di gerbang) masih muncul di lobi. Beri tiap prompt tanda miliknya lobi atau malam dan saring di satu tempat.
- Teleport, server pesanan, dan voice hanya bekerja di game yang sudah terbit. Di Studio jalankan keduanya di satu server, dan katakan itu
  kepada pemilik: bagian ini belum terbukti sampai terbit.
- Tunggu anggota yang masih memuat, tapi ada batasnya.

## Checklist uji
- [ ] Sendiri, dan berdua sampai berempat (Test > Clients and Servers).
- [ ] Satu orang keluar di tengah hitungan: hitungannya berhenti.
- [ ] Sesudah ending semua kembali ke lobi dengan keadaan bersih.
