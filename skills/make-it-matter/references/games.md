# Game: putaran kerja, rasa, desain dan suara

Perbaiki yang sudah ada. Pertahankan cerita, tata letak dan arah seni kecuali pengguna meminta lain. Buka [grafis](games-graphics.md) untuk rupa dan dunia, [resep](games-recipes.md) untuk nilai awal yang pasti, [optimasi](games-optimization.md) untuk kecepatan dan catatan mesin. Isi: bertanya, putaran kerja, batas frame, pengarahan, apakah ini game, panduan pemain, rasa, animasi, pertarungan, kesulitan, level, teka-teki, ketegangan, cerita, HUD, sentuhan, suara, pengujian.

## Tanyakan hanya yang mengubah pekerjaan

Periksa proyek dan perangkat kerasnya dulu. Paling banyak tiga pertanyaan, satu kali.

- "Perbaiki ini": jangan bertanya kecuali dua tafsir menghasilkan pekerjaan berbeda.
- "Buatkan dunia": jenisnya, tingkat grafis, komputer sasaran bila bukan yang ini.
- "Buatkan senjata, mobil, ruangan": realistis atau bergaya, dan gambar rujukan.
- Pengguna tidak suka hasilnya: bagian mana, dan gambar yang diinginkan. Jangan menebak dua kali.
- Cahaya, material dan penataan yang lebih baik di dalam permintaan tidak butuh izin tambahan. Tawarkan pilihan saat bertanya, dan janjikan kenaikan hanya setelah percobaan.

## Putaran kerja

1. **Lihat.** Jalankan build asli dan ambil gambar dari kamera tetap, atau mainkan bagiannya. Jika tidak bisa dijalankan di sini, minta klip dan waktu frame, lalu tandai hasilnya **belum terverifikasi**. Jika mesin gamenya terpasang, muat dan jalankan tiap skrip yang Anda serahkan, tanpa tampilan bila perlu; jika tidak, katakan tidak ada yang dijalankan. Skrip pengganti tetap mengerjakan semua yang dikerjakan skrip lama, seperti membalik sprite, mengatur ulang saat respawn dan mengabaikan input saat jeda. Cocokkan tiap angka di teks dengan kodenya, dan sebutkan pivot serta layer yang diasumsikan. Tetapkan batas frame sebelum perubahan pertama.
2. **Sebut kesalahannya** dengan kata biasa: "dindingnya satu warna datar", "pemain hanya menekan E".
3. **Perubahan terkecil, dampak terbesar.** Rupa: cahaya, material, bentuk, penataan, pascaproses. Kecepatan: ukur, lalu biaya terbesar.
4. **Ubah satu hal** di balik sakelar, atau simpan build lama.
5. **Buktikan:** jenis build, perangkat, resolusi, preset, kamera, rute, seed dan durasi yang sama. Bandingkan dulu dua jalan tanpa perubahan untuk mengetahui deraunya. Tidak ada kenaikan berarti buang dan catat bahwa itu gagal. Jika frame hanya tersendat satu kali, rekam ulang dulu sebelum menyalahkan perubahannya.
6. **Optimalkan**, juga setelah kerja grafis, dan laporkan segitiga, draw call dan milidetik sebelum dan sesudah. Lalu periksa sekali lagi daftar [mata tajam](games-graphics.md).
7. **Putaran regresi:** benda melayang, saling tembus, jalur tertutup, teks tidak terbaca, file save.
8. **Catat** keputusan, alasan dan angkanya.

**Tangkapan tetap.** Simpan posisi dan sudut kamera bernama dalam satu berkas dan tambahkan sakelar debug yang memindahkan kamera, menunggu gambar tenang, menyimpan PNG dan mencatat waktu frame. Unreal punya `BugIt`, `BugItGo` dan `HighResShot`. Animasi dan partikel berbeda tiap jalan, jadi selisih gambar menunjukkan ke mana harus melihat, bukan mana yang lebih baik.

## Batas frame

Anggaran dalam milidetik = 1000 / FPS sasaran: 33,3 pada 30, 16,7 pada 60, 8,3 pada 120. Ambil sasaran dari proyek; bila tidak ada, dari tingkat grafis yang dipilih; bila tidak ada juga, 60 FPS di komputer ini, dan katakan begitu.

