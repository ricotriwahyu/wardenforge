---
name: playtest-bot
description: bot yang menamatkan game sampai tiap ending hanya dengan yang terlihat pemain
---
# playtest-bot

Contoh jalan: `projects/kursi-turun-lengkap/tools/bot.luau` (botnya) dan `tools/pasang-bot.luau` (menanamnya hanya di place pratinjau).

## Aturan main bot
- Hanya memakai yang terlihat pemain: tulisan di papan, prompt yang muncul, angka di dinding. Kalau ia membaca data server, ia tidak
  membuktikan apa pun tentang petunjuknya.
- Menekan prompt sungguhan (`InputHoldBegin`, tunggu `Triggered`). Prompt yang tidak bisa ditekan adalah temuan.
- Mencatat tiap langkah dengan detiknya; baris berawalan `!` gagal. Berhenti di kegagalan pertama yang membuat sisanya percuma.
- Satu parameter: ending yang dituju. Jalankan semuanya sebelum rilis.
- Kalau aturan game berubah, botnya ikut berubah pada hari yang sama. Bot yang membaca cara lama melaporkan lulus yang palsu.

## Kait uji, hanya di Studio
```lua
if RunService:IsStudio() then
	-- server: BindableFunction "Uji" untuk melompat babak, memicu ending, memadamkan lampu
	-- klien: atribut workspace "UjiAdegan" = "tuyul" memainkan satu adegan
end
```

## Jebakan alat
- `require` dari `execute_luau` membuat SALINAN KEDUA modulnya: keadaan sendiri, GUI sendiri, layar hitam sendiri. Modul murni aman
  di-`require`; yang punya layar atau keadaan harus lewat atribut atau remote.
- Kamera orang pertama menimpa `CFrame` yang kamu tulis. Pasang `CameraType` Scriptable selama menekan, lalu kembalikan.
- Matikan mata hantunya (`MonsterButa`) untuk menguji alur; hidupkan lagi untuk menguji seram dan imbangnya.
- Jangan menutup jendela Studio yang sedang dimainkan pemilik. Buka jendela kedua dan catat PID-nya.

## Checklist uji
- [ ] Tiap ending tercapai tanpa baris `!`.
- [ ] Konsol bersih sesudahnya.
- [ ] Ronde kedua di server yang sama juga tamat: yang paling sering rusak adalah pembersihan.
