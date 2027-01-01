---
name: security
description: "jebakan curang: remote, prompt, hadiah, admin, dan apa yang bisa dibaca pemain"
---
# security

Anggap klien milik penyerang. Ia bisa mengirim apa pun, kapan pun, dan membaca semua yang direplikasi. Modul remote: `multiplayer-server`.

## Jebakan
| Gejala | Sebab | Perbaikan |
|---|---|---|
| Hadiah diklaim berkali-kali | kunci tabel dari klien: `2`, `"2"`, `"02"` jadi tiga entri | periksa tipe dan bilangan bulat, cari di daftar server, pakai id milik server |
| Angka lolos pemeriksaan | NaN tidak sama dengan apa pun, inf melewati batas | `n == n` dan `math.abs(n) < batas` |
| Prompt aktif dari jauh atau saat dimatikan | jarak, `Enabled`, dan `HoldDuration` bisa diubah di klien; `ClickDetector` tidak diperiksa sama sekali | server memeriksa jarak, keadaan, dan jeda sendiri |
| Server macet menunggu | `InvokeClient` tidak pernah kembali | jangan dipakai; kirim `RemoteEvent` |
| Jawaban teka-teki bocor | ada di ReplicatedStorage atau LocalScript | jawaban dan urutan tetap di ServerScriptService atau ServerStorage |
| Perintah admin dipakai orang lain | status admin dikirim klien | cek `UserId` di server tiap panggilan, tolak kalau pemeriksaannya gagal, catat |
| `Touched` memberi hadiah palsu | pemilik jaringan bisa memicunya | hadiah dari pemeriksaan posisi di server |
| Pemain jujur kena ban | satu ukuran dianggap bukti | kumpulkan beberapa tanda berbeda, catat dulu, baru batasi |
| Model gratis membawa skrip | keterangan toko bukan bukti | `asset_audit`, baca hierarkinya |

## Checklist uji
- [ ] Tiap remote dikirimi `nil`, NaN, tabel, dan teks panjang: ditolak tanpa galat.
- [ ] Tiap aksi dikirim 100 kali per detik: efeknya tetap sekali.
- [ ] Prompt dipicu dari ujung map: ditolak.
- [ ] Cari kata sandi dan jawaban di semua yang direplikasi: tidak ada.

Sebagian jebakan dirangkum dari roblox-brain karya TabooHarmony (lisensi MIT), ditulis ulang. Angka batas bisa berubah; cek dokumentasi Roblox.
