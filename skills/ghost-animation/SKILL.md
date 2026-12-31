---
name: ghost-animation
description: hantu bertulang yang berjalan, merangkak, tiarap, terbang, menangis, tanpa gerak kaku
---
# ghost-animation

Contoh jalan: `projects/kursi-turun-lengkap/src/client/Hantu/Gerak.luau` (murni, ada tesnya), `RupaHantu.luau`, `src/server/Logic/Gaya.luau`.

## Kenapa terlihat kaku, dan obatnya
| Gejala | Obat |
| --- | --- |
| pose berganti mendadak | tiap sendi memakai pegas menuju sudut tujuan, tidak pernah ditulis langsung |
| semua bergerak bersamaan | tunda berantai: pinggul, dada, kepala, lalu tangan dan rambut |
| kaki meluncur | fase langkah dihitung dari JARAK yang ditempuh, bukan dari waktu |
| simetris | satu kaki diseret, satu bahu lebih rendah |
| diam seperti patung | napas, kedut kecil acak, kepala yang selalu mencari |

- Server memutuskan state dan gaya (jalan, merangkak, tiarap, terbang) supaya semua pemain melihat yang sama; klien menggambar.
- Ganti gaya lewat pose antara. Dari berdiri ke merangkak: jatuh berlutut dulu, 0,6 detik.
- Merangkak dan tiarap mengikuti kemiringan lantai; terbang boleh mengabaikannya.
- Perasaan adalah informasi: menangis berarti matanya tertutup, terkikik berarti ia mencarimu, tawa berarti kamu dikejar.

## Darah yang menetes
`code/client/Tetes.luau`: butir jatuh dari ujung jari dan dagu, lalu bercak basah di benda di bawahnya.
- Titik asalnya dibaca dari tulang SESUDAH pose bingkai itu dipasang (`Bone.TransformedWorldCFrame`).
- Bercaknya jejak yang bisa dibaca pemain: bertahan 40 detik, lalu memudar. Lebih deras saat mengejar dan mengintip.
- Jumlahnya tetap (yang tertua dipakai ulang), jauh dari kamera tidak dihitung, dan ada pilihan merah, hitam, atau mati.

## Bunuh dengan lebih dari satu cara
Menerjang muka, kepala diputar, diseret ke gelap. Pilih acak tanpa mengulang yang terakhir. Tiga ketukan: sunyi, kejadian, gelap.
Sembunyikan HUD selama adegannya. Tidak ada luka terbuka pada tokoh anak.

## Checklist uji
- [ ] Rekam 5 detik tiap gaya dan tiap pergantiannya; lihat per bingkai, bukan satu tangkapan.
- [ ] Belok tajam, berhenti mendadak, naik tangga: kaki tidak menembus lantai.
- [ ] Jejak darahnya terlihat dari belakang hantu, rata di lantai, dan hilang sendiri.
- [ ] Tes `Gerak`: tidak ada sendi yang melompat lebih dari batas dalam satu bingkai.
