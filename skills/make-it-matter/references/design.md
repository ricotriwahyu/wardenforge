# Antarmuka, interaksi dan sistem visual

Isi: cakupan, brief, argumen visual, mockup, arah, menurut jenis layar, urutan kerja, orientasi awal, sistem desain, periksa sendiri. Setelah itu buka [detail visual](visual-craft.md) untuk angka, [ciri UI generik](ui-tells.md) sebelum menulis UI baru dan untuk pembersihan, [gaya](styles.md) untuk sistem bernama, [platform](platforms.md) untuk iOS, Android dan web, serta [tinjauan](review.md) untuk audit.

## Tentukan seberapa banyak yang diubah

- **Sehat:** katakan begitu, tawarkan dua atau tiga penghalusan kecil dengan nilai pasti, dan terapkan hanya bila pengguna setuju.
- **Ringan:** perbaiki temuannya. Pertahankan palet, huruf, tata letak dan gambar; gagasan yang lebih besar masuk laporan.
- **Berat:** pola generik di seluruh layar, tugas yang terhalang atau informasi palsu. Sepakati arah dulu, lalu kerjakan semua tahap.
- **Penghalusan mempertahankan, desain ulang mengganti.** Penghalusan menjaga identitas, perilaku, teks dan semua yang di luar cakupan. Desain ulang menjaga kebenaran produk, isi, fungsi dan batasan. Jangan memoles tampilan yang sudah ditolak pengguna, dan jangan menyelipkan desain ulang ke dalam pemolesan.
- Bagian atau halaman yang ditambahkan ke sistem yang ada memakai huruf, warna dan komponennya; yang berbeda hanya susunannya. Tidak adanya dokumen desain bukan berarti tidak ada identitas: baca dari kodenya. Tanya sebelum mengubah struktur navigasi, identitas visual, kontrol yang sering dipakai atau dependensi.

## Brief

Jawab dulu hal berikut dari proyek, lalu ajukan paling banyak dua atau tiga pertanyaan untuk sisanya: siapa yang datang dan dalam situasi apa; satu hal yang harus mereka lakukan atau pahami; apa yang benar di sini dan tidak di tempat lain; isi nyata dengan jumlah terkecil, lazim dan terbesar; status yang penting; apa yang tidak boleh disentuh; seberapa jadi hasilnya (penjajakan, satu layar jadi atau alur penuh); apa yang membuat hasil rapi tetap terasa salah. Jangan menanyakan nilai CSS atau menyelipkan usulan tampilan ke dalam pertanyaan. Bila hanya diminta merencanakan, kembalikan tugas dan audiens, hasil dan buktinya, arah, cakupan, status dan rentang isi, interaksi, batasan dan keputusan yang masih terbuka, lalu berhenti.

## Pilih argumen visual

Lengkapi kalimat ini sebelum memberi gaya: "Pengunjung harus melihat ___ lebih dulu karena ___." Dasarkan komposisi pada satu bahan nyata: lipatan cetakan, skala peta, label kopi, geometri lapangan. Ulangi logikanya di dua tempat yang berguna, misalnya potongan gambar dan penanda navigasi. Jika hanya nama produk yang perlu diganti untuk klien lain, pikirkan lagi gagasannya.

Untuk brief terbuka:

1. Tulis halaman yang selalu dibuat kategori ini dan kebalikannya yang mudah ditebak. Keduanya jalan buntu. Begitu juga tafsir harfiah atas nama atau metafora produk dan alat milik audiens sendiri, seperti terminal untuk pengembang; pakai paling banyak satu dari masing-masing.
2. Daftarkan sekitar tujuh benda konkret yang dihafal audiens: terbitan, notasi, tempat, ritual, kemasan, papan tanda. Jika lebih dari tiga berbahan sama, gali lagi. Tanyakan benda ini dulu berbentuk apa, sebelum ada web. Untuk layar kerja dan bacaan, alat milik audiens sendiri tidak pernah menjadi sumbernya.
3. Olah yang terbaik menjadi dua atau tiga arah utuh yang berbeda dalam urutan baca, skala dan gambar, bukan warna. Beri tiap arah nama yang akan dipakai seorang teman, satu kalimat tentang rupanya, tampilan pertama, interaksi khas dan risikonya yang jujur. Tawarkan hanya yang benar, terjangkau dan berlaku di seluruh layar. Sertakan pilihan lazim bila mungkin diinginkan pengguna; jika itu yang dipilih, minta dua atau tiga produk sejenis dan samai mutunya tanpa ironi.
4. Untuk identitas baru, biarkan pengguna memilih. Untuk halaman baru yang utuh dalam identitas yang ada, tawarkan dua atau tiga susunan. Jika mereka sudah meminta langsung dikerjakan, pilih arah yang paling memudahkan keputusan berikutnya dan nyatakan asumsinya. Jangan tampilkan lagi arah yang ditolak; setelah dua putaran ditolak, tanyakan sifat apa yang kurang.

