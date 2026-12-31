---
name: two-languages
description: satu kode bahasa Indonesia, tampil dalam bahasa pemain, dan dijaga tes
---
# two-languages

Contoh jalan: `projects/kursi-turun-lengkap/src/client/Bahasa.luau`, `src/shared/Terjemah.luau`, `src/shared/Inggris.luau`, `tests/bahasa.spec.luau`.

- Seluruh kode menulis satu bahasa. Satu modul di klien mengawasi semua `TextLabel`, `TextButton`, dan prompt, lalu menampilkan terjemahannya.
  Modul lain tidak tahu soal bahasa.
- Bahasa awal dari `LocalizationService.RobloxLocaleId`; bisa diganti di lobi dan di setelan.
- Kalimat rakitan ("Bel ke-3") diterjemahkan lewat pola di `Terjemah`, bukan ditambah satu per satu.
- Nama orang dan angka tidak ada di kamus dan tampil apa adanya. Yang sengaja satu bahasa diberi atribut `SatuBahasa`.
- Nama teknis tombol masuk daftar pengecualian di tesnya.

## Tes yang menangkap hampir semuanya
Kumpulkan semua string yang bisa tampil (Teks, Cerita, prompt, atribut di map), dan gagal kalau ada yang tidak punya terjemahan.
Ini sering menangkap tombol baru yang lupa diterjemahkan beberapa menit sesudah ditulis.

## Checklist uji
- [ ] `project_check` hijau sesudah menambah kalimat apa pun.
- [ ] `studio_text` di kedua bahasa. Inggris sering lebih pendek, tapi judulnya bisa lebih panjang.
- [ ] Ganti bahasa saat papan, prompt, dan benda di tangan sedang terbuka.
