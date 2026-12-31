---
name: robux-shop
description: donasi, papan donatur, dan hidup lagi dengan Robux tanpa nota yang hilang atau terhitung dua kali
---
# robux-shop

Contoh jalan: `projects/kursi-turun-lengkap/src/server/Toko.luau`, `src/server/Logic/Nota.luau` (murni, ada tesnya), `src/client/TokoLayar.luau`.

## Sebelum menulis kode
- Membuat produk di akun pemilik butuh izin pemilik. Tulis harganya di Config dengan `id = 0`; yang 0 tidak dijual dan tombolnya tidak muncul.
- Donasi tidak memberi keuntungan apa pun. Tulis itu di papannya.
- Hidup lagi adalah pilihan sesudah mati, tidak pernah syarat menang. Jangan menakuti anak supaya membeli.

## Nota
```lua
MarketplaceService.ProcessReceipt = function(nota)
	-- simpan dulu (UpdateAsync, tolak PurchaseId yang sama), baru:
	return Enum.ProductPurchaseDecision.PurchaseGranted
	-- gagal menyimpan atau produk tak dikenal: NotProcessedYet; Roblox akan mengirimnya lagi
end
```
- Satu-satunya tempat `ProcessReceipt`. Dua modul yang memasangnya saling menimpa.
- Baca skill Roblox `rbx-process-receipt-misuse` sebelum menulis atau mengubahnya.
- Beli untuk teman: simpan sasarannya di server saat tombol ditekan, jangan percaya klien. Teman keburu keluar = jadi cadangan pembeli.
- Papan donatur memakai `OrderedDataStore`, diperbarui tiap 90 detik, bukan tiap pembelian.

- Di Studio tanpa akses API, `GetDataStore` berhasil tapi membacanya gagal. Pindah ke catatan sementara kalau pembacaan
  pertama gagal, atau semua pembelian uji ditolak.

## Checklist uji
- [ ] Nota yang sama dua kali: dihitung sekali.
- [ ] Simpan gagal: jawabannya `NotProcessedYet`.
- [ ] Lembar donasi tertutup sendiri saat pemain menjauh atau malam dimulai, dan promptnya tidak tampil selama lembarnya terbuka.
- [ ] Pembelian sungguhan hanya bisa diuji di game terbit; laporkan sebagai belum diuji sampai saat itu.
