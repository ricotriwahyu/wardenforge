---
name: easter-eggs
description: penampakan lucu di sela yang seram: tuyul, pocong, pengintip, hantu ditabrak pesawat
---
# easter-eggs

Kejadian langka yang membuat orang berteriak lalu tertawa. Hanya di klien yang melihat, dipicu `scare-director`.
Contoh jalan: `projects/kursi-turun-lengkap/src/client/TelurPaskah.luau`, `src/client/Langit.luau`, `src/client/HewanKecil.luau`.

## Pasang
```lua
-- Config.Adegan: langka, halus, dan hanya di zona yang masuk akal
{ id = "pesawat", kelas = "halus", zona = { "luar", "kebun" }, jeda = 420, bobot = 0.9 },
AdeganTakut.tambah("pesawat", Langit.tabrak) -- mengembalikan false kalau dari sini tidak terlihat
```

## Harus terlihat, atau batal
Lelucon yang terjadi di balik tembok sama dengan tidak ada. Sebelum memunculkan apa pun:
1. Hitung titik AWAL, tengah, dan AKHIR jalurnya. Semuanya harus di depan kamera (`dot > 0,7`) dan bebas halangan.
2. Pakai `AdeganTakut.sinar`, bukan `workspace:Raycast` langsung. Sinar dari kamera mengenai kepala pemain sendiri, jadi tanpa
   pengecualian itu tidak satu pun tempat dianggap terlihat dan tidak ada yang pernah muncul.
3. Lewati part tembus pandang (batas map). Lewati pohon juga kalau adegannya di langit.
4. Beri `PointLight` samar pada makhluknya. Di koridor gelap sosok 30 stud jauhnya hitam di atas hitam.
5. Yang panjang menunggu DILIHAT dulu: hantu terbang berputar-putar sampai pemain menatapnya 1,8 detik, baru pesawatnya datang.

## Lucunya di mana
Antisipasi, kejadian, lalu diam. Hantu melambai, menoleh, terlambat, dihantam, menempel di kaca depan, jatuh, sepi satu detik,
"Aduh.", baru pencapaiannya muncul. Pencapaian yang muncul saat kejadiannya membunuh leluconnya.

Jauh dan sebentar. Tuyul yang berhenti di depan pemain adalah monster; yang berlari di ujung lorong adalah cerita untuk teman.

## Checklist uji
- [ ] Sebar titik uji di seluruh map; hitung berapa persen yang menghasilkan penampakan. Nol berarti sinarnya salah, bukan sial.
- [ ] Rekam dengan `FieldOfView` kecil supaya detail modelnya bisa dinilai, lalu lihat lagi dengan pandangan biasa.
- [ ] Tidak muncul saat dikejar, sembunyi, atau di dalam adegan.
