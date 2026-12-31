---
name: achievements
description: pencapaian lucu yang muncul di saat yang tepat dan tidak bisa dicurangi
---
# achievements

Contoh jalan: `projects/kursi-turun-lengkap/src/shared/Pencapaian.luau`, `src/server/Capai.luau`, `src/server/Arsip.luau`.

- Tulis judulnya seperti lelucon, dan isinya seperti komentar penjaga yang lelah: "Terbang Tanpa SIM: ia tidak menengok kanan kiri dulu."
- Campur: yang pasti didapat di menit pertama, yang dari kesialan (dijumpscare tiga kali), yang rahasia, dan yang sulit.
- Server yang memberi. Yang hanya terjadi di klien (melihat tuyul) boleh dilaporkan klien, tapi hanya id dari daftar putih, sekali, dan
  dengan laju dibatasi.
- Tunda sampai kejadiannya selesai. Jangan muncul saat dikejar, sembunyi, atau di tengah lelucon; antrekan.
- Pojok kanan bawah, tidak pernah menutupi tengah layar.
- Simpan dengan `UserId` di kuncinya, supaya permintaan hapus data bisa ditangani.

## Checklist uji
- [ ] Dapat dua sekaligus: tampil bergantian.
- [ ] Keluar dan masuk lagi: tidak didapat dua kali.
- [ ] Syaratnya diuji dari permainan, bukan dari perintah beri.