- Dua angka harus muat di tempat terberat: **median 10% di bawah** batas dan **1% frame terlambat** tetap di dalamnya.
- Perubahan yang melewati batas dioptimalkan, diganti versi lebih murah atau dibuang. Beri tahu pengguna harga keduanya. Hanya pengguna yang menaikkan batas. Efek yang tetap mereka inginkan walau mahal masuk ke tingkat lebih tinggi atau opsi yang mati secara bawaan.
- Sudah lewat batas sebelum mulai: percepat dulu; sebelum muat, tidak ada perubahan yang boleh menambah waktu. Setelah sasaran tercapai, berhenti mengoptimalkan.
- Batas hanya terbukti di komputer yang diukur. Anggaran bukan pengukuran.

## Keluhan mana, berkas mana

| Keluhan | Baca |
|---|---|
| Kotak-kotak, datar, plastik, kosong, "buatan AI", dunia baru, benda, 2D, tingkat grafis | [Grafis](games-graphics.md) |
| Luar ruang datar, berkas matahari, ruang gelap, danau, isi ulang kaku, ayunan lemah, lompatan mengambang, piksel buram | [Resep](games-recipes.md) |
| FPS rendah, tersendat, panas, memori, pemuatan, DLSS, FSR, pengaturan mesin | [Optimasi](games-optimization.md) |
| Membosankan, membingungkan, tidak adil, sunyi, kaku | Berkas ini |

Beberapa sekaligus: yang salah dulu, lalu kejelasan, rupa dan kecepatan.

## Apakah ini sudah jadi game

Tulis apa yang dilakukan pemain tiap 30 detik dan hitung kata kerjanya. Jika "jalan, tekan tombol, baca" sudah mencakup semuanya: ubah membaca menjadi menemukan; tambahkan interaksi yang ditahan atau berirama; biarkan pemain menghubungkan petunjuk dan bisa salah; beri tiap bab satu mekanik baru (perkenalkan, kembangkan, belokkan, tutup); tawarkan tempat opsional yang menuntut cahaya, waktu atau suara; tunjukkan akibat sebuah pilihan dalam hitungan menit. Selingi ketegangan, kelegaan dan penemuan, tanpa dua dialog panjang berurutan. Akhirnya menuntut pemakaian tersulit dari yang sudah dipelajari.

## Panduan pemain

- Satu tujuan yang sedang berlaku, kata kerja dan tempat: "Bawa ceret ke kompor". Tujuan maju pada saat aksinya terjadi.
- Cahaya, suara, jalur dan warna memandu lebih dulu; penanda belakangan. Benda yang bisa dipakai terlihat bisa dipakai.
- Pisahkan yang wajib dari yang opsional secara terlihat. Ajarkan kontrol satu per satu di tempat aman. Pemain selalu tahu di mana, kenapa dan apa berikutnya; setelah pergantian adegan, dalam sepuluh detik.
- Jangan pernah menghukum karena aturan tersembunyi. Saat keluar terlalu dini, katakan apa yang kurang.

## Rasa

- Jawaban yang terlihat atau terdengar atas input di bawah 100ms. Tampung input, izinkan coyote time, pakai kurva percepatan dan pengereman.
- Tiap aksi mengubah sesuatu: suara, gerak kamera kecil, partikel, status. Sediakan sakelar untuk guncangan, ayunan kepala dan motion blur.
- Gerak memakai waktu, bukan frame. Nyatakan satuan, sumber waktu, perilaku saat jeda dan apa yang terjadi pada lonjakan 500ms. Skrip yang menulis transform tiap frame mendapat node sendiri dengan pose diam nol; offset disimpan di induk atau anaknya. Jalankan fisika pada langkah tetap dan interpolasikan gambarnya. Uji pada 30, 60 dan 120 FPS.
- Pintu punya berat, cocok dengan suaranya, terbuka penuh dan tidak pernah mendorong atau menjebak pemain. Benda yang diambil hilang dari dunia, tampak di tangan atau inventaris dan hanya ada satu.
- Kamera tidak masuk dinding: bola tabrakan, near plane kecil, jalur cutscene diuji terhadap geometri.

