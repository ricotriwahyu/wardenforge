---
name: multiplayer-server
description: peristiwa dan status pemain yang diputuskan server, tahan curang, mati, dan keluar mendadak
---
# multiplayer-server

Server memegang kebenaran: siapa hidup, siapa bersembunyi di mana, kapan ronde selesai. Klien hanya meminta.

## Pasang
```lua
Gerbang.terima(Remotes.Lari, { "boolean" }, { perDetik = 6, puncak = 10 }, hidup, function(player, nyala)
	lari[player] = nyala or nil
end)

local peserta = Peserta.new({ nyawa = 3, jedaHidup = 4 })
peserta:masuk(player.UserId, os.clock()) -- setelah Player.Presence = Connected
for _, k in peserta:langkah(os.clock()) do
	-- k.jenis: "hidupkan" | "gugur" | "kalah" | "kosong"
end
```

Tambahan pilihan di aturan `Peserta`: `sekarat` (detik; `peserta:tarik` pertama melukai, yang kedua mematikan) dan `tungguGugur`
(detik menunggu nyawa cadangan sebelum ronde berakhir). Lobi: `party-lobby`. Robux: `robux-shop`.

## Aturan
- Satu remote, satu `Gerbang.terima`. Tipe diperiksa, laju dibatasi, pemain mati ditolak.
- Klien tidak pernah mengirim hasil ("aku ambil kunci"), hanya niat. Jarak diperiksa server lewat `ProximityPrompt`.
- Semua tabel per pemain dibersihkan di `PlayerRemoving`.
- Tunggu `Player.Presence`, bukan hanya `PlayerAdded`: pemain bisa masih memuat atau menonton iklan.
- Nyawa dihitung sekali per kematian walau dua sumber melapor bersamaan; `Peserta` yang menjaganya.

- Batas angka di pemeriksa remote harus memuat UserId (di atas 1e9). Batas 1 juta menolak semua pemain sungguhan
  tanpa pesan apa pun, dan tidak ketahuan dari tes yang memakai id 1 dan 2.
- Muncul bersama di halaman: berjejer ke samping. Berbaris ke belakang membuat punggung teman menutup layar.

- Urutan `RemoteEvent` terjaga, tetapi tidak terhadap atribut, properti, atau `RemoteFunction`. Kirim data yang berhubungan dalam satu remote.
- Tabel berkunci campuran rusak di jalan, dan `nil` di tengah memotongnya. Kirim larik rapat atau kamus berkunci teks.
- `UnreliableRemoteEvent` membuang pesan di atas 1000 byte dan tidak berurutan.

## Menguji berdua tanpa orang kedua
Dari plugin atau konsol di Edit: `StudioTestService:ExecuteMultiplayerTestAsync(2, "uji")` di dalam `task.spawn`. Satu server
dan dua klien terbuka, dan ketiganya muncul di `list_roblox_studios`: tombol, kode, dan tangkapan layar bekerja di tiap klien.
Di server `AddPlayers(1)` untuk yang datang telat dan `EndTest()` untuk selesai; di klien `LeaveTest()` untuk yang pergi.
Tiap klien memakan 2 sampai 3 GB; dua sudah cukup untuk hampir semua kesalahan.

## Checklist uji
- [ ] Dua klien: satu gugur, temannya menghidupkan; yang hidup kembali bisa bergerak.
- [ ] Dua klien: satu keluar saat bersembunyi, lemarinya bisa dipakai lagi.
- [ ] Satu pemain mati total, yang lain tetap bisa menang.
- [ ] Masuk di tengah ronde: dapat tujuan yang benar.
- [ ] Remote dikirimi tipe salah dan 100 kali per detik: tidak ada galat, tidak ada efek.
- [ ] Semua keluar: ronde berhenti, monster berhenti.