Gaya, zaman, huruf atau palet yang sudah ditetapkan mengalahkan pedoman ini. Produk yang disebut sebagai rujukan menentukan standar mutu, bukan rupanya, kecuali pengguna bilang begitu. "Tenang" atau "tanpa sensasi" menjelaskan perilaku produk, bukan halaman yang membosankan; pakai seluruh rentang gaya yang diminta, dan jangan melunakkan arah yang sudah dipilih di tahap berikutnya. Bangun teknik yang disebut gagasannya, bukan gambar diamnya. Untuk perbaikan terarah, pertahankan arah yang ada.

**Dari mockup yang disetujui.** Perlakukan sebagai kontrak. Samakan tata letak, skala, huruf, bahan dan latar; ukur besar dan tebal huruf, lalu pakai huruf terdekat yang bisa diperoleh. Salin kata-katanya persis, kecuali salah eja yang jelas, yang Anda betulkan dan laporkan, dan jangan menambah garis, label atau wadah yang tidak ada di sana. Bagian yang dilukis, difoto atau bertekstur dikirim sebagai gambar, bukan tiruan CSS, SVG atau clip-path maupun potongan mockup, dengan ukuran 1,5 kali tampilan atau lebih; teks dan kontrol tetap asli. Jika Anda tidak bisa membuat atau memperoleh gambarnya, sisakan ruang berlabel dengan ukuran yang tepat dan minta asetnya. Catat asal tiap gambar, periksa gambar potong di latar terang dan gelap, dan jangan pernah menyajikan gambar buatan sebagai foto asli atau bukti. Bagian yang tidak digambarkan mengikuti sudut, garis dan palet yang sama. Bangun dan bandingkan tampilan pertama sebelum sisanya, dan pertahankan dari lebar 1280 sampai 1600. Bandingkan pada ukuran sama, bagian demi bagian, dan catat tiap penyimpangan beserta alasan akses, isi atau pengguna yang memaksanya. Menghilangkan gambar adalah keputusan pengguna. Setelah tampilan pertama diterima, jangan mengubahnya.

## Arah dalam enam baris

- **Produk:** apa yang dikerjakan dan untuk siapa.
- **Pemakaian:** di mana dan bagaimana: satu tangan di kereta, seharian di meja, sebulan sekali saat urusan pajak. Ini menentukan kepadatan, ukuran target dan kontras.
- **Karakter:** dua atau tiga kata konkret, misalnya "tepat, tenang, agak kering". Bukan bersih, modern, ramping, minimalis atau premium.
- **Titik terang:** satu atau dua tempat yang mendapat warna dan perhatian, dipilih dari isinya.
- **Ciri khas:** satu detail kecil yang hanya dimiliki produk ini, dipakai konsisten.
- **Tampilan pertama:** apa yang ada, seberapa besar, di mana aksi utamanya. Jika bunyinya seperti suasana hati, keputusannya belum dibuat.

## Menurut jenis layar

- **Meyakinkan** (landing, harga, acara): tawaran, bukti dan aksi yang berfungsi jelas dalam hitungan detik. Perlihatkan produk atau tempatnya sedang bekerja, dan aksi utamanya dalam bentuk yang berfungsi, seperti kolom pencarian atau jadwal kosong, bukan tautan ke sana. Asimetri, huruf besar, ilustrasi dan tekstur boleh bila membawa identitas. Tampilan pertama adalah argumen, bukan kepala halaman. Teruskan arahnya ke navigasi, tombol, input dan tautan, selingi bagian padat dan lengang, dan akhiri dengan penutup yang nyata.
- **Mengoperasikan** (dasbor, admin, checkout): pada pandangan pertama harus terlihat sebagai produk yang layak di kategorinya. Tema hanya menyumbang huruf, palet, kepadatan dan satu ciri khas; tidak pernah tata letak, navigasi atau kontrol. Mulai dari kesejajaran, kontrol yang stabil, status dan kepadatan. Tandai butir yang sedang atau akan dikerjakan di dalam daftarnya, bukan mengulangnya di panel dengan tombol yang sama; jaga tetap terlihat di daftar panjang, dan redupkan yang sudah selesai. Lihat hari nyata yang paling ramai, bukan hanya baris contoh. Status yang berbeda arti harus terlihat berbeda. Belum disentuh, belum disimpan, sedang disimpan, gagal dan selesai harus bisa dibedakan dari jarak selengan, di seluruh baris dan bukan hanya lewat label kecil, dan tombol pada butir yang selesai diredupkan. Di ponsel, taruh kemajuan, masalah berikutnya beserta namanya dan aksi penyelesai di bilah yang terjangkau ibu jari. Rasa akrab adalah kelebihan.
- **Membaca** (dokumentasi, artikel): bingkainya membawa identitas; kolom bacanya tetap tenang. Pembaca selalu tahu sedang di mana dan apa berikutnya. Rancang dengan isi tersulit: contoh kode, tabel lebar. Jaga sekitar empat halaman atau kurang per tingkat, dengan tautan terkait di akhir.
- **Mengalami** (portofolio, galeri): karyanya memimpin, perangkat antarmukanya mundur, satu keputusan per layar.

