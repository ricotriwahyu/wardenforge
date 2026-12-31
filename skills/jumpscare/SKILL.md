---
name: jumpscare
description: muka monster menerjang kamera dengan jeritan, bunyi daging, dan darah yang muncrat lalu menetes di layar
needs: sfx-vfx
---
# jumpscare

Dipakai saat monster menangkap pemain. Kapan boleh mengagetkan diatur skill `scare-director`; skill ini hanya memutar adegannya.

## Tanya dulu: darahnya mau yang mana?

Pilihan ini menentukan siapa yang boleh main, jadi tanyakan ke pemilik game sebelum memasang.

| `Config.Darah` | Tampilan | Akibat di kuesioner rating Roblox |
| --- | --- | --- |
| `"merah"` | basah, mengilap, menetes | darah realistis; kalau banyak bisa masuk Restricted (18+) |
| `"hitam"` | cairan hitam | warna tidak alami dihitung darah tidak realistis |
| `"mati"` | tanpa darah | hanya jumpscare |

Jumpscare dan muka rusak tetap harus dijawab "ya" di kuesioner, apa pun pilihan darahnya. Tekstur berdarah yang diunggah juga dimoderasi sendiri. Baca aturan terbarunya di create.roblox.com/docs/production/promotion/content-maturity sebelum terbit.

## Pasang

1. `kit_add` skill `jumpscare` (ikut membawa `sfx-vfx`).
2. Sekali di awal klien: `DarahLayar.siapkan(Config.Darah)`. Gambarnya dibuat di sini, bukan saat pemain tertangkap.
3. Saat server mengabari pemain tertangkap:

```lua
Terkam.putar({
	detik = 1.3,
	pasang = function(muka, t, dekat)
		-- muka: CFrame wajah, menghadap kamera. dekat: 0 jauh, 1 kena.
		kepala.CFrame = muka
	end,
})
Layar.gelap(true, 0.08) -- darahnya terus menetes di atas layar hitam
```

4. Saat pemain hidup lagi: `DarahLayar.hapus(1.6)`.

Di game terbit, pemilik harus menyalakan Creator Dashboard > game > Configure > Settings > Enable Mesh / Image APIs. Tanpa itu hanya pinggiran merah yang tampil, tanpa error.

Dua cara lain, dengan `pasang` yang sama: `Terkam.putarKepala(pasang)` (sunyi, lalu kepala diputar) dan `Terkam.seret(pasang)` (jatuh lalu
ditarik). Pilih acak dan jangan mengulang yang terakhir. Keduanya mengikuti `Tenang`, jadi pandangannya tidak terpuntir kalau pemain
mengurangi gerakan.

## Yang membuatnya seram

- Simpan muka terburuk untuk saat ini. Di lorong pemain melihat muka biasa; rahang copotnya baru di sini.
- Suara lebih dulu dari benturan: jeritan di detik 0, daging dan darah di 0,24.
- Sembunyikan monster yang berdiri di dunia selama adegan, atau pemain melihat dua.
- Tengah layar dibiarkan bersih supaya mukanya terbaca. Tesnya menjaga ini.
- Beri jeda. Adegan yang sama tiga kali dalam semenit jadi lucu.

## Jangan

- Memutar kamera pemain atau mengedipkan layar putih-hitam cepat: bahaya untuk pemain dengan epilepsi foto.
- Membuat `EditableImage` baru tiap kejadian; jatah memori klien kecil.
- Memutuskan tertangkap atau tidak di klien. Server yang memutuskan.

## Checklist uji

- [ ] Satu lorong, satu monster: tertangkap sungguhan, bukan lewat tombol debug.
- [ ] Muka terlihat jelas pada saat kena; hanya ada satu monster di layar.
- [ ] Darah muncrat, menetes, tetap ada di atas layar hitam, hilang setelah hidup lagi.
- [ ] Dua kali berturut-turut: yang kedua tetap bersih, konsol tanpa error.
- [ ] `Config.Darah` dicoba ketiga nilainya, dan atribut `TanpaDarah` pada Player.
- [ ] Setelan Reduce Motion menyala: mukanya tidak bergetar.
- [ ] Layar tegak dan mendatar.
- [ ] Didengar manusia dengan headphone: keras, tidak pecah.
