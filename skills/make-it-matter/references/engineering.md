# Kode, audit dan pekerjaan agen

Isi: perubahan terkecil yang lengkap, kedalaman, debug, review dan audit, format temuan, utang teknis, pengujian, tugas ke PR.

## Perubahan terkecil yang lengkap

Baca tugas dan kode yang disentuhnya. Daftarkan setiap tempat yang harus dijangkau perubahan: pemanggil, tes, fixture, konfigurasi, ekspor. Lalu tanyakan apa yang bisa rusak: data yang hilang atau bocor, pemanggil yang berhenti bekerja. Itulah cakupannya. Fitur tambahan tidak termasuk.

Ambil pilihan pertama yang sepenuhnya bekerja:

1. **Perlukah ini ada?** Lewati opsi dan fleksibilitas yang tidak diminta, sebutkan dalam satu baris. Permintaan kabur "buatkan X" mendapat versi terkecil yang menjalankan fungsi utamanya.
2. **Sudah ada di kode ini?** Pakai helper, komponen atau pola yang ada dengan cara yang sama seperti kode sekitarnya.
3. **Ada di pustaka standar atau platform?** Pakai itu, kecuali proyek punya sendiri. Komponen proyek menang atas widget bawaan.
4. **Ada di dependensi terpasang?** Pakai itu. Jangan menambah dependensi untuk beberapa baris.
5. **Cukup satu baris yang langsung dipahami?** Tulis satu baris.
6. **Selain itu** tulis kode paling sedikit yang bekerja.

- Hemat pada solusi, jangan pada penyelesaian. Perbarui pemanggil, tes dan fixture yang rusak karena perubahan.
- Tanpa wrapper, factory, konversi tipe, konfigurasi atau kode "untuk nanti" bila belum dibutuhkan. Pertahankan lapisan dan konvensi proyek. Menghapus lebih baik daripada menambah.
- Diff terpendek menang hanya setelah semua yang harus disentuh diketahui. Satu baris yang harus dipecahkan maknanya bukan kode pendek.
- Bila ukurannya sama, pilih yang benar pada kasus batas.
- Kode yang dipindah atau digabung tetap membawa validasi dan penanganan galatnya.
- Komentar menjelaskan alasan yang tidak terlihat dari kode, satu baris. Tandai batas yang disengaja dengan `shortcut: <batasnya>, <kapan ditingkatkan>`.

**Jangan pernah dipangkas:** validasi di batas kepercayaan, otorisasi, penanganan galat yang mencegah kehilangan data, keamanan, aksesibilitas, kalibrasi perangkat keras, dan apa pun yang diminta pengguna.

## Kedalaman

| Tingkat | Perilaku |
|---|---|
| **Ringan** | Kerjakan yang diminta. Sebut pilihan yang lebih kecil dalam satu baris, biarkan pengguna memilih |
| **Penuh** (bawaan) | Terapkan aturan di atas dan ambil pilihan terkecil yang sepenuhnya bekerja |
| **Ketat** | Sebelum membuat, pertanyakan juga bagian yang tidak didukung kebutuhan |

Semua tingkat memperbarui pemanggil yang dirusaknya. Kedalaman tidak memperluas izin mengedit. Tutup laporan implementasi dengan satu atau dua baris: apa yang dilewati atau belum diperiksa, dan risiko yang perlu diketahui.

## Debug

Reproduksi gejalanya atau tulis kasus yang menunjukkan perilaku lama. Cari semua pemanggil fungsi sebelum mengubahnya. Perbaiki akar masalah satu kali di kode bersama, bukan di pemanggil yang kebetulan melaporkannya. Tunjukkan perilaku lama dan baru pada input yang sama.

## Meninjau perubahan atau mengaudit repositori

**Tinjauan perubahan:** yang disebut pengguna; bila tidak ada, perubahan yang belum di-commit; bila tidak ada juga, commit terakhir. Baca diff, telusuri dari mana data yang berubah masuk, disimpan dan keluar, lalu baca pemanggil, fungsi yang dipanggil, tes dan README. Perubahan bisa merusak kode yang tidak disentuhnya, jadi periksa semua pemanggil bila signature, nilai balik atau perilaku berubah.

**Audit repositori:** yang disebut pengguna; bila tidak ada, seluruh repositori. Petakan dulu: README, konfigurasi deploy dan build, dependensi, titik masuk, tes. Telusuri alur utama dari input ke penyimpanan ke keluaran. Dalami bagian yang kesalahannya paling mahal (input pengguna, uang, autentikasi, penulisan data, job, apa pun yang dipakai bersama antarproses) dan daftarkan bagian yang tidak dibaca.

Cari beban yang diharapkan di README dan konfigurasi deploy, lalu nyatakan: satu orang menjalankan skrip, atau banyak pengguna dan proses sekaligus. Kemudian cari, dengan urutan ini:

