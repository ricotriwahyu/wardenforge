# Huruf, warna, tata letak dan gerak

Angka di sini adalah titik awal dan batas bawah. Token proyek menang kecuali melanggar batas bawah. Isi: menurut jenis layar, huruf, warna, tata letak, kedalaman, gerak, intensitas, efek ambisius.

## Menurut jenis layar

| | Meyakinkan, mengalami | Mengoperasikan, membaca |
|---|---|---|
| Huruf | Huruf display boleh membawa suara; skala cair dengan `clamp()` | Satu keluarga yang disetel baik, skala rem tetap, rasio 1,125 sampai 1,2 |
| Warna | Boleh menguasai satu wilayah penuh | Aksi, pilihan, status dan penunjuk arah; aksen bekerja karena jarang |
| Tata letak | Boleh asimetris bila subjeknya mendukung | Mudah ditebak, cukup padat untuk dipakai harian |
| Gerak | Satu rangkaian fokus yang dilatih | Umpan balik 150 sampai 250ms, tanpa koreografi saat memuat halaman |

## Huruf

- Tetapkan peran dulu: display, judul, isi, label, metadata, data. Pakai ukuran dan bobot sesedikit mungkin yang masih bisa dibedakan. Aplikasi butuh tiga atau empat ukuran dan dua bobot; editorial memakai langkah 1,25 sampai 1,33.
- Teks isi 16px atau lebih di web (14px untuk teks sekunder atau alat yang padat; input 16px mencegah iOS memperbesar layar), lebar baris 45 sampai 75 karakter, tinggi baris 1,5 sampai 1,6 dan lebih besar untuk baris panjang. Judul 1,1 sampai 1,2. Tabel boleh lebih lebar.
- Display paling besar sekitar 6rem, tracking tidak lebih rapat dari -0,04em. Ruang di atas judul lebih besar daripada di bawahnya.
- Teks terang di latar gelap: tinggi baris dan tracking sedikit lebih besar, kadang satu langkah lebih tebal.
- `text-wrap: balance` pada judul dan `pretty` pada paragraf. Patahkan baris manual hanya di antara frasa, dan periksa di semua lebar.
- Pusatkan label tombol secara optis: `text-box: trim-both cap alphabetic` pada span blok di sekitar teks bila didukung, diperiksa dengan label asli berhuruf campuran.
- Angka tabular untuk kolom. Jarak paragraf atau inden baris pertama, jangan keduanya.
- Muat hanya bobot yang dipakai; `font-display: swap` atau `optional`; huruf cadangan dengan metrik yang cocok. Pastikan hurufnya mencakup semua bahasa yang dirilis dan lisensinya mengizinkan.
- Pilih huruf display dari dunia subjeknya. Jika gagasan pertama adalah Inter, Geist, Space Grotesk, Outfit, Plus Jakarta Sans, DM Sans, Syne, IBM Plex, Space Mono, Playfair, Fraunces, Cormorant, Lora, Crimson, Newsreader, DM Serif atau Instrument, cari sekali lagi dan pertahankan hanya bila tidak ada huruf lain yang cocok. "Buku butuh serif" dan "teknologi butuh mono" bukan alasan, dan subjek yang hangat atau sastrawi tidak dengan sendirinya meminta krem dan serif. Jangan pernah mengganti huruf merek tanpa diminta. Untuk UI produk, huruf sistem adalah jawaban yang baik. Huruf sistem bukan suara display sebuah merek, kecuali saat Editorial memakainya sebagai cadangan sampai huruf web disetujui.

## Warna

