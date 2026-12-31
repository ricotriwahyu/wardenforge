# iOS, Android, web, adaptasi dan bahasa

Baca bagian untuk tempat produk ini dirilis. Bagikan merek antarplatform, bukan setiap kontrol. Isi: iOS, Android, penerjemahan, stack, web, adaptasi, kanan ke kiri, internasionalisasi, perintah tangkapan.

## iOS dan iPadOS

Akankah orang yang sudah sepuluh tahun memakai iPhone percaya pada ini, atau terhenti di kontrol yang nyaris benar?

- **Struktur:** tab bar untuk dua sampai lima tempat, tidak pernah untuk aksi. Navigation stack untuk masuk lebih dalam, large title di tingkat teratas. Sheet dengan detent untuk tugas singkat; full-screen cover hanya untuk pengalaman penuh, dengan Batal dan Selesai. Geser tepi untuk kembali selalu bekerja, juga geser untuk menutup kecuali data akan hilang. Aplikasi bergaya Material di iPhone tetap wajib menghormati area aman, geser tepi dan Reduce Motion.
- **Inset:** tidak ada yang bisa diketuk di bawah Dynamic Island, home indicator, sudut membulat atau papan ketik.
- **Kontrol:** switch, picker, segmented control, menu, context menu, swipe action dan dialog konfirmasi milik sistem. Pengaturan masuk daftar inset grouped. SF Symbols, tanpa set ikon web.
- **Huruf dan warna:** text style dengan Dynamic Type, batas bawah 11pt, warna semantik, satu tint untuk interaksi. Rancang dan uji mode gelap. Huruf merek untuk momen display, diskalakan dengan `relativeTo:`.
- **Target:** 44 kali 44pt dengan jarak di antaranya.
- **Gerak:** transisi sistem; Reduce Motion menjadi crossfade. Haptic hanya untuk konfirmasi dan pilihan.

## Android

Akankah pengguna lama Android percaya pada ini, atau melihat aplikasi iPhone yang menyamar?

- **Struktur:** navigation bar untuk tiga sampai lima tujuan pada lebar compact, rail atau drawer pada expanded. Top app bar untuk konteks layar. Back sistem selalu bekerja dan predictive back memperlihatkan tujuannya; cegat hanya untuk melindungi data nyata, dengan `BackHandler` atau `OnBackPressedCallback`.
- **Inset:** edge to edge dengan inset status, navigasi, cutout dan IME (`WindowInsets.safeDrawing`, `imePadding()`).
- **Kontrol:** tombol, chip, switch dan bottom sheet Material 3. Satu FAB untuk satu aksi utama. Snackbar untuk umpan balik sementara, dengan Urungkan; dialog hanya untuk keputusan yang harus menyela.
- **Huruf dan warna:** type scale dalam `sp`, peran warna, elevasi tonal, tema gelap yang dirancang.
- **Target:** 48 kali 48dp dengan jarak 8dp.
- **Gerak:** container transform, shared axis, fade through; hormati Remove animations. Haptic hanya untuk konfirmasi dan tekan lama.

## Terjemahkan, jangan cangkokkan

| iOS | Android |
|---|---|
| Tab bar | Navigation bar, rail atau drawer |
| Geser tepi, chevron kembali | Predictive Back |
| Action sheet | Bottom sheet atau dialog |
| Segmented control, picker sistem | Segmented button atau chip, picker Material |
| SF Symbols, Dynamic Type | Material Symbols, `sp` |
| Material dan warna semantik | Peran warna, permukaan tonal |

Dari web ke native: ganti model navigasi, kontrol berbentuk HTML, hover dan huruf berukuran piksel. Tanda situs web di dalam ponsel: hamburger untuk tujuan utama, hero, footer, breadcrumb, modal di tengah, tombol kembali buatan sendiri.

## Bahan bangunan tiap stack

