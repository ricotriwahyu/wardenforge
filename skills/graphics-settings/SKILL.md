---
name: graphics-settings
description: setelan mutu, silau, dan guncangan yang sungguh mengubah permainan
---
# graphics-settings

Contoh jalan: `projects/kursi-turun-lengkap/src/client/Setelan.luau`, `src/client/Kualitas.luau`, `src/server/Setelan.luau`.

| Setelan | Nilai | Yang berubah |
| --- | --- | --- |
| Mutu | otomatis, rendah, sedang, tinggi | jumlah lampu menyala dan berbayangan, partikel hujan dan kabut |
| Silau | ya, tidak | kilat petir, kedip lampu, putih saat kaget |
| Guncangan | ya, tidak | goyang kamera |
| Butir kamera | ya, tidak | derau, garis, dan pita meleset |

- Simpan sebagai atribut pemain (`SetMutu`, `SetSilau`, ...). Modul lain membaca atributnya; tidak ada yang memanggil modul setelan.
- Otomatis mengikuti fps yang diukur, naik pelan dan turun cepat, supaya tidak bolak-balik.
- Lampu terdekat saja yang menyala. Senter, tanda keluar, dan benda penting bertag `LampuPenting` tidak pernah dimatikan.
- Ikuti juga `GuiService.ReducedMotionEnabled` tanpa diminta.
- Nilai yang datang terlambat dari DataStore tidak menimpa yang baru saja diubah pemain.

## Checklist uji
- [ ] Buka dengan menekan tombolnya sungguhan, di lobi dan di tengah permainan, lalu klik tiap barisnya. Melihat tulisannya saja tidak cukup.
- [ ] Tiap nilai dilihat bedanya di tangkapan layar yang sama.
- [ ] Mutu rendah: masih terlihat jalan dan monster; tidak boleh jadi keuntungan (kabut tidak hilang).
- [ ] Silau dimatikan: tidak ada satu pun kilat penuh layar, termasuk di ending.