1. Pilih takaran sebelum rona. **Terkendali:** netral ditambah satu aksen. **Berkomitmen:** satu warna jenuh pada 30 sampai 60% permukaan. **Palet penuh:** tiga atau empat peran bernama. **Terendam:** permukaannya adalah warna itu.
2. Biarkan suasana pakai menentukan terang atau gelap: siapa yang memakai, di mana, dalam cahaya apa. Tulis kalimatnya.
3. Tetapkan peran, bukan contoh warna: kanvas, permukaan terangkat, teks, teks sekunder, aksi, fokus, pilihan, garis, sukses, peringatan, galat, info, seri data. Komponen membaca peran, tidak pernah hex mentah.
4. Untuk palet web baru, OKLCH membuat langkah kecerahan bisa ditebak; kurangi chroma mendekati putih dan hitam.
5. Di permukaan berwarna, turunkan teks sekunder dari rona itu, bukan dari abu-abu. Utamakan warna eksplisit daripada tumpukan transparansi.
6. Abu-abu ditambah satu aksen yang tidak dipilih siapa pun adalah bawaan kategori, bukan keputusan; pertahankan bila merek atau pengguna memintanya. Di halaman jenis Meyakinkan dan Mengalami, biarkan warna terkuat menguasai satu wilayah penuh, bukan aksen yang bertebaran. Di alat kerja, warna boleh menguasai rail atau header, pilihan, status dan data; sidebar dan toolbar mendapat netral kedua.
7. Mode gelap adalah palet tersendiri. Tunjukkan ketinggian dengan permukaan yang lebih terang dan periksa lagi semua pasangan.

| Kontras | Minimum |
|---|---|
| Teks isi, teks placeholder | 4,5:1 |
| Teks besar (24px, atau 18,66px tebal) | 3:1 |
| Ikon bermakna, batas kontrol, penanda fokus | 3:1 |

Arti warna mengikuti bidang dan wilayahnya: di sebagian pasar merah berarti naik. Hitung pasangannya, termasuk hover, nonaktif yang tetap harus terbaca, dan teks di atas gambar. Jangan jadikan warna satu-satunya petunjuk; simulasikan buta warna untuk status dan grafik.

## Tata letak

- Nyatakan urutan baca, apa yang berkelompok, apa yang memimpin dan kepadatan yang dituju sebelum memindahkan kotak.
- **Uji pandangan kabur:** saat dikaburkan, bisakah Anda tetap menyebut elemen utama, yang kedua dan urutan kelompoknya?
- Kelompokkan lewat kedekatan sebelum menambah wadah. Rapat di dalam, jelas lebih longgar di antaranya. Pakai skala kelipatan 4 dan `gap` untuk elemen setingkat.
- Tuju satu elemen utama, dua atau tiga sekunder, sisanya tenang. Di titik keputusan, empat pilihan terlihat atau kurang itu mudah; pada delapan pilihan, orang melewatkan atau salah klik. Navigasi utama memuat sekitar lima.
- Buat perilaku responsif yang struktural: urutkan ulang, lipat, alirkan. Pakai container query untuk komponen yang hidup di beberapa lebar, `minmax(0, 1fr)` dan `min-width: 0` untuk mencegah luberan.
- Samakan urutan DOM dan fokus dengan urutan visual.
- Kartu untuk hal yang berdiri sendiri. Daftar biasanya lebih baik daripada tumpukan kartu.

## Kedalaman dan penyelesaian

Bayangan punya offset dan blur lembut, dan milik hal yang melayang: menu, dialog, benda yang diseret. Radius dalam sama dengan radius luar dikurangi padding. Satu keluarga ikon, satu ketebalan garis, sejajar dengan teks. Jangan memotong gambar organik dengan mask geometris. Beri tema pada seleksi teks, caret, scrollbar, cincin fokus dan `accent-color` dari palet.

## Gerak

Sebutkan tugasnya dulu: mengakui aksi, menjelaskan perubahan, menjaga kesinambungan, atau satu momen khusus milik produk ini. Jika tidak ada yang hilang saat animasinya dibuang, buang.

| Durasi | Pemakaian |
|---|---|
| 100 sampai 150ms | Umpan balik langsung |
| 150 sampai 300ms | Perubahan status rutin |
| 300 sampai 500ms | Tata letak, overlay, transisi tampilan |
| 500 sampai 800ms | Kemunculan fokus yang disengaja |

