---
name: first-minutes
description: memuat, peringatan isi, pembuka, dan penjelasan aturan di menit pertama
---
# first-minutes

Contoh jalan: `projects/kursi-turun-lengkap/src/first/Memuat.client.luau`, `src/client/Pembuka.luau`, `src/client/Panduan.luau`.

## Urutan
1. **Peringatan** di lapisan paling atas: kaget, darah, cahaya berkedip, epilepsi, jantung. Tiga pilihan: lanjut, lanjut dengan silau dan
   guncangan dikurangi, keluar. Pilihan kedua sungguh mengubah setelannya.
2. **Memuat** berjalan di belakangnya, bar kecil di bawah peringatan. Judul besar baru tampil sesudah peringatan dijawab.
3. **Lobi**, lalu **pembuka** lima gambar yang bisa dilewati: di mana, kapan, apa yang terjadi, kenapa kamu di sini.
4. **Penjelasan** satu halaman: empat aturan, satu baris masing-masing, dan semua tombolnya. Bisa dibuka lagi (H).
5. Tujuan pertama yang bisa selesai dalam 30 detik.

## Yang mudah salah
- Dua `ScreenGui` dengan `DisplayOrder` sama: urutannya tidak pasti dan peringatannya tertutup. Beri peringatan urutan tertinggi.
- `ReplicatedFirst:RemoveDefaultLoadingScreen()` dipanggil sesudah layar sendiri tampil, bukan sebelumnya.
- Model berat dibuka satu per satu selama layar memuat, supaya tidak tersendat di tengah malam.
- Tulis tombol setelan dan ganti bahasa di penjelasan. Orang tidak menemukannya sendiri.

## Checklist uji
- [ ] Jaringan lambat (skill Roblox `rbx-network-simulator`): peringatan tetap yang pertama terlihat.
- [ ] Orang yang belum pernah main tahu harus ke mana 60 detik sesudah pembuka.
- [ ] Masuk di tengah ronde orang lain tetap mendapat peringatan dan penjelasan.