## Animasi

| Terlihat | Penyebab | Coba dulu |
|---|---|---|
| Seperti robot | Linear, semua mulai bersamaan | Easing, tumpang tindih, geser tiap bagian beberapa frame |
| Tanpa bobot | Tanpa ancang-ancang atau redaman | Antisipasi, follow-through, overshoot |
| Diam yang kaku | Pose membeku | Napas, gerak aditif, variasi |
| Kaki meluncur | Kecepatan klip dan gerak berbeda | Root motion, stride warping, IK kaki |
| Meloncat | Perpindahan mendadak | Crossfade, blend space, inertialization |

Squash and stretch, lengkung gerak dan aksi sekunder tetap berlaku. Istilah untuk dicari bagi karakter: condong saat berbelok, lapisan animasi dengan mask, motion matching, retargeting, two-bone IK, FABRIK, spring bone, kain, ragdoll, blend shape wajah, viseme; untuk kerumunan dan tanaman, vertex animation texture.

- Keluar cepat, kembali lebih lambat; tahan pose kunci cukup lama untuk terbaca. Picu suara, partikel dan logika dari event animasi pada frame yang tepat.
- **Orang pertama:** field of view sendiri untuk senjata; lapisan pose dasar, isi ulang, ayunan, napas, hentakan dan kamera yang tidak saling menimpa. Putar di sekitar pergelangan atau gagang; membidik punya poros sendiri. Putar senjata 15 sampai 25 derajat dengan sedikit roll supaya sisinya terbaca, dan jangan biarkan tangan kedua menutupinya.
- **Tangan pada senjata:** target IK tangan kiri berpindah induk antara senjata, magasin dan slide; pergelangan memimpin dan lengan bawah mengikuti; petunjuk siku mencegah pembalikan; pose jari untuk gagang, pelatuk, magasin dan slide; jari bersandar di sepanjang rangka sampai menembak.
- **Isi ulang dalam ketukan:** miring, magasin jatuh, yang baru datang, berhenti keras saat masuk, slide, tenang. Amunisi berubah pada event masuknya magasin. Isi ulang taktis dan kosong berbeda. Tentukan kapan bisa dibatalkan. Hentakan kamera kecil saat magasin masuk dan slide berhenti, disetel dengan mata dan paling banyak satu atau dua derajat, membuat bobotnya terasa; sediakan sakelar. Nyaris meleset di lubang magasin pada senjata, dorongan telapak atau cek peluru menambah kehidupan.
- **Hentakan:** ke belakang dan ke atas dalam satu atau dua frame, kembali dengan pegas; hentakan kamera lebih kecil dari senjata; kilat laras dan asap bersama tembakan, selongsong pada event pelontaran.
- Nilai dari kamera pemain pada kecepatan seperempat dan penuh: tangan menembus bagian, bagian berpindah tiba-tiba, kamera menembus model, suara terlambat.

## Pertarungan dan kesulitan

- Serangan punya fase antisipasi, aktif dan pemulihan; musuh memberi tanda sebelum melukai. Serangan hanya dimulai dari jarak yang bisa dicapai hitbox-nya. Hitbox memihak pemain; kebal sebentar setelah terkena. Tampung input serangan dan tentukan kapan gerakan bisa dibatalkan.
- Satu pukulan memadukan hit stop, guncangan sebanding tenaganya, kilatan, dorongan, partikel dan suara di titik kontak. Hit stop menghentikan semua yang ada di senjata, termasuk pegas dan ayunan, atau senjatanya bergeser saat seharusnya tersangkut.
- Peran musuh menuntut jawaban berbeda. Batasi penyerang serentak dengan attack token.
- Perkenalkan ancaman sendirian, lalu gabungkan; beri istirahat setelah tiap puncak. Catat di mana orang mati, berhenti atau menimbun. Ubah angka satu per satu di berkas data. Periksa sumber, pengeluaran, waktu membuka dan strategi yang mengalahkan semua yang lain.
- Opsi bantuan (kecepatan, kerusakan, bidikan) mengubah tantangan tanpa membuang isi.