- Keluar lebih cepat daripada masuk. Gerak melambat, misalnya `cubic-bezier(0.16, 1, 0.3, 1)`. Tidak ada pantulan karena kebiasaan. Tekanan boleh mengecil ke 0,97 atau 0,98.
- Animasikan `transform` dan `opacity` secara bawaan; blur, mask dan bayangan di wilayah kecil yang dibatasi. Hindari lebar, tinggi, top, left dan margin. `will-change` hanya selama berjalan.
- Hover tidak pernah memindahkan area kliknya. Diamkan elemennya dan gerakkan anaknya, atau tepinya akan berkedip. Tunda pratinjau hover opsional saat masuk, jangan pernah saat keluar.
- Isi terlihat saat diam. Skrip yang gagal tidak boleh meninggalkan halaman kosong.
- Beri jeda berurutan hanya pada daftar yang memang datang sebagai daftar, dan batasi total jedanya. Loop berhenti di luar layar.
- Dengan `prefers-reduced-motion`, ganti perpindahan dengan fade atau perubahan langsung dan pertahankan umpan baliknya.
- Periksa masuk dan keluar terpisah, dalam gerak normal dan dikurangi: frame awal, tengah dan akhir, interupsi dan pemakaian berulang. Cari crossfade yang meredup, kemunculan yang terulang, pertukaran di frame terakhir dan bayangan yang meloncat. Satu tangkapan layar tidak bisa membuktikan gerak itu mulus.

## Menyetel intensitas

**Lebih berani.** Kuatkan yang sudah dimiliki sistemnya: motif dan skala hurufnya dengan kekuatan penuh. Buat satu langkah tegas dan tenangkan semua di sekitarnya. Sentuh hanya bagian yang disebut. Lepaskan teksnya: apakah struktur telanjangnya tetap menunjukkan yang penting? Warna, huruf atau efek baru perlu persetujuan pengguna.

**Lebih tenang.** Cari sumbernya dulu: saturasi, kontras, bobot, gerak, skala atau jumlah elemen. Turunkan saturasi ke sekitar 70 sampai 85%, bobot satu atau dua langkah, gerak ke 10 sampai 20px. Pertahankan satu jangkar dan sudut pandangnya. Tenang bukan teks abu-abu di atas putih.

**Sarikan.** Sebutkan satu tujuannya. Pangkas, gabungkan atau sembunyikan sisanya sampai diperlukan. Pertahankan yang dibutuhkan orang untuk memutuskan, dan katakan apa yang dibuang serta di mana masih bisa dicapai.

**Kesenangan.** Taruh saat pertama kali, selesai, pulih atau mahir, sebanding dengan usaha dan frekuensinya. Harus tetap enak pada pengulangan keseratus, tidak pernah menunda tugas, tidak pernah memalsukan proses, dan tidak pernah bercanda soal uang, kehilangan atau privasi. Jika produk tetangga bisa memakai momen itu tanpa diubah, momen itu generik.

## Efek ambisius

Tawarkan dua atau tiga arah dengan dukungan browser, biaya dan cadangannya, lalu biarkan pengguna memilih sebelum membangun. Untuk alat kerja, yang luar biasa bisa berarti 100.000 baris yang mulus atau dialog yang tumbuh dari pemicunya.

- **Kesinambungan:** View Transitions, FLIP, `@starting-style`. **Gulir:** `animation-timeline` di balik `@supports`, dengan cadangan statis. **Render:** Canvas, WebGL, atau WebGPU setelah memeriksa adapter dengan cadangan WebGL2. **Kerja berat:** worker, OffscreenCanvas, WASM. **Nilai:** `@property`, Web Animations.
- Perbaiki dasar yang lemah sebelum menambah tontonan, dan ubah rasanya, bukan apa yang dikerjakan produk.
- Satu momen seperti ini per layar. Mulai konteks berat mendekati viewport dan hentikan di luar layar. Di bawah 50 FPS pada perangkat kelas menengah, sederhanakan. Suara dan sensor perangkat hanya setelah persetujuan.
