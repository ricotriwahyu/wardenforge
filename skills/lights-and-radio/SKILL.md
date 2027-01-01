---
name: lights-and-radio
description: sakelar tiap ruangan, lampu yang mati sendiri, dan radio yang memancing hantu
---
# lights-and-radio

Contoh jalan: `projects/kursi-turun-lengkap/src/server/Listrik.luau` (murni, ada tesnya), `src/server/Radio.luau`, `src/client/RadioRusak.luau`.

## Lampu
- Ukur dengan `map_photo` sebelum menulis skrip lampu: terang rata-rata ruangan 35-80 dari 255. Lampu yang dibuat skrip tidak ikut terfoto.
- Tiap ruangan punya sakelar di samping pintunya, di sisi dalam. Lampu yang terlihat di plafon adalah lampu yang menyala; tidak ada cahaya
  tanpa sumber.
- Lampu mati sendiri karena dua sebab: hantunya baru lewat (petunjuk!) atau listrik tua (gangguan). Jangan saat pemain sembunyi atau dikejar.
- Matikan dengan suara `klik` dan kedip sebentar, supaya pemain tahu itu kejadian, bukan bug.
- Listrik padam tidak mematikan senter. Tandai lampu yang padam dengan atribut, dan senter dengan `LampuPenting`; keduanya tidak boleh ikut
  aturan yang sama.
- Kode siap pakai `Bekal.luau`: baterai senter dan tenaga lari satu pemain. Angka yang sudah dimainkan: lari 7 detik, pulih 0,6, baterai 240 detik.
- Senter terbatas baterainya, dan menyalakannya membuat pemain lebih mudah terlihat. Itulah harganya terang.

## Radio
- Hidup sejak awal, boleh dimatikan dan dihidupkan. Yang baru dihidupkan memancing hantunya, lalu ia terbiasa: tidak bisa dipakai terus.
- Bunyinya mencari gelombang, dan di sela-selanya sepotong lagu yang tidak pernah utuh. Makin dekat hantunya, makin desis.
- Yang sudah dimatikan sesekali hidup lagi sendiri.

## Checklist uji
- [ ] Tiap sakelar menyalakan ruangannya sendiri, bukan ruangan sebelah.
- [ ] Padam total: senter tetap terang.
- [ ] Radio dinyalakan dua kali berturut-turut: yang kedua tidak lagi memancing.