| Stack | Navigasi | Daftar | Sheet dan detail | Ciri yang sering muncul |
|---|---|---|---|---|
| SwiftUI | `NavigationStack`, `TabView` | `List`, `.refreshable`, `.swipeActions` | `.sheet` + `.presentationDetents`, `ContentUnavailableView`, `.sensoryFeedback` | Kartu membulat di belakang tiap baris |
| UIKit | `UINavigationController`, `UITabBarController` | Daftar `UICollectionView` | `UISheetPresentationController`, `preferredFont` | Ukuran huruf tetap |
| Compose | `Scaffold`, `NavigationBar`, `NavigationSuiteScaffold` | `LazyColumn` dengan `key`, `PullToRefreshBox` | `ModalBottomSheet` | Tema `Purple40` |
| React Native, Expo | Native stack dan tab | `FlatList`, FlashList | `formSheet`, `Pressable`, safe-area context, `expo-haptics` | `Alert.alert` untuk semuanya; padding area aman ganda; `TouchableOpacity` sebagai satu-satunya status tekan; komponen bawaan templat |
| Flutter | `NavigationBar`, `CupertinoTabBar` | `ListView.builder` | `showModalBottomSheet`, `.adaptive`, `SafeArea`, `PopScope` | `Colors.deepPurple`, `WillPopScope`, skala teks dibatasi |
| Ionic, Capacitor | `ion-tabs`, router | `ion-list`, virtual scroll | Breakpoint `ion-modal`, `mode` platform | Satu `mode` dipaksakan di mana-mana; `viewport-fit=cover` tidak ada |
| NativeScript | `page-router-outlet`, tab native | Daftar virtual native | Modal native | Gaya hover web |
| Angular Native | Seperti React Native, lewat komponen Angular proyek | Daftar virtual | Sheet native | Gaya hover web |

Cocokkan nama dengan versi terpasang; API ini berubah. Jangan merilis data pratinjau sebagai keadaan kosong. Di ponsel, urutkan kolom seperti cara orang berpikir, kirim dari papan ketik, tutup papan ketik dengan ketuk atau gulir, dan sediakan tarik untuk menyegarkan bila kebaruan penting.

## Web

- **Kontrol asli:** `<button>` bertindak, `<a href>` berpindah, `<dialog>` dengan `showModal()`, `popover`, `<details>`, `<select>`, input bertipe, sebelum versi buatan sendiri.
- **URL punya arti:** Back kembali ke tampilan sebelumnya; filter, tab, pencarian dan halaman yang bisa dibagikan ada di URL; buka di tab baru bekerja.
- **Zoom tetap hidup.** Tidak ada `touch-action` untuk seluruh halaman, dan tidak ada `preventDefault()` pada `gesturestart`, yang memblokir cubitan.
- **Lebar:** tidak ada gulir mendatar pada 320 sampai 375; dibatasi dan di tengah pada 1920. Pecah di tempat isinya pecah, sering di sekitar 640, 768 dan 1024, dari tata letak kecil ke atas dengan `min-width`.
- **Input, bukan ukuran:** `(pointer: coarse)` mendapat target lebih besar; `(hover: hover)` membatasi hover. Tidak ada yang hanya bekerja saat hover.
- **Area aman:** `viewport-fit=cover` dengan `env(safe-area-inset-*)`.
- **Gambar:** `srcset` dan `sizes` untuk resolusi, `<picture>` untuk potongan berbeda, lebar dan tinggi selalu ada. Gambar yang disembunyikan dengan `display: none` tetap bisa terunduh.
- **Browser:** uji Safari, Chrome dan Firefox bila didukung. Emulasi Chromium bukan bukti untuk Safari iOS; sebutkan mesin yang dipakai.
- **Tema:** custom property, `color-scheme`, `prefers-color-scheme`.

## Menyesuaikan ke konteks lain

Tanyakan apa yang diasumsikan sumbernya (layar besar, mouse, jaringan cepat) dan apa yang rusak. Jangan pernah menyembunyikan fungsi inti di versi kecil, dan pertahankan satu struktur informasi di semua ukuran.

- **Ke ponsel:** satu kolom, isi utama dulu, jangkauan ibu jari, sheet menggantikan dropdown, lebih sedikit mengetik. Tabel menjadi baris berlabel atau bergulir di wilayahnya sendiri dengan petunjuk yang terlihat.
- **Ke tablet:** susun ulang, jangan direntangkan: daftar dan detail, sidebar atau rail, popover. Kendalikan dari size class, tidak pernah nama perangkat; Split View bisa memberi tablet jendela selebar ponsel.
- **Ke desktop:** navigasi menetap, beberapa panel, pintasan, pilih banyak, lebar dibatasi.
- **Layar lipat dan mendatar:** uji terlipat, terbuka dan tabletop. Kunci orientasi hanya bila tugasnya menuntut.
- **Cetak:** buang navigasi, bentangkan tautan dan bagian tersembunyi, nomor halaman dan tanggal, pemisahan yang masuk akal, tidak bergantung pada warna.
- **Email:** 600px, satu kolom, CSS inline, tata letak tabel, tautan seukuran tombol, tanpa hover.
- **Gestur:** ketuk, seret sampai selesai, gulir melintasi kontrol, lepas di luar, tambahkan jari kedua, lalu coba lagi.

