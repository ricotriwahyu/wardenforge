---
name: voice-dubbing
description: naskah berpenanda emosi untuk ElevenLabs lalu suaranya digabung ke trailer atau game
---
# voice-dubbing

Contoh jalan: `projects/trailer-sekolah/dubbing/` (`naskah.md`, `gabung.py`).

## Urutan
1. Kunci potongan video dan panjangnya dulu. Suara dibuat paling akhir.
2. Tulis `naskah.md`: satu blok per berkas, siap salin, dengan nama berkas keluarannya dan detik mulainya.
3. Pemilik membuat suaranya sendiri di ElevenLabs dan menaruh berkasnya di folder yang disebut. Jangan meminta kunci API-nya.
4. Ukur panjang tiap berkas, geser di garis waktu, lalu gabungkan dengan ffmpeg.

## Naskah
```
[whispers] Kelas... sudah dibubarkan. [pause] [laughs softly] Kenapa kamu masih di sini?
```
- Penanda emosi berbahasa Inggris dalam kurung siku; kalimatnya bahasa aslinya. Satu emosi per kalimat.
- Beri dua atau tiga pilihan untuk kalimat puncak. Model suara jarang memberi teriakan bagus di percobaan pertama.
- Tulis juga arahan suaranya: umur, jarak mikrofon, napas.

## Menggabung
- Musik dan suara latar turun (`sidechaincompress`) saat ada kata.
- Suara hantu: salinan diturunkan nadanya dan digema, dicampur di bawah suara aslinya, bukan menggantikannya.
- Samakan kerasnya: `loudnorm` ke -14 LUFS untuk YouTube, puncak di bawah -1 dB.
- AI tidak bisa mendengar hasilnya. Katakan itu, dan minta pemilik mendengarkan sebelum disebut selesai.

## Checklist uji
- [ ] Kalimat selesai sebelum gambarnya berganti.
- [ ] Didengar manusia di HP dan di headphone.
- [ ] Untuk dipakai di dalam game: audionya diunggah oleh pemilik, dengan izinnya.