## Level dan teka-teki

- Susun balok kasar dengan ukuran nyata dulu: lebar pintu, anak tangga, lompatan, jangkauan. Pakai penanda, garis pandang, putaran kembali ke tempat yang dikenal, tempat mengintai dan berlindung, serta gerbang lewat kunci, cahaya atau pengetahuan. Variasikan skala dan cahaya antartempat. Peta boleh kembali pada jam atau cuaca lain bila ada yang berubah di dalamnya. Hiasan tidak bisa menyelamatkan rute yang membingungkan.
- Petunjuk berada di jalur yang dilalui pemain dan dipahami sebelum atau tidak lama setelah kuncinya. Jawabannya mengikuti dunianya; penguji yang tidak tahu bisa menjelaskan kenapa itu benar. Sediakan tangga tiga petunjuk setelah gagal.
- Setelah terpecahkan: umpan balik kuat, perubahan yang terlihat, tujuan berikutnya. Jangan pernah membuat pemain terkunci: pergi, simpan, muat dan kerjakan langkah di luar urutan.

## Ketegangan dan cerita

- Suara, lalu jejak, lalu siluet, lalu kontak. Sunyi membuat momen kerasnya berarti. Benda boleh berubah saat pemain berpaling. Langgar aturan ruang aman satu kali.
- Mekanik mengendap-endap memperlihatkan aturannya: penglihatan dan pendengaran menurut permukaan dan kecepatan; patroli, curiga, mencari, mengejar, kembali, masing-masing dengan suaranya; tempat sembunyi; alat pengalih; checkpoint dekat. Sebuah pengatur menjaga ancaman tetap dekat, bukan menempel, dan mengendur setelah pengejaran.
- Pemain tahu pertanyaannya, bukan jawabannya. Dokumen punya penulis, pembaca dan alasan, dan tampak dibuat orang tempat itu. Papan tanda, surat dan catatan butuh tulisan tangan, kertas, keausan dan ejaan yang cocok. Dokumen melewatkan yang sudah diketahui keduanya. Tanam petunjuk di awal dan beri jawabannya kemudian. Tiap adegan mengubah apa yang ingin diketahui pemain berikutnya. Dialog pendek, tiap pembicara menginginkan sesuatu, dan satu baris bisa dilewati tanpa kehilangan maknanya.

## HUD, menu dan sentuhan

- Huruf, bingkai dan ikon dari dunia game. Antarmuka di dalam dunia tidak boleh menyembunyikan informasi. Satu hal yang besar. Kaitkan tiap bagian ke tepi layarnya dan pakai satu skala jarak, atau rasio layar lain merusaknya. Hindari rupa menu bawaan: kotak membulat, gradien neon, kartu seragam dan bilah gelap. Terbaca di latar terang dan gelap, pada resolusi rendah dan jarak TV. Tampilkan bagian saat penting; jaga bidang main tetap bersih. Satu huruf display dan satu huruf teks; periksa lisensi dan glif tiap bahasa.
- Pengaturan: resolusi, mode jendela, batas frame, vertical sync, preset dan opsi tunggal, upscaling, field of view, sensitivitas, subtitle, ayunan kepala, motion blur, volume terpisah, pemetaan tombol. Buka [aksesibilitas](accessibility.md) untuk pilihan tahan atau tekan sekali (hold/toggle), petunjuk warna, kilatan dan ukuran subtitle. Jelaskan opsi yang sedang tidak berpengaruh.
- Sentuhan: target sekitar 9mm, di dalam area aman, tidak tertutup ibu jari. Stik mengambang, sedikit tombol, utamakan ketukan daripada seretan presisi. Coba di ponsel kecil di tangan. Jeda dan simpan saat kehilangan fokus; lanjutkan seketika. Batasi frame ke 30 atau 60 demi baterai. Ukur setelah sepuluh menit panas.

## Suara