Nilai titik fokus pada ukuran kecil, aksi utama pada ukuran kerja, serta status dan urutan dalam skala abu-abu. Coba label panjang, tanpa gambar, dan satu aksi yang tidak tersedia. Data peragaan boleh ditulis penuh tetapi wajib diberi label, dengan daftar yang harus diganti; harga, pelanggan, tolok ukur dan kemampuan tidak boleh dikarang. Pakai gambar asli atau berlisensi, satu gambar yang menentukan lebih baik daripada lima yang biasa. Cari benda yang sebenarnya, bukan kategorinya, dan pastikan tiap gambar termuat. Jangan menambal gambar yang tidak ada dengan gradien, kaca atau kotak ikon. Gaya ukiran atau tinta butuh garis dan arsir, bukan isian datar. Tanpa bahan palsu seperti bevel CSS atau logam cetak. Jangan pernah memakai lambang kebencian, supremasi atau militerisme sebagai hiasan; dokumentasi faktual dikecualikan. Jangan tinggalkan catatan arah di komentar, elemen tersembunyi atau props.

**Contoh:** untuk "buatkan dasbor keuangan", putuskan dulu apakah tujuannya menangkap kejanggalan atau menelusuri tren. Bila yang ada hanya daftar transfer, kelompokkan menurut keputusan, sejajarkan nominal dan sediakan jalur periksa yang aman. Jangan mengarang grafik, saldo atau laju pertumbuhan.

## Urutan kerja

Telusuri satu perjalanan utama dari niat sampai bukti selesai sebagai pengunjung baru, pengguna lama yang terburu-buru, dan orang yang memakai papan ketik, pembaca layar atau teks terbesar. Catat yang sudah berfungsi supaya selamat. Rekam tautan, kolom, handler, test ID dan rute sebelum menyunting. Perbaiki token, lalu komponen bersama, lalu layar. Di tiap layar selesaikan satu tahap sebelum lanjut:

1. **Status dan aksi.** Bedakan memuat, ada hasil, terbukti kosong, gagal, luring dan tidak pasti. Untuk tiap status, tentukan apa yang dilihat pengguna, yang bisa dilakukan dan cara pulihnya. Jangan tawarkan ulangi untuk aksi berdampak selama hasil pertamanya belum diketahui. Letakkan peringatan dekat keputusan.
2. **Jarak dan tata letak.** Satu fokus utama per konteks, kontrol dekat sasarannya, tepi dan angka sejajar.
3. **Warna dan ikon.** Tiap peran punya tugas; satu keluarga ikon.
4. **Teks.** Kata benda milik produk: "Jatuh tempo minggu ini", bukan "Ringkasan". Lihat [tulisan](writing.md). Teks dikerjakan sebelum huruf, karena panjang judul menentukan ukurannya.
5. **Huruf.** Peran, lebar baris, angka.
6. **Buang gangguan.** Hiasan tanpa fungsi dihapus. Jika hasilnya jadi tanpa identitas, kembalikan satu ciri asli yang bermakna dan bandingkan keduanya.
7. **Data.** Satuan, rentang, skala, sumber dan periode pembanding. Nol berbeda dari tidak ada data. Pertahankan nilai dan jenis grafik selama pembersihan. Tambahkan ringkasan atau tabel bila perlu.
8. **Gerak.** Hanya setelah yang lain tidak berubah lagi.
9. **Ketahanan.** Sempit dan lebar, teks panjang, zoom, tema, fokus, kontras, target, papan ketik, area aman.

## Orientasi awal dan keadaan kosong

Antar orang ke momen pertama yang membuktikan produk ini layak dipakai; jangan mengajarkan seluruh produk.

