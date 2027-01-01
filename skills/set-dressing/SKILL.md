---
name: set-dressing
description: map yang padat, tua, dan terbengkalai tanpa benda melayang, menembus, atau menghalangi jalan
---
# set-dressing

Sesudah `build-map` valid, kerjakan `advice` dari `map_build` lapis demi lapis. Potongan yang siap dipakai: `peeling`, `vines`, `debris`,
`papers`, `fallen_panels`, `lumber`, `hose`, `planks`, `curtain`, `bush`, `rocks`, `puddle`, `tree` (`dead: true`). Contoh jalan: `projects/kursi-turun-lengkap/tools/usang.mjs` dan `src/client/RupaBenda.luau`.

## Lapisan, dari besar ke kecil
1. **Siluet luar**: bukit, rumah kosong, tiang listrik, pohon mati, kebun jagung. Tidak ada arah yang berakhir di kekosongan.
2. **Bukti dipakai**: sepatu berjajar, tas di gantungan, jadwal piket, sepeda di parkiran. Seram datang dari yang ditinggalkan.
3. **Bukti waktu**: cat mengelupas, retak, jelaga air, jaring laba-laba, ubin lepas, tanaman merambat, papan pudar.
4. **Bukti kejadian**: cakaran, bekas tangan, bekas seretan. Sedikit, dan selalu menuju sesuatu.
5. **Yang hidup**: kunang-kunang, cicak, tikus, kelelawar. Diam sebentar lalu kabur.

## Aturan letak
- Sebar dengan benih tetap dan tolak tempat yang salah: pintu, jalur jalan, depan papan, depan tempat sembunyi, bagian atas benda lain.
- Noda dan retakan menempel pada SATU permukaan rata. Cek empat sudutnya; satu sudut di udara atau di benda lain berarti tolak.
- Benda di dinding: ukur dari muka dindingnya, bukan dari tengah temboknya.
- Papan yang harus dibaca berdiri di pinggir jalan dan menghadap arah datangnya pemain.
- Celah antar perabot lebih lebar dari badan monster (jari-jari navigasi), atau ia macet dan pemain aman selamanya.
- Pakai model Blender untuk yang dilihat dekat, tekstur 256 untuk yang kecil. Satu model yang diputar dan diskala acak, bukan sepuluh model.

## Checklist uji
- [ ] `map_build` menjawab `ready: true`, tiap foto `map_photo` sudah dilihat, dan `studio_audit` bersih sesudah didandani.
- [ ] Sinar dari tiap sudut noda: semuanya kena permukaan yang sama.
- [ ] Jalan kaki satu putaran penuh: tidak tersangkut.
- [ ] Monster mencapai semua titik patroli dan semua tempat sembunyi.
