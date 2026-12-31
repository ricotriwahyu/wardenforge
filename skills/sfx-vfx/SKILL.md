---
name: sfx-vfx
description: suara, lampu, kabut, dan guncangan kamera dari satu modul, dengan aset yang jelas lisensinya
---
# sfx-vfx

Semua suara, lampu, kabut, dan guncangan lewat satu modul: `Suasana`. Modul lain memanggilnya dan tidak pernah membuat
`AudioPlayer` atau mengubah `Lighting` sendiri. Dengan begitu dua efek tidak berebut nilai yang sama.

## Pasang
```lua
Suasana.mulai({
	tagMonster = "Monster", -- kosongkan kalau monsternya melayang (tidak ada bunyi langkah)
	ruang = {
		bawaan = { latar = { gemuruh = 0.6 }, kabut = 0.42 }, -- wajib ada
		gudang = { latar = { gemuruh = 1, angin = 0.4 }, kabut = 0.55 },
	},
})
Suasana.ruang("gudang") -- saat pemain masuk ruangan; berganti halus
Suasana.bahaya(0.7) -- 0 aman, 1 di belakangmu: jantung, napas, warna
Suasana.bunyi("jeritJauh", kepalaMonster) -- 3D, mengikuti part
Suasana.kejut(true) -- stinger + guncangan
Suasana.padam(1.4) -- semua lampu map
```

## Suara: dari mana
`KatalogSuara` mencatat asal tiap aset. Yang boleh hanya ProSoundEffects, APMOfficial (mitra resmi Roblox), dan `rbxasset://`.
Hasil pencarian bertanda gratis dari akun lain sering berisi potongan game lain yang diunggah ulang.

Menambah suara: cari, periksa pembuatnya, lalu ukur bentuk gelombangnya dengan `AudioPlayer:GetWaveformAsync`. Kalau ada
bagian hening di depan, isi `mulai` supaya suaranya tepat waktu. `volume` paling besar 2.5; `AudioLimiter` menjaga puncaknya.
Bentuk gelombang tidak memberi tahu apakah suaranya cocok. Itu tetap harus didengar manusia.

## Cahaya
- Kegelapan butuh satu titik terang. Kalau semuanya gelap, pemain hanya menaikkan kecerahan layar.
- Lampu berkedip selalu dibarengi bunyi, dan jangan lebih dari 3 kedip per detik (epilepsi foto).
- Kabut menutup ujung lorong, bukan muka lawan bicara: `Atmosphere.Density` 0.38–0.55.

## Checklist uji
- [ ] Jalan dari ruang ke ruang: latar berganti tanpa jeda hening atau klik.
- [ ] Bunyi 3D datang dari arah yang benar, dan mengecil saat menjauh.
- [ ] `bahaya` naik lalu turun kembali ke normal; warna layar tidak tertinggal.
- [ ] Jeritan paling keras tidak pecah. Didengar dengan headphone dan speaker HP.
- [ ] Konsol tanpa galat aset; tiap entri katalog punya `dari`.
