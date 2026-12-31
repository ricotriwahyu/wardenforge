---
name: old-camera
description: pandangan seperti kamera genggam lama yang makin rusak saat hantu mendekat
---
# old-camera

Contoh jalan: `projects/kursi-turun-lengkap/src/client/KameraJadul.luau`.

- Lapisannya: warna luntur kehijauan (`ColorCorrectionEffect`), butir bergerak, garis baris tipis, sudut menggelap, pita meleset sesekali,
  tanda REC berkedip, dan jam di pojok.
- Kerusakannya mengikuti rasa takut (0..1). Dengan begitu efeknya jadi petunjuk: gambar yang rusak berarti ia dekat.
- Garis baris saja tidak terlihat seperti kamera tua. Yang meyakinkan adalah warna, butir, dan pita yang meleset.
- Butir memakai SATU `EditableImage` kecil yang digeser tiap bingkai, bukan gambar baru. Tanpa izin gambar, warna dan tulisannya tetap jalan.
- Tulisan yang harus dibaca ada di atas lapisan ini.
- Harus bisa dikurangi di setelan. Pita meleset tidak boleh berkedip lebih dari tiga kali per detik.

## Checklist uji
- [ ] Tangkapan layar tenang dan saat dikejar: bedanya jelas.
- [ ] Tulisan kecil masih terbaca lewat efeknya di layar HP.
- [ ] Butir dan guncangan dimatikan: tidak ada sisa gerakan.
