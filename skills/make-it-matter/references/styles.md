# Sistem gaya bernama

Pakai bila pengguna menyebut atau meminta gaya. Gaya memasok token dan aturan komponen. Isi, warna merek, kata benda, titik terang dan ciri khas tetap berasal dari produk. Bila namanya tidak dikenal atau tidak disebut, tampilkan tabel ini dan tanya.

| Gaya | Disebut juga | Untuk | Bukan untuk |
|---|---|---|---|
| `monochrome` | mono, hitam putih, vercel | Alat yang dipakai seharian | Merek yang jenaka atau banyak warna |
| `editorial` | serif, majalah, bacaan | Artikel, resep, dokumentasi, portofolio, restoran | Dasbor padat |
| `ios-native` | iOS, HIG, Apple, Cupertino | Aplikasi iPhone dan iPad | Situs web, Android |
| `material-you` | Material 3, M3 | Android; web yang sudah memakai Material | iOS |

## Menerapkannya

1. Periksa platformnya. Pada aplikasi lintas platform, tanyakan apakah platform lain mendapat gayanya sendiri; bila ingin satu rupa di keduanya, masing-masing tetap memakai navigasi dan perilaku kembali miliknya. Jika iOS diminta untuk situs web, tawarkan monochrome atau editorial.
2. Daftarkan token dan berkas yang akan berubah, serta layar di luar cakupan yang akan ikut berbeda. Tunggu persetujuan. Gaya yang diminta tetap berlaku sekalipun layarnya sehat. Tanya sebelum mengganti gaya yang tercatat di proyek, dan catat yang baru.
3. Token dulu, lalu komponen bersama, lalu layar dalam cakupan. Bereskan masalah tugas dan kebenaran sebelum rupa baru.
4. Pertahankan warna merek sebagai aksen atau seed, juga logo dan huruf merek. Jika gagal kontras di satu peran, pertahankan ronanya dan setel kecerahan untuk peran itu saja. Bila tidak ada warna merek, tanya; jangan pernah merilis nilai contoh sebagai merek.
5. Kontras, target, skala teks, fokus dan status berlaku di semua gaya. Huruf dan paket baru perlu persetujuan.

## Monochrome

Tangga netral ditambah satu aksen pada aksi utama, pilihan, fokus dan tautan.

| Peran | Terang | Gelap |
|---|---|---|
| Halaman | `#FFFFFF` | `#0A0A0A` |
| Menu, popover, sheet | `#FFFFFF` dengan garis tipis | `#171717` |
| Teks | `#0A0A0A` | `#EDEDED` |
| Sekunder | `#525252` | `#A3A3A3` |
| Placeholder, nonaktif | `#737373` | `#8F8F8F` |
| Garis tipis | `#E5E5E5` | `#262626` |

- Hanya regular dan semibold. Aplikasi web: isi 14px, sekunder 13px, judul 20 dan 24px, baris 36 sampai 40px, input 16px pada layar sentuh. Ponsel tetap memakai ukuran dan target platformnya.
- Satu radius 6 atau 8px. Garis tipis dan ruang, tanpa bayangan kecuali pada hal yang melayang.
- Merah, kuning dan hijau hanya untuk status nyata, selalu dengan kata. Alat yang tidak punya masalah tidak menampilkannya.
- Angka tabular rata kanan; monospace untuk ID dan pintasan. Pil hanya untuk status. Pintasan untuk tugas utama di web. Tabel sungguhan dengan header menempel.
- Hindari: satu kartu per kelompok, teks redup di bawah tiap judul, lencana di tiap baris, mode gelap berupa abu-abu yang dibalik.
- **Periksa:** tiap piksel yang bukan abu-abu adalah aksen, status atau isi. Tutup logonya; gaya ini paling dekat dengan bawaan mesin.

## Editorial

Judul serif, skala yang nyata, lebar baca yang nyaman, hampir tanpa perangkat antarmuka.

| Peran | Terang | Gelap |
|---|---|---|
| Halaman | `#FBFAF7` atau putih | `#151412` |
| Teks | `#1C1B19` | `#E8E4DD` |
| Sekunder | `#5C5853` | `#A39E96` |

