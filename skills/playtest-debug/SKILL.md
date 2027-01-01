---
name: playtest-debug
description: mengawasi playtest: galat, monster macet, softlock, dan respawn rusak
---
# playtest-debug

Pengawas berjalan selama Play di Studio dan menulis apa yang salah: monster macet, pemain jatuh atau mati berulang, tujuan yang
tak terjangkau, galat server.

## Pasang
```lua
Pengawas.mulai({
	tagMonster = "Monster",
	hidup = hidup,
	bersembunyi = function(player) return player:GetAttribute("Sembunyi") ~= nil end,
	tujuan = function() return "kunci", posisiKunci end, -- yang harus didatangi sekarang
})
```
Baca hasilnya dari atribut Workspace `LaporanUji`. Di luar Studio modul ini tidak melakukan apa-apa.

## Urutan uji satu putaran
1. `project_check` lolos.
2. Play. Tunggu 10 detik; bagian awal sering masih gelap karena memuat.
3. **Diam** 60 detik di titik hidup. Banyak bug hanya kelihatan di sini.
4. Main sampai menang, lalu sampai kalah.
5. Konsol Studio, atribut `LaporanUji`, dan statistik fps (Shift+F5).
6. Tangkapan layar setinggi mata, bukan dari atas.

## Membandingkan dua versi lewat gambar
Kualitas grafis Studio berubah sendiri selama playtest, jadi versi yang sama bisa tampak datar atau bagus. Setelah game jalan,
kunci dari Client, tunggu 6 detik, dan baca lagi nilainya saat memotret:
```lua
settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
```
Kunci yang dipasang sebelum Play kembali ke Automatic. Pakai kamera dan ukuran jendela yang sama, lalu kembalikan ke nilai awal.

## Mencari penyebab
Ulangi dulu sampai pasti. Tulis dugaan yang bisa dibantah, lalu ukur satu hal yang membedakannya. Catatan waktu
(`detik, keadaan, jarak`) lebih berguna daripada sepuluh `print`. Perbaiki di sebab, lalu tambahkan tes yang gagal tanpa
perbaikan itu.

- Hanya rusak di server asli: jangan mulai dari Studio. Ambil bukti dari Developer Console server itu dulu.
- Tes lolos, game rusak: tes biasanya melewatkan pengirim di klien. Jalankan tiap aksi sekali lewat klien sungguhan.
- Rusak di pemakaian kedua: pakai tiap benda 5 kali atau lebih, termasuk sesudah hidup lagi dan sesudah ganti benda.
- Tombol Pause Studio tidak menghentikan skrip dan `Heartbeat`; pakai breakpoint.

## Checklist uji
- [ ] Sengaja jepit monster di antara dua meja: laporan menyebut macet.
- [ ] Hapus kunci dari map: laporan menyebut tujuan tak terjangkau.
- [ ] Buat `error()` di server: tercatat.
- [ ] Game sehat, 5 menit: laporan kosong.