- **Rekaman asli, bukan derau atau bunyi bip buatan**, kecuali gayanya suara chip dan pengguna menginginkannya. Jika tidak ada yang cocok, tinggalkan dan sebutkan yang kurang. Memotong, fade, melapis, pitch, equalizer dan reverb pada rekaman asli boleh; begitu juga rekaman pengganti (foley) bila Anda mengungkapkannya.
- Pakai CC0 atau domain publik kecuali diberi tahu lain; baca lisensinya di halaman berkas itu sendiri dan catat judul, pembuat, halaman dan lisensi. "Royalty free" bukan CC0. Baca juga deskripsinya: sebagian berkas "gun reload" ternyata gagang pintu. Jangan pernah mengambil suara dari game atau film lain. Tempat yang berguna: Freesound, OpenGameArt, Wikimedia Commons, Kenney, Openverse. Berkas asli Freesound butuh akun, jadi minta pengguna mengunduhnya.
- **Potong:** beberapa milidetik sebelum transien, fade 3 sampai 10ms. Satu berkas per event, dipicu pada event animasi. Tiga atau empat take untuk suara yang sering, pitch divariasikan 2 sampai 4% dan level 1 sampai 2 dB, tidak pernah take yang sama dua kali berturut-turut.
- **Lapisi** mekanik, badan, kain dan ekor; isi ulang hanya butuh event utamanya. Awal satu pukulan sejajar dalam sekitar 5ms; pada 20ms terdengar seperti dua. Hanya ekor yang boleh datang belakangan. Loop suasana berjalan lebih dari 30 detik, ujungnya di-cross-fade dan tidak memuat kejadian yang bisa dikenali.
- Langkah kaki berganti menurut permukaan, kecepatan dan berat. Ruangan butuh suara dasar ruang (room tone) dan reverb; dinding meredam lewat ray ke sumbernya. Panggilan tunggal acak duduk di atas dasar suasana; burung diam saat ada yang keras. Orang pertama dan ketiga mendapat versi senjata berbeda. Suara antarmuka pendek, dibuat dari bahan dunianya, dengan konfirmasi, kembali dan galat yang jelas berbeda. Batasi jumlah suara menurut prioritas. Musik memakai stem dan ducking, serta sunyi sebelum momen penting. Istilah untuk dicari: HRTF, kurva atenuasi, zona reverb.
- **Mix:** suara orang, ancaman, aksi pemain, suasana, musik. Turunkan lapisan bawah 3 sampai 6 dB, jangan menaikkan yang teratas, dan potong suara lain di wilayah suara orang. Sekitar -24 LUFS di konsol dan -16 sampai -18 di ponsel dan konsol genggam, true peak di bawah -1 dBTP; di PC pilih satu nilai dan pertahankan. Limiter hanya jaring pengaman. Beri high-pass pada suasana.
- Di speaker kecil hampir tidak ada yang tersisa di bawah 400 Hz, jadi pukulan penting butuh isi pada 1 sampai 4 kHz; periksa terhadap yang berbunyi pada saat sama, dengan volume di game. Jika tenggelam, ganti rekamannya atau turunkan yang lain; menambah volume hanya memindahkan masalahnya ke headphone.
- Anda bisa mengukur clipping, kenyaringan, jeda awal, klik loop, keseimbangan kiri kanan, dan selisih terhadap frame (di bawah 30ms). Anda tidak bisa mendengar: minta pengguna mendengarkan di headphone dan speaker, dan katakan apa yang dinilai.

## Pengujian

Pemain berskrip untuk kemajuan cerita, satu dengan input asli untuk jalur tertutup, dan tombol acak di tiap layar. Lalu amati orang yang tidak tahu apa-apa selama sepuluh menit tanpa membantu, dan catat di mana mereka berhenti. Cari benda ganda, petunjuk tombol yang menembus dinding, tujuan yang basi, teks terpotong, tiap pintu dari dua sisi, dan file save di tengah kejadian.

## Laporan

Apa yang salah, apa yang berubah, gambar atau angka sebelum dan sesudah, apa yang dicoba lalu dibuang, apa yang butuh telinga, tangan atau selera manusia, dan perangkat serta adegan mana yang belum diperiksa. Jangan pernah menyebut hasil sudah optimal sepenuhnya.