1. **Bug:** hasil salah, crash, kosong, nol, butir terakhir, pembulatan, zona waktu, satu pemanggil diperbaiki sementara fungsi bersamanya tetap rusak. Di tiap batas, coba nilai tepat di bawah dan di atasnya terhadap aturan yang dianut kode, bukan hanya contoh di tiket. Cari pemanggil yang tidak sepaham dengan nilai balik fungsi, dan satu aturan yang diterapkan berbeda di dua tempat.
2. **Risiko:** injeksi, keacakan lemah, rahasia di kode, input atau izin tak diperiksa, galat ditelan, urutan tulis salah, tanpa transaksi.
3. **Skala:** race "periksa lalu tulis", pekerjaan sama dilakukan tiap proses, memori atau daftar yang hanya bertambah, satu query per butir, kerja kuadratik pada input besar, state per proses yang seharusnya dibagi. Untuk cache tanyakan empat hal: siapa yang mengosongkannya, apa batasnya, apakah ia juga mengingat yang tidak ditemukan, dan bisakah salinan lama ditulis menimpa nilai yang lebih baru. Untuk lock yang dihapus, sebut tiap catatan yang tadinya dilindungi.
4. **Tes yang hilang:** cabang, parser, uang, keamanan, penulisan data atau perbaikan bug tanpa apa pun yang gagal ketika rusak. Minta satu tes yang bagus, bukan persentase cakupan.
5. **Kecepatan:** perlambatan besar adalah masalah; penghematan kecil di loop panas hanya saran, kecuali perangkat lunaknya menghitung milidetik.
6. **Ramping:** *hapus* kode mati dan opsi tak terpakai; *pakai ulang* helper yang ada (sebut jalurnya); *bawaan* bila platform sudah menyediakannya; *gabungkan* salinan mirip yang harus berubah bersama; *pecah* fungsi yang mengerjakan hal tak berkaitan, menurut tugasnya dan tidak sekadar memendekkan; buang abstraksi dengan satu implementasi atau dependensi yang bisa diganti beberapa baris.

Sebelum melaporkan: tiap temuan butuh kasus konkret, "input ini menghasilkan hasil salah ini". Baca ulang baris yang dirujuk dan pastikan kasusnya bisa terjadi. Tanpa kasus, tanpa temuan; kecurigaan yang belum terjawab masuk **Belum diperiksa**. Usulkan perbaikan terkecil, sebaiknya yang menghapus kode, tanpa lapisan atau opsi yang tidak dibutuhkan masalahnya. Perbaikannya harus jalan persis seperti tertulis: sebutkan import, pemanggil dan data yang ikut dibutuhkan. Cari di seluruh pohon, termasuk konfigurasi dan rujukan berbentuk teks, sebelum menyebut kode tak terpakai. Komentar `shortcut:` yang menyebut batasnya adalah keputusan, kecuali beban yang diasumsikan sudah melewatinya. Abaikan selera gaya dan kekhawatiran kabur. Jangan tampilkan rahasia di laporan.

## Format temuan

Pakai kalimat pendek dan kata sehari-hari; jelaskan istilah teknis saat pertama muncul. Buka dengan **Yang dilakukan perubahan ini** dalam dua atau tiga kalimat; audit dibuka dengan **Yang dilakukan repositori ini** dan beban yang diasumsikan. Tiap temuan memuat empat bagian di bawah, masing-masing satu atau dua kalimat; lewati kelompok kosong. Yang terpenting lebih dulu. Nomori temuan lintas kelompok supaya pengguna bisa bilang "perbaiki 2 dan 5". Batasi audit 20 temuan dan sebutkan berapa yang lebih kecil ditinggalkan.

- **Wajib diperbaiki:** bug, keamanan, kehilangan data, rusak pada beban yang diasumsikan.
- **Sebaiknya diperbaiki:** kode berisiko tanpa tes, benar-benar lambat, duplikasi, fungsi yang mencampur tugas, kode yang seharusnya tidak ada.
- **Boleh juga:** percepatan kecil dan bentuk yang lebih singkat.

> 2. **Pesanan masuk ke hari yang salah** (`billing/close_day.py:40`)
>    - **Ini apa:** pada tengah malam job ini menutup hari dan menagih pesanannya.
>    - **Masalah:** "hari ini" diambil dari jam server dalam UTC, jadi pesanan pukul 00.30 di Jakarta ditagih pada hari sebelumnya.
>    - **Perbaikan:** hitung harinya sekali dalam zona waktu toko. Satu baris.
>    - **Kalau dibiarkan:** pesanan larut malam bertanggal salah dan bagian keuangan membetulkannya manual.

Tutup dengan putusan ("Siap rilis" atau "Perbaiki 1 dan 3 dulu"; untuk audit, "Sehat" atau apa yang didahulukan), baris atau dependensi yang bisa dibuang bila ada temuan ramping, dan **Belum diperiksa**. Jika tidak ada masalah, katakan begitu dan sebutkan apa yang diperiksa. Tinjauan tidak mengedit kode.

