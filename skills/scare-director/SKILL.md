---
name: scare-director
description: mengatur kapan dan di mana pemain ditakuti, dengan jeda tenang di antaranya
needs: sfx-vfx
---
# scare-director

Mengatur kapan menakuti dan, lebih penting, kapan diam. Tiap pemain punya irama sendiri: tenang → naik → puncak → lega.

## Pasang
Server memilih, klien menampilkan:
```lua
local sutradara = Sutradara.new(Config.Sutradara, Config.Adegan, function() return angka:NextNumber() end)
for _, k in sutradara:langkah(os.clock(), daftar) do -- tiap 0.5 detik; daftar = { id, zona, progres, dikejar }
	Remotes.Kabar:FireClient(Players:GetPlayerByUserId(k.pemain), "adegan", { id = k.adegan })
end
```
Menambah adegan: satu baris di `Config.Adegan` dan satu fungsi bernama sama di `AdeganTakut`:
```lua
{ id = "sosok", kelas = "besar", zona = { "lorong" }, progresMin = 0.3, jeda = 90, bobot = 2 }
```
`kelas`: `halus` (bisik, kedip), `sedang` (barang jatuh), `besar` (penampakan).

## Aturan yang dijaga kode
- Tidak ada penampakan saat pemain sedang dikejar, atau baru lolos.
- Yang besar didahului beberapa yang halus.
- Dua pemain tidak dikagetkan bersamaan (`jedaServer`).
- Fungsi adegan mengembalikan `false` kalau tempatnya tidak pas; lebih baik batal daripada muncul di depan tembok.

## Adegan sendiri
```lua
AdeganTakut.tambah("tuyul", function() return true end) -- false = dari sini tidak pas, coba lagi nanti
local kena = AdeganTakut.sinar(kamera.CFrame.Position, titik - kamera.CFrame.Position)
```
Pakai `AdeganTakut.sinar` untuk memeriksa terlihat atau tidak. Sinar biasa dari kamera mengenai kepala pemain sendiri, dan tidak ada
satu pun penampakan yang muncul. Penampakan lucu: `easter-eggs`.

`Takut.sekarat(0..1)` menahan detak dan tepi merah walau monsternya sudah jauh; `Takut.denyut()` untuk menggambar jantungnya.

## Menyetel
Seram hilang karena terlalu sering, bukan terlalu jarang. Kalau penguji mulai bercanda, panjangkan `tenang`, jangan menambah
adegan. Jumpscare penuh layar adalah skill `jumpscare`, dan hanya untuk tertangkap.

## Checklist uji
- [ ] Main 10 menit: catat semua adegan; tidak ada dua yang besar berdekatan.
- [ ] Penampakan muncul di ujung pandangan, hilang sebelum didekati.
- [ ] Tidak ada adegan saat dikejar, di lemari, atau di layar hitam.
- [ ] Dua pemain di ruangan sama: adegan milik yang satu tidak terlihat oleh yang lain.
