---
name: idle-ending
description: ending lucu kalau semua pemain diam terlalu lama, hantunya bingung lalu joget
---
# idle-ending

Kalau semua pemain meninggalkan perangkatnya, hantunya mendekat, bingung, lalu joget. Lucu, dan sekaligus membereskan server yang ditinggal.
Contoh jalan: `projects/kursi-turun-lengkap/src/client/Bengong.luau`, `src/server/Logic/Bengong.luau` (murni, ada tesnya), `src/client/Joget.luau`.

## Aturan
- Klien hanya melapor sudah berapa lama tidak ada masukan (tombol, tetikus, stik, sentuhan). Server yang memutuskan.
- Hanya kalau SEMUA yang masih bermain diam. Satu orang yang aktif membatalkannya.
- Beri tegur di dua pertiga waktu ("Masih di situ?"). Di game ini 180 detik, tegur di 120.
- Mati di tengah diam tetap dihitung kalah biasa, bukan ending ini.

## Joget yang pas dengan musik
Ambil ketukan dari `AudioPlayer.TimePosition`, bukan dari `os.clock()`. Suara yang telat dimuat tidak menggeser gerakannya.
```lua
local ketuk = (pemutar.TimePosition - AWAL) * BPM / 60
local ayun = math.sin(ketuk * math.pi)
```
Terangi adegannya. Ending lucu yang gelap tidak lucu.

## Checklist uji
- [ ] Diam sungguhan sampai waktunya, bukan hanya lewat perintah uji.
- [ ] Menekan satu tombol sebelum waktunya membatalkan.
- [ ] Gerakan tetap di ketukan sesudah satu menit.