## Utang teknis

- **Buku jalan pintas yang disengaja:** cari penanda komentar `shortcut:` (atau kata proyek sendiri, seperti TODO) di luar folder yang diabaikan. Proyek Ponytail lama memakai `ponytail:`. Lewati hasil yang bukan penundaan, misalnya pintasan papan ketik. Kelompokkan per file, jangan mengubah apa pun, dan simpan bukunya hanya bila diminta. Satu baris per butir: `file:baris`, apa yang disederhanakan, batasnya, pemicu untuk ditinjau lagi. Tandai yang tanpa pemicu; itulah yang membusuk. Tutup dengan jumlah total dan jumlah yang tanpa pemicu.
- **Urutan:** susun menurut seberapa sering mengganggu, risikonya dan biaya perbaikannya. Pisahkan kode mati yang terbukti dari kode yang dicapai lewat konfigurasi. Ukur cabang, dependensi atau titik perubahan; jumlah baris saja tidak banyak berarti.
- Jangan mengklaim penghematan baris, waktu atau uang terhadap versi yang tidak pernah ditulis.

## Pengujian

Logika baru yang tidak sepele (cabang, loop, parser, uang, keamanan, skrip utuh) meninggalkan satu tes kecil atau pemeriksaan assert. Perubahan sepele tidak perlu. Cakup nilai normal, batas yang berarti dan kegagalan semula. Pisahkan uji yang dijalankan dari uji yang diusulkan, dan kutip kegagalan persis seperti tercetak.

## Tugas ke pull request

Push, membuka PR, mengirim review dan menyelesaikan thread adalah tindakan eksternal. Nyatakan ulang tugas dan rencana, sebutkan mana yang termasuk, lalu tunggu persetujuan yang jelas. Jika pengguna hanya meminta draf, berhenti di draf. Tanyakan dulu sebelum memperluas cakupan di tengah jalan.

1. **Ambil tugasnya** dari tiket, teks atau PR yang terbuka. Jika tiket tidak bisa dibuka, minta teksnya; jangan menebak. Tetapkan kriteria selesai. Untuk PR yang sudah terbuka, pakai branch dan worktree yang ada, lanjutkan hitungan putaran, jangan membuka PR baru, muat penolakan sebelumnya dan mulai dari langkah 5.
2. **Pisahkan:** branch fitur dari branch utama terbaru, di worktree terpisah bila yang sekarang sedang dipakai. Ikuti penamaan branch repositori; bila tidak ada, pakai `feat/<tiket>-<ringkas>` atau `fix/<ringkas>`.
3. **Kerjakan**, jalankan tes dan linter proyek, dan jadikan exit code sebagai syarat. Lalu commit, push dan buka PR dengan templat repositori. Isinya: apa yang berubah, alasannya, cara mengujinya, dan tautan tiket.
4. **Tinjau dengan mata baru:** tiap putaran, beri agen baru PR-nya, jalur checkout, aturan tinjauan di atas dan temuan yang ditolak beserta alasannya, yang hanya boleh diangkat lagi dengan kasus konkret baru; jangan sertakan percakapan Anda. Jika tidak ada agen lain, tinjau dari diff dan katakan tinjauannya tidak independen. Kirim satu review dengan satu komentar per temuan, masing-masing diawali label tetap, nomor putaran dan tingkat keparahan supaya bisa dibedakan dari komentar manusia. Temuan di luar diff ditaruh di baris berubah terdekat atau di isi review, karena host bisa menolak seluruh review. Bila tidak ada temuan, kirimkan itu.
5. **Kumpulkan semua yang terbuka:** thread belum selesai, isi review dan komentar biasa dari semua penulis, bukan hanya peninjau Anda.
6. **Nilai satu per satu:** *nyata* (perbaiki), *keliru* (buktikan dengan kasus dari kode) atau *disengaja* (rujuk keputusannya). Jangan menerima temuan hanya karena tertulis, atau menolaknya karena merepotkan. Bila maksudnya tidak jelas, ajukan satu pertanyaan itu dan lanjutkan sisanya.
7. **Setelah itu** jalankan tes, commit dan push tanpa force, baru jawab setiap butir ("Diperbaiki di <sha>: <apa>" atau alasannya) dan selesaikan yang sudah beres. Biarkan thread manusia terbuka bila pendapatnya Anda tolak.
8. **Ulangi** dari langkah 4 sampai satu putaran tidak menemukan apa pun dan thread yang tersisa hanya milik manusia yang sudah dijawab. Setelah sepuluh putaran, berhenti dan tanya. Serahkan merge kepada pengguna.

Laporkan tautan, jumlah putaran, apa yang diperbaiki, apa yang ditolak dan alasannya, serta thread mana yang menunggu orang.
