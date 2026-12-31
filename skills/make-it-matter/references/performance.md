# Diagnosis performa

Tetapkan gejala dan batasnya: dari input ke umpan balik terlihat, dari navigasi ke isi yang berguna, atau satu frame di adegan yang bisa diulang. Jangan pernah menyebut performa sehat tanpa memprofil; dari kode saja tulis **Belum diprofil** dan daftarkan petunjuknya. Untuk game pakai [optimasi](games-optimization.md). Isi: metode, target, perbaikan web, petunjuk di kode, alat profil, penulisan hasil.

## Metode

1. Tetapkan perangkat, build, kumpulan data, keadaan cache, viewport dan alat. Pakai build rilis dan perangkat kelas menengah. Pisahkan jalan dingin dan hangat.
2. Ambil titik awal dan jejak. Pisahkan menunggu I/O dari komputasi, tata letak, paint, kerja GPU, decode dan tekanan memori. Tahap yang berjalan bersamaan saling tumpang tindih; jangan dijumlahkan.
3. Pilih penyumbang terbesar yang didukung bukti. Ubah satu variabel dan simpan jalan kembali.
4. Ulangi dalam kondisi yang sama. Laporkan jumlah sampel, median dan ekor bila sampelnya mendukung, selisih mutlak sebelum relatif. Bila titik awalnya nol, beri selisih mutlaknya saja.
5. Periksa apakah mutu, memori, input, aksesibilitas dan pemulihan memburuk. Jika perubahannya tidak melebihi derau antara dua jalan yang identik, buang.

## Target

| Ukuran | Baik |
|---|---|
| Largest Contentful Paint | di bawah 2,5 detik |
| Interaction to Next Paint | di bawah 200ms |
| Cumulative Layout Shift | di bawah 0,1 |
| Tugas di thread utama | di bawah 50ms |
| Frame | 16,7ms pada 60 Hz, 8,3ms pada 120 Hz |

Tiga yang pertama dinilai pada persentil ke-75 kunjungan nyata; hasil lab hanya petunjuk.

## Perbaikan web menurut penyebab

- **Isi pertama lambat:** waktu server, lalu elemen LCP. WebP atau AVIF berukuran pas, tidak lazy-load, `fetchpriority="high"`; CSS kritis lebih awal; lebih sedikit skrip yang memblokir. Lazy-load hanya yang di bawah layar pertama. Kompres gambar ke mutu sekitar 80 sampai 85% dan sajikan aset statis dari CDN.
- **Input lambat:** pecah tugas panjang, pindahkan kerja berat ke worker, kirim lebih sedikit JavaScript, pecah per rute, tunda pihak ketiga, jangan merender yang tidak berubah.
- **Lompatan:** lebar dan tinggi atau `aspect-ratio`, ruang yang dipesan untuk isi yang datang belakangan, metrik huruf cadangan yang cocok.
- **Tersendat:** kumpulkan pembacaan tata letak sebelum penulisan; animasikan transform dan opacity; batasi blur dan bayangan; `contain` pada wilayah mandiri; tanpa CSS tak terpakai; `content-visibility: auto` atau virtualisasi untuk halaman panjang.
- **Huruf:** dua atau tiga berkas, subset, preload hanya yang kritis.
- **Jaringan:** beri halaman, minta kolom yang diperlukan, kompres, cache dengan header yang benar, hilangkan permintaan berantai, prefetch halaman berikutnya yang mungkin dibuka.
- **Memori bertambah:** listener, timer, langganan dan cache tanpa pemilik.

Timbang baris yang lebih sedikit terpasang terhadap fokus dan kemudahan mencari, dan gambar lebih kecil terhadap mutu potongannya. Memoize hanya yang menurut profil dikerjakan berulang.

## Petunjuk yang terlihat di kode

| Stack | Yang dicari |
|---|---|
| Web | Gambar tanpa dimensi; semua gambar eager atau hero yang lazy; pustaka besar untuk pekerjaan kecil; pembacaan tata letak di handler gulir; kode klien untuk isi yang bisa dirender server |
| React | Prop tidak stabil ke baris yang di-memo; context yang berubah untuk semua; daftar panjang tanpa windowing |
| React Native | `.map` di dalam scroll view; `FlatList` tanpa `keyExtractor` atau `renderItem` stabil; tanpa `getItemLayout` pada baris tetap; animasi dari JS atau animasi tata letak di tiap baris |
| SwiftUI | Identitas tidak stabil (`id: \.self` pada nilai yang berubah); kerja di `body` |
| Compose | `items` tanpa `key`; parameter tidak stabil; kerja selama komposisi |
| Flutter | `ListView(children:)` untuk daftar panjang; kerja di `build` |
| Aplikasi apa pun | Gambar ukuran penuh di-decode untuk thumbnail; penyimpanan atau parsing sinkron di thread utama; panggilan jaringan atau basis data saat tampilan dibangun; SDK, huruf, konfigurasi jarak jauh atau analitik sebelum frame pertama; PNG besar yang cukup jadi vektor |

Beri label "dugaan" pada semua ini.

## Alat profil

| Stack | Alat | Yang dibaca |
|---|---|---|
| Web | DevTools Performance dengan pembatasan CPU dan jaringan, Lighthouse pada build produksi, data lapangan | LCP, INP, CLS, tugas panjang |
| iOS | Instruments: Time Profiler, Hangs, SwiftUI | Hang di atas 250ms, pembaruan body |
| Android | Studio Profiler, Macrobenchmark, `dumpsys gfxinfo` | Frame tersendat, waktu mulai, rekomposisi |
| React Native | Profiler React DevTools, Perf Monitor | FPS thread JS dan UI, commit |
| Flutter | DevTools dalam mode profile | Waktu build dan raster di atas 16ms |
| Ionic, Capacitor | Safari Web Inspector atau Chrome DevTools pada WebView perangkat | Tugas panjang, pergeseran, FPS gulir |

Simulator dan build debug bukan bukti kecepatan.

## Menulis hasilnya

Nyatakan apa yang lambat, bagi siapa, penyebab yang terukur, perubahannya, sebelum dan sesudah dalam kondisi sama, dan biayanya. Pisahkan **diukur**, **dihitung** dan **diperkirakan**. Jika tidak bisa mengukur, beri eksperimen berikutnya, bukan kenaikan karangan.
