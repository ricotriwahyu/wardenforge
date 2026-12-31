---
name: hide-and-breath
description: tempat sembunyi dengan napas terbatas, hantu yang mengintip, bicara, menarik keluar, lalu membunuh
---
# hide-and-breath

Contoh jalan: `projects/kursi-turun-lengkap/src/server/Otak.luau` (`waktuIntip`), `src/server/Logic/Napas.luau`, `src/client/SesakNapas.luau`, `src/shared/Jangkau.luau`.

## Tangga ancaman
| Keadaan | Yang ia lakukan |
| --- | --- |
| tidak melihatmu masuk | lewat, kadang mengintip dan menebak: "Siapa di situ?" |
| melihatmu masuk, atau mendengar napasmu habis | "Ibu tahu kamu di situ." lalu menarikmu keluar: SEKARAT, ia tertawa lima detik, itu kesempatan lari |
| tertangkap lagi selama sekarat | mati |

Hantu yang selalu menemukan membuat lemari percuma; yang tidak pernah menemukan membuatnya tombol curang. Ia hanya menarik kalau TAHU.

## Aturan
- Kepala hanya bergeser sedikit di celah pintu. Kamera 360 derajat dari dalam lemari merusak semuanya.
- Selama ia mengintip, pandangan pemain ditarik pelan ke mukanya. Terangi mukanya dari depan, atau yang tampak hanya siluet.
- Napas (`tahan` 30 detik) harus lebih lama dari waktu ia mencari (16 detik). Jaga dengan tes, bukan perasaan.
- Tekan sembunyi hanya dari depan dan bebas tembok. Periksa di server; di klien samakan aturannya supaya promptnya tidak menembus.
- Tiap tempat punya titik `depan` tempat hantu berdiri. Tes: semua titik itu bisa dicapai navigasinya dengan jari-jari badan yang sama.
- Lebih dari lemari: tirai panggung, bilik WC, kolong meja, tumpukan jerami, belakang genset. Beri tinggi mata masing-masing.
- Sekarat terlihat dan terdengar: denyut jantung, garis EKG, warna memudar. HUD lain mengalah.

## Checklist uji
- [ ] Dikejar, masuk lemari di depan matanya: ditarik, bukan langsung mati.
- [ ] Masuk tanpa terlihat: ia lewat.
- [ ] Diam sampai napas habis saat ia jauh: keluar terengah, tidak mati.
- [ ] Ia mengintip di TIAP tempat sembunyi: mukanya terlihat, tidak menembus pintu.
