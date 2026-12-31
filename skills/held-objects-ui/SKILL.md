---
name: held-objects-ui
description: gembok, panel, buku, dan setelan sebagai benda Blender di tangan, bukan menu datar
---
# held-objects-ui

Yang diperiksa dari dekat adalah benda sungguhan di depan kamera, kena cahaya senter yang sama dengan ruangannya.
Contoh jalan: `projects/kursi-turun-lengkap/src/client/Pegang.luau`, `UtakNyata.luau` (gembok dan panel), `Panduan.luau`, `Setelan.luau`.

```lua
local p = Pegang.buat("Gembok", 4.2, 5.4)          -- ukuran yang harus muat, satuan model
p.model("gembok", CFrame.identity)                 -- nil kalau modelnya tidak ada: pakai pengganti
local tombol = p.tombol(CFrame.new(0, 0.4, -0.7), Vector2.new(1.7, 0.5))
local _, kanvas = p.tulisan(CFrame.new(0, 2, -0.1), Vector2.new(4, 2), 100)
p.buka()
```

## Aturan
- Modelnya dari Blender (skill `blender`); tulisannya `SurfaceGui` di depan kertasnya, jadi bisa diterjemahkan.
- Selama memegang sesuatu, atribut `Memegang` menyembunyikan prompt dunia, HUD bawah, dan menu lobi. Satu benda pada satu waktu.
- Ukur tulisan dengan `studio_text` di layar lebar dan di HP tegak, dalam semua bahasa. Tulisan tidak boleh melewati kertasnya.
- Subtitle turun ke bawah benda, pencapaian di pojok kanan bawah. Tidak ada yang menutupi isi kertas.
- Tombol keyboard, stik, dan sentuh lewat `InputContext`/`InputAction`; tuliskan tombolnya di layar menurut `PreferredInput`.
- Tombol yang sudah dipakai Roblox tidak pernah sampai ke `InputAction`: I dan O (zoom kamera), Select di gamepad (pilihan UI), WASD, Spasi, `/`,
  Tab, Esc. Buktikan dengan menekannya di playtest: `InputBegan` harus melaporkan `gameProcessed = false`.
- Di kamera orang pertama kursor terkunci. Tombol di layar yang `Modal`-nya false tidak bisa diklik, jadi beri tombol keyboard juga.
- Permukaan yang ada tulisannya harus kasar. Kayu atau kertas mengilap memantulkan senter tepat di atas hurufnya.

## Checklist uji
- [ ] Buka tiap benda di tempat paling gelap dan paling terang.
- [ ] Buka saat dikejar: bisa ditutup dengan satu tombol, dan mati menutupnya.
- [ ] HP tegak: seluruh bendanya masuk layar.
