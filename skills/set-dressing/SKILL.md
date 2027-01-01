---
name: set-dressing
description: map yang padat, tua, dan terbengkalai tanpa benda melayang, menembus, atau menghalangi jalan
---
# set-dressing

Sesudah `build-map` valid, kerjakan `advice` dari `map_build` lapis demi lapis. Contoh jadi: `projects/rumah-sakit-contoh/maps/map.json` (rumah sakit 10 ruangan, sekitar 120 tanda kerusakan, lolos audit).

## Kerusakan: pilih penyebabnya dulu, baru potongannya
Tentukan satu sebab per ruangan, lalu pasang tandanya dari sumber ke akibat. Noda yang disebar rata terlihat seperti stiker.

| Sebab | Tanda, dari sumbernya ke bawah | Tempat |
|---|---|---|
| Atap bocor | `leak` (noda, tetes, genangan sekaligus), `ceiling_stain`, `water_stain` di tembok terdekat, `mold` di kakinya | ruangan basah, lorong, lantai teratas |
| Plafon runtuh | `ceiling.holes`, `fallen_panels`, `debris`, `hanging_cable`, `light_shaft`, `moss` dan `leaves` tepat di bawahnya | ruangan besar atau lorong, 1-2 per map |
| Jendela pecah | `"broken": true` di jendelanya, `broken_glass` di bawahnya, `leaves`, `water_stain` di bawah ambang | ruangan di tembok luar |
| Kebakaran | `scorch` di tembok, `burn_mark` di lantai depannya, `ceiling_stain` di atasnya | satu sudut saja |
| Ditinggal lama | `grime` selebar tembok, `cobweb` di sudut, `dust`, `peeling`, `crack`, `broken_tiles`, `floor_crack` | semua ruangan, 2-3 jenis |
| Seseorang | `footprints`, `handprints`, `scratches`, `mirror` retak | 3-5 kali di seluruh map |

Lainnya: `papers`, `lumber`, `hose`, `planks`, `curtain`, `vines`, `wall_moss`, `chains`, `lockers`, `television`, `puddle`, `tree` (`dead`).

Tanda DITAMBAHKAN di atas kerusakan yang sudah ada, tidak menggantikannya. Hitung dulu `peeling`, `debris`, `fallen_panels`, `vines`, dan
`papers`; jumlahnya tidak boleh turun sesudah noda dipasang. Noda itu datar: tanpa puing dan cat kelupas di dekatnya, ruangannya malah
terlihat lebih bersih. Di jalur utama, tiap 12 stud harus terlihat satu tanda dari setinggi mata.

### Tanda yang bercerita
- Satu jejak = satu kalimat. `footprints` `size` 0.7 `bare` keluar dari tempat yang seharusnya tertutup, `climb` sampai naik tembok. Atau `stop`: dua telapak
  berdampingan di depan jendela, lalu tidak ada lagi.
- `handprints` `size` 0.6 pada `y` 3 terbaca sebagai anak-anak. Pada `y` 4.4 ukuran 1 terbaca sebagai orang dewasa.
- `scratches` di sisi DALAM pintu atau tembok berarti ada yang dikurung. Beri `handprints` di sisi luarnya dan nama ruangan di atasnya.
- Jelaga, lumpur, debu, air. Jangan merah: gambar darah bisa membuat akun dimoderasi, dan telapak jelaga justru lebih bikin penasaran.

### Aturan hasil uji foto
- `grime` cukup satu per sisi tembok, selebar temboknya; bukaan pintu dikosongkan sendiri. Inilah yang paling menghapus kesan "baru dipel".
- `cobweb` cukup ditaruh beberapa stud dari sudut; ia mencari pojok dan plafonnya sendiri.
- Noda di tempat gelap tidak terlihat. Taruh yang penting di tepi kolam cahaya; sinar menyamping paling menonjolkannya.
- `light_shaft` paling banyak dua dan harus punya lubang di atasnya. Lebih dari itu terlihat seperti panggung.
- Noda memudar lewat Decal bertekstur bawaan Roblox (`rbxasset://`), jadi tidak ada yang perlu diunggah. Kalau membuat noda sendiri, pakai
  daftar tekstur di `engine/mapgen/pieces/Noda.luau`. Part polos yang ditumpuk selalu terlihat sebagai lingkaran atau kotak.
- Map sekitar 90 x 40 stud dengan semua ini: 12.900 part. Untuk HP, kurangi `crack` dan `cobweb` dulu (70-90 part per buah).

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
