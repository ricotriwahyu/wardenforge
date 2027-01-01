---
name: save-data
description: "menyimpan kemajuan pemain tanpa hilang, dobel, atau tertukar"
---
# save-data

Simpan sesedikit mungkin: ending yang terbuka, setelan, pembelian. Keadaan ronde tidak disimpan.

## Pola
- Kunci memuat UserId, misalnya `pemain_123`, supaya permintaan hapus data bisa otomatis.
- Muat di `pcall`. Gagal memuat berarti JANGAN menyimpan untuk pemain itu; menyimpan data kosong menghapus kemajuannya.
- `UpdateAsync` untuk mengubah. Fungsinya bisa dijalankan ulang: harus murni, tanpa memberi hadiah dan tanpa menunggu.
- Simpan berkala, saat keluar, dan di `BindToClose`. Saat tutup, simpan semua pemain BERSAMAAN; server hanya menunggu 30 detik.
- Beri nomor versi pada datanya dan fungsi pemindah dari versi lama.
- Pakai pustaka penguncian sesi yang terawat kalau ada barang yang bisa ditukar atau dibeli.

## Jebakan
| Gejala | Sebab | Perbaikan |
|---|---|---|
| Koin dobel | hadiah diberikan di dalam `UpdateAsync` | beri hadiah setelah ia kembali |
| Dilaporkan gagal tetapi masuk | gagal berarti jawabannya tidak sampai | beri id operasi, baca ulang sebelum mengulang |
| Data pemain sungguhan berubah saat uji | akses API Studio memakai penyimpanan asli | game uji terpisah, atau nama penyimpanan lain di Studio |
| Seluruh penyimpanan gagal | satu nilai rusak: NaN, Instance, teks bukan UTF-8 | periksa tiap nilai sebelum menyimpan |
| Permintaan antre lalu hilang | terlalu sering | gabungkan tulisan, periksa anggaran permintaan |
| Pembelian hilang | pencatatan dan pemberian terpisah | catat `PurchaseId` dan hadiahnya dalam satu tulisan. Lihat `robux-shop` |

## Checklist uji
- [ ] Keluar lalu masuk lagi cepat: data utuh.
- [ ] Penyimpanan dibuat gagal: game tetap jalan dan data lama tidak tertimpa.
- [ ] Data versi lama terbuka di versi baru.
- [ ] Server ditutup dengan semua pemain di dalam: semua tersimpan.

Sebagian jebakan dirangkum dari roblox-brain karya TabooHarmony (lisensi MIT), ditulis ulang. Angka batas bisa berubah; cek dokumentasi Roblox.
