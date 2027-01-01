---
name: horror
description: merancang horor yang tidak pasaran, dari sumber takut sampai suara dan cahaya
---
# Horor yang tidak pasaran

## Hindari sebagai inti permainan
Monster mengejar di lorong, mengumpulkan sekian kertas/kunci, jumpscare acak, baterai senter yang cepat habis,
rumah sakit jiwa. Boleh muncul sebagai bumbu, tapi kalau dicabut gamenya harus tetap berdiri.

## Mulai dari aturan yang meresahkan
Takut yang bertahan datang dari pemain yang ragu pada penilaiannya sendiri. Cari satu aturan yang:
- bisa dijelaskan dalam satu kalimat,
- membuat hal biasa jadi mencurigakan (suara, kebiasaan, tetangga, urutan benda),
- menghukum kecerobohan, bukan nasib.

Contoh bentuknya: sesuatu yang hanya bisa mengulang yang pernah ia dengar; ruangan yang berubah hanya di bagian yang
tidak kamu catat; ancaman yang memakai kebiasaanmu sendiri. Tradisi lokal (ronda, kentongan, pamali, hajatan,
kerja bakti) memberi aturan yang sudah terasa nyata dan jarang dipakai.

## Adil
Setiap kekalahan harus bisa dijelaskan pemain setelahnya: "harusnya aku tahu". Uji ini dengan tes, bukan perasaan.
Ancaman tidak pernah muncul tepat di belakang pemain tanpa tanda.

## Irama
Tenang, curiga, tekanan, lega. Tanpa bagian tenang, bagian tegang jadi bising. Sediakan tempat yang benar-benar aman.
Naikkan tekanan dengan menambah pertimbangan, bukan kecepatan musuh.

## Suara lebih dulu daripada gambar
- Lapisan alami yang terus ada (jangkrik, angin, listrik), lalu BERHENTI sebelum bahaya. Senyap adalah tanda terkuat.
- Sumber suara 3D dengan redaman yang diatur; arah suara adalah informasi.
- Sediakan takarir untuk suara yang menentukan permainan.

## Cahaya
- Bangun terang dulu, lalu gelapkan sambil melihat foto (`map_photo`); berhenti sebelum bentuk ruangnya hilang.
- Gelap berarti kontras, bukan hitam rata. Pemain harus selalu melihat bentuk ruang dan ke mana ia bisa pergi.
- Satu warna hangat untuk aman, satu dingin untuk asing. Konsisten.
- Di `default.project.json`, `Lighting` harus memuat `"Technology": "Future"` dan `"PrioritizeLightingQuality": true`.
  Tanpa itu Studio menganggap placenya format lama dan diam-diam mengganti `Brightness`, `ExposureCompensation`, dan
  `LightingStyle` (template sudah memuatnya).
- Beberapa detik pertama playtest gelap total karena cahaya belum terhitung. Jangan menilai dari tangkapan layar pertama, dan
  mulai game dengan layar hitam yang memudar.
- Halaman luar di malam hari butuh `OutdoorAmbient` sekitar 0.3 supaya bentuknya terbaca; di bawah 0.15 jadi hitam rata.
- Sedikit lampu berbayangan; sisanya tanpa bayangan demi ponsel.

## Yang dilihat pemain
Tampilkan ancaman sesedikit dan sejauh mungkin. Satu kejanggalan pada sosok yang biasa lebih kuat daripada monster rumit.
Warnai sosok sangat gelap (di bawah 80 dari 255): senter membuat warna terang meledak putih dan terlihat seperti boneka.
