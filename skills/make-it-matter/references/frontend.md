# Implementasi frontend

Mulai dari rute nyata dan satu contoh data yang mewakili. Petakan pemilik data, platform yang didukung, kontrol dan efeknya sebelum mengubah markup. Ikuti primitif, token dan penamaan proyek. Isi: status, mutasi, komponen, isi ekstrem, gestur, ketahanan, penyelesaian.

## Status

Tulis tabel: pemicu, pesan yang terlihat, aksi yang tersedia, jalan keluar. Bedakan memuat, usang, kosong, tanpa hasil, izin ditolak, hanya baca, gagal, luring dan tidak diketahui. Tiap kontrol juga punya bawaan, hover, fokus, aktif, nonaktif dan sibuk.

- Tampilkan satu kerangka berbentuk hasil, bukan rangkaian spinner. Tampilkan kosong hanya setelah berhasil memuat. Penantian panjang menampilkan kemajuan nyata bila diketahui dan perkiraan jujur bila tidak.
- Pertahankan draf, filter, posisi gulir dan pilihan setelah galat yang bisa pulih, penyegaran dan Back. Pembaruan yang datang sendiri (jam, data langsung) membiarkan fokus dan posisi gulir di tempatnya.
- Respons lama tidak boleh menimpa hasil yang lebih baru: batalkan atau bandingkan ID permintaannya.
- Satu komponen yang gagal tidak boleh mengosongkan halaman.

| Respons | Tampilkan |
|---|---|
| 400, 422 | Kolomnya dan cara membetulkannya |
| 401 | Masuk, lalu kembali ke tempat yang sama |
| 403 | Alasannya, dan cara mendapat akses |
| 404 | Apa yang tidak ada dan jalan kembali |
| 409 | Apa yang berubah dan versi mana yang disimpan |
| 429 | Kapan boleh mencoba lagi |
| 5xx, batas waktu | Apakah aksinya mungkin sudah terjadi, lalu langkah aman berikutnya; tawarkan bantuan bila berulang |

## Mutasi

1. Satu sumber kebenaran per kolom. Validasi di klien demi kecepatan dan di server demi keamanan.
2. Jelaskan akibatnya sebelum aksi berdampak. Cegah aktivasi berulang selama menunggu. Setelah berhasil, tekanan kedua di titik yang sama tidak boleh membatalkan aksinya: jangan menukar Konfirmasi dengan Urungkan di tempat yang sama lalu memberinya fokus. Taruh Urungkan di samping status barunya.
3. Bila hasilnya tidak diketahui, cocokkan dulu sebelum mengulang. Pakai kunci idempotensi bila backend mendukung. Tombol nonaktif tidak bisa menegakkan otorisasi atau mencegah permintaan ganda di server.
4. Pembaruan optimistis hanya bila bisa dibatalkan secara terlihat. Tidak pernah untuk pembayaran, izin atau penghapusan yang tidak bisa diurungkan.
5. Tidak ada sukses palsu. Di prototipe, beri label pada operasi simulasi dan buat kegagalannya bisa diulang.

## Komponen

- Utamakan elemen asli dan komponen proyek. Perluas bagian bersama, jangan mengkloningnya.
- Pakai modal hanya bila tugasnya memang harus menyela atau fokus yang dijaga; coba dulu sunting di tempat, panel atau halaman.
- Overlay lolos dari wadah yang memotong lewat `<dialog>`, `popover` atau portal.
- Simpan status tampilan di URL lewat router, dengan mempertahankan parameter lain. Tidak ada data pribadi di sana.
- Untuk baris yang bisa diklik, bentangkan tautan namanya dan taruh kontrol lain di atasnya. Jangan menyarangkan elemen interaktif.
- Hubungkan tiap aksi yang terlihat. Pertahankan rute, nama kolom, analitik, test ID, pengembalian fokus dan perilaku papan ketik kecuali brief mengubahnya.
- `useEffect` bukan tempat untuk nilai yang bisa diturunkan. Bersihkan listener, timer, langganan dan permintaan.

## Isi ekstrem

Uji 0, 1, jumlah lazim dan 1.000 butir; nama 100 karakter; satu karakter; emoji, aksen, CJK dan kanan ke kiri; gambar hilang, null dan angka sangat besar; terjemahan terpanjang; zoom 200%.

- `min-width: 0` pada anak flex dan grid; `overflow-wrap: anywhere` untuk token panjang. Nilai yang terpotong harus bisa dibaca utuh, juga lewat papan ketik.
- Pesan ruang untuk gambar dan data asinkron. Alirkan mengikuti isi dan pertahankan satuan pembanding.
- Beri halaman atau virtualisasikan daftar panjang tanpa merusak pencarian, fokus atau posisi pembaca layar. Beri daftar besar pencarian atau filter.
- Input: `type`, `inputmode` dan `autocomplete` yang tepat; izinkan tempel; tandai wajib atau opsional secara konsisten; tampilkan validasi di samping kolom, sebelum pengiriman bila memungkinkan, tetapi biarkan orang mengirim lalu katakan apa yang kurang, bukan menonaktifkan tombol tanpa alasan; jaga kolom tetap di atas papan ketik layar.

## Gestur

Tangani `pointercancel`, `lostpointercapture`, pelepasan di luar, window blur dan penunjuk kedua. Setelah masing-masing, seretan berikutnya bekerja tanpa memuat ulang. Atur `touch-action` hanya pada permukaan seret supaya halaman tetap bisa digulir. Tambahkan tes regresi untuk tiap perbaikan gestur bila runner bisa mengirim input.

## Ketahanan

- Isi inti dan tautan bekerja sebelum skrip selesai, bila stack mengizinkan. Deteksi fitur, bukan browser.
- Beri debounce pada pencarian (sekitar 300ms); throttle kerja gulir. Uji luring, lambat dan putus di tengah permintaan.
- Perlakukan semua data yang ditampilkan sebagai tidak tepercaya: escape secara bawaan, bersihkan teks kaya, validasi skema URL.
- Sediakan jalur tanpa animasi dan isi yang terlihat tanpa skrip pemunculnya.

## Penyelesaian

1. Telusuri jalur mulus dan satu kegagalan pada hasil render dengan mouse, papan ketik dan ukuran sentuh.
2. Periksa minimal lebar 375 dan 1440, kedua tema, zoom, isi panjang dan konsol. Jalankan pemeriksaan aksesibilitas proyek, seperti axe, bila ada.
3. Bandingkan catatan tautan, kolom, handler dan test ID dengan aslinya.
4. Buang kode debug, gaya mati dan perubahan tidak sengaja.
5. Periksa lagi [aksesibilitas](accessibility.md), dan ukur keterlambatan nyata dengan [performa](performance.md).