## Kanan ke kiri

- Atur `dir="rtl"` dan `lang` di akar dari bahasa terpilih. `text-align: right` saja bukan dukungan. Di native pakai arah tata letak platformnya: `LocalLayoutDirection`, `Directionality`, `I18nManager`; SwiftUI dan UIKit mengikuti bahasa.
- Pakai sisi logis untuk margin, padding, posisi, garis tepi dan radius sudut: `margin-inline-start`, `inset-inline-end`, `text-align: start`, Tailwind `ms-4 pe-2 text-start`, `.leading`, `EdgeInsetsDirectional`, `start` di Compose. Biarkan `left: 50%` dengan `translateX(-50%)`; itu bekerja di dua arah. Pakai `:dir(rtl)` untuk pengecualian. Aturan pengganti harus juga menghapus sisi seberangnya.
- **Cerminkan** panah kembali dan maju, chevron, kemajuan, slider, sisi sidebar. **Biarkan** kontrol media, jam, tanda centang, logo, foto dan biasanya sumbu waktu. Ambil ikon pena dan kirim versi cermin dari set platform.
- Aksara Arab: jarak huruf 0, tanpa miring atau kapital, keluarga huruf yang dirancang untuk aksaranya, tinggi baris 1,6 sampai 1,8 untuk isi dan 1,3 sampai 1,4 untuk judul; jangan dikecilkan supaya sama dengan Latin. Pakai tanda baca aksaranya sendiri (`،` `؟`). Tata teks keagamaan atau kutipan dengan polos dan persis.
- Isolasi teks campuran dengan `<bdi>`; `+12%`, kode, nomor telepon, email, URL dan kolom kartu tetap kiri ke kanan. Satu sistem angka per layar.
- Telusuri tugas utama dari kanan, termasuk urutan fokus dan gestur kembali. Tangkap tiap layar yang berubah dalam dua arah dan cari yang tertinggal di kiri.

## Internasionalisasi

- Sisakan ruang 30 sampai 40%; tidak ada teks berlebar tetap. Uji bahasa terpanjang dan aksara dengan tinggi berbeda.
- Format tanggal, angka, mata uang dan daftar dengan `Intl` dan locale. Pakai aturan jamak dari pustakanya, tidak pernah menempelkan "s". Hormati kalender yang dipakai orang.
- Huruf besar kecil Turki dan Azerbaijan butuh `lang` dan `toLocaleUpperCase('tr')`; jangan pernah mengubah kapital pengenal.
- Pertahankan zero-width non-joiner dalam bahasa Persia dan Kurdi. Samakan bentuk yeh dan kaf Arab dan Persia saat mencari, tetapi simpan yang diketik.
- Uji nama dengan aksen, emoji, CJK dan satu karakter.

## Perintah tangkapan

Baca nilai sekarang dulu dan kembalikan sesudahnya. Jalankan hanya di perangkat uji yang boleh diubah. Bila ada beberapa yang tersambung, sebutkan satu: UDID simulator atau `adb -s <serial>`.

```text
iOS      xcrun simctl io booted screenshot out.png
         xcrun simctl ui booted appearance dark
         xcrun simctl ui booted content_size accessibility-extra-extra-extra-large   (reset: large)
Android  adb exec-out screencap -p > out.png
         adb shell cmd uimode night yes
         adb shell settings get system font_scale ; adb shell settings put system font_scale 2.0
Web      Playwright: viewport 375/768/1280/1920, colorScheme 'dark', reducedMotion 'reduce'
```

Simulator, emulator dan browser yang diubah ukurannya memperlihatkan tata letak. Gestur, haptic, refresh rate dan kecepatan butuh perangkat keras. Katakan yang mana yang menghasilkan buktinya.