- Minta hanya yang diperlukan sekarang dan jelaskan alasannya. Tampilkan kemajuan, dan jangan pernah mengunci antarmuka selama tur. Tawarkan nilai bawaan yang masuk akal, data contoh atau templat, dan tombol lewati yang terlihat. Kembalikan orang ke tempat semula. Beri perkiraan waktu yang jujur.
- Perkenalkan satu sampai tiga gagasan, masing-masing di tempat dipakainya. Tur, bila memang perlu, terdiri dari tiga sampai tujuh langkah pada kontrol asli, bisa dilewati dan diulang, dan mengajarkan tugasnya ("Buat proyek"), bukan tombolnya. Hal berisiko tinggi pantas mendapat ruang latihan. Umumkan fitur baru di tempat dipakainya dan bisa ditutup. Simpan bantuan dan petunjuk pintasan di tempat dipakainya.
- **Pertama kali:** apa yang akan muncul di sini, kenapa berguna, satu aksi. **Sudah beres:** sentuhan ringan. **Tidak ada hasil:** ubah kata kunci atau hapus filter. **Tanpa izin:** alasannya, dan cara mendapat akses. **Gagal:** apa yang terjadi dan ulangi.
- Ingat penutupan per akun dan versi. Nilai dari waktu sampai manfaat pertama, bukan dari selesainya tur.

## Mendokumentasikan atau mengekstrak sistem desain

- Kecuali proyek punya format sendiri, tulis `DESIGN.md` di akar: token YAML dulu (`colors`, `typography`, `rounded`, `spacing`, `components`), yang menang atas prosa, lalu bagian di bawah.
- Catat yang dipakai kode, terpisah dari yang Anda usulkan: gambaran umum, warna, tipografi, tata letak, kedalaman, bentuk, komponen, boleh dan jangan. Pakai judul standar formatnya dalam bahasa Inggris: Overview, Colors, Typography, Layout, Elevation & Depth, Shapes, Components, Do's and Don'ts. Namai warna menurut peran atau karakter, bukan nomor rona. Jangan mengarang token yang tidak dipakai. Kumpulkan nilai dari variabel CSS, berkas tema dan gaya terhitung; pertahankan format warna dan nama skala proyek; sebutkan breakpoint, status komponen dan, bila tidak ada, tulis "tanpa bayangan". Deskripsi dulu, lalu nilainya: "melengkung halus (8px)". Lewati bagian kosong dan pertahankan bagian yang tidak Anda kenali. Batasi token komponen pada warna, huruf, radius, padding dan ukuran. Tanyakan karakter, nama warna dan yang harus dihindari kepada pengguna. Sebelum ada kode, tulis bibit berlabel dengan nilai terbuka ditandai dan tanpa komponen.
- Ekstrak komponen atau token setelah tiga pemakaian atau lebih dengan maksud sama. Dua tombol yang mirip tetapi berbeda arti tetap terpisah. Komponen hasil ekstraksi dikirim lengkap dengan jalur papan ketik, fokus, status dan catatan pakai.
- Rencanakan nama, varian dan migrasi; ganti semua pemakaian; hapus salinan lama; periksa kesamaan rupa dan perilaku. Bila belum ada, tanyakan di mana sistemnya disimpan. Bila dokumen desain sudah ada, tawarkan segarkan, timpa atau gabungkan.
- Golongkan penyimpangan sebelum memperbaikinya: token hilang, salinan sekali pakai, konsep tidak cocok atau cacat setempat.
- Dengan persetujuan pengguna, simpan catatan proyek satu halaman: stack, platform, tugas utama, merek, pengecualian yang diterima beserta alasannya, wilayah terlarang. Jangan angkat lagi pengecualian yang sudah diterima.

## Periksa sendiri

1. Tutup logonya. Bisakah ini milik produk lain? Apa yang diingat orang sejam setelah melihat tampilan pertama saja?
2. Akankah pesaing mendapat layar yang persis sama dari permintaan yang sama? Jika ya, ubah satu keputusan dan sebutkan.
3. Apakah jumlah wadah berkurang, dan tiap warna punya arti?
4. Apakah isi nyata milik pengguna lebih banyak daripada sebelumnya, bukan lebih sedikit?
5. Apakah kontrol tugas utama di tempat yang sama atau lebih baik, dalam jangkauan satu ibu jari atau beberapa kali Tab?
6. Apakah tautan, kolom dan handler cocok dengan catatan awal?
7. Jika bisa memanggil peninjau baru, beri hanya tangkapan layar dan satu baris tentang produknya, lalu tanyakan apa yang terlihat generik. Satu kali lihat, satu kumpulan perbaikan, satu kali memastikan.
8. Apa yang tidak Anda periksa?
