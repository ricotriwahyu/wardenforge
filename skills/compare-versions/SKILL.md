---
name: compare-versions
description: membandingkan dua versi game dengan titik kamera dan ukuran yang sama
---
# compare-versions

Untuk menjawab "lebih bagus pakai skill atau tidak?" dengan bukti. Contoh: `projects/kursi-turun-a` dan `projects/kursi-turun-b`.

1. Bekukan promptnya. Dua versi menjawab permintaan yang sama kata demi kata.
2. Tentukan titik kamera SEBELUM melihat hasilnya, dan pakai untuk keduanya: jam, FOV, dan resolusi sama.
3. Ukur yang bisa diukur: temuan audit, tulisan keluar papan, jumlah part, tes yang lulus, bot tamat atau tidak.
4. Tulis tabelnya, lalu apa yang TIDAK lebih baik. Perbandingan tanpa kekurangan tidak dipercaya.
5. Yang soal selera (seram, seru) ditandai sebagai pendapat dan diserahkan ke manusia.

## Checklist uji
- [ ] Kedua versi dibangun dari nol pada mesin yang sama.
- [ ] Gambarnya berdampingan dengan label, disimpan di `screenshot/`.