- Aksen pada tautan, satu aksi utama dan titik terang. Garis 1px, sudut siku atau hampir siku, tanpa bayangan, tidak ada yang di bawah 16px.
- Isi 18 sampai 20px di web, sekitar 65 karakter, tinggi baris 1,5 sampai 1,6; judul 1,1 sampai 1,2, langkah 1,25 sampai 1,33.
- Serif merek, atau milik platform: `ui-serif, Georgia, serif`; `.fontDesign(.serif)`; `FontFamily.Serif`. Huruf web perlu persetujuan.
- Daftar menampilkan judul, satu baris dan tanggal, dipisah garis atau ruang. Keterangan gambar menyebut apa yang terlihat. Nama penulis, tanggal dan sumber memakai teks sekunder dengan kapital di awal kalimat. Tautan di teks isi digarisbawahi.
- Pakai `<article>`, `<figure>`, `<figcaption>`, `<time>`. Jaga lebar baca di tablet dan layar lebar.
- Hindari: kartu berbayangan, kapital renggang di atas judul, drop cap (huruf pertama setinggi beberapa baris), tekstur kertas, nama penulis atau kutipan karangan, bagian yang muncul perlahan.
- **Periksa:** karakter per baris pada 1280 dan 1920, zoom 200%, dan halaman dengan serif diblokir.

## iOS native

- Warna merek adalah tint, hanya pada elemen interaktif dan tab terpilih. Sediakan nilai terang dan gelap terpisah bila gagal kontras.
- Warna semantik: `label`, `secondaryLabel`, `systemBackground`, `systemGroupedBackground`, `separator`. Destruktif lewat role.
- Dynamic Type pada ukuran bawaan: Large Title 34, Title 28/22/20, Headline 17 semibold, Body 17, Callout 16, Subheadline 15, Footnote 13, Caption 12/11.
- Wadah sistem menentukan radiusnya sendiri; yang khusus memakai continuous corner. Material dan glass milik bar dan sheet, tidak pernah di belakang isi.
- `List` inset grouped untuk pengaturan, large title di tingkat teratas, SF Symbols setebal teks, swipe action untuk aksi baris berulang, sheet dengan detent untuk tugas sampingan.
- Hindari: tab bar, tombol kembali dan sakelar buatan sendiri; kartu di belakang tiap baris; ikon web atau Material; ukuran tetap.
- **Periksa:** teks terbesar pada ponsel seukuran SE, Increase Contrast, geser tepi untuk kembali, urutan VoiceOver.

## Material You

- Warna merek adalah seed; hasilkan skemanya dengan Material Theme Builder atau `ColorScheme.fromSeed`, tidak pernah manual. Warna wallpaper menggantikan merek, jadi tanya dulu dan simpan cadangan statis.
- Komponen membaca peran: `primary` untuk satu aksi terisi, `primaryContainer` untuk FAB, `secondaryContainer` untuk tombol tonal dan penanda navigasi aktif, `surfaceContainer*` untuk kedalaman, `outline`, `error`.
- Huruf dalam sp (tinggi baris): Display 57 (64), 45 (52), 36 (44); Headline 32 (40), 28 (36), 24 (32); Title 22 (28), 16 (24), 14 (20); Body 16 (24), 14 (20), 12 (16); Label 14 (20), 12 (16), 11 (16). Bobot 500 pada Title medium dan small serta semua Label. Huruf merek hanya pada Display dan Headline.
- Bentuk: 4dp di sudut atas kolom isian, 8 chip, 12 kartu, 16 FAB, 28 dialog dan sudut atas sheet, penuh untuk tombol. Grid 4dp dengan margin 16dp di ponsel, 24 di jendela lebih besar.
- Kedalaman lewat nada permukaan; bayangan hanya untuk yang melayang. Bar atas berubah nada saat digulir. Material Symbols dalam satu gaya, terisi saat terpilih.
- Hindari: satu kartu per baris, latar `primary` yang luas, dua FAB, sakelar atau chevron iOS, ungu templat.
- **Periksa:** skala huruf 2.0, gelap, warna dinamis hidup dan mati, predictive back, tidak ada hex mentah di luar tema.
