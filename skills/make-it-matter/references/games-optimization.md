# Optimasi game dan catatan mesin

Tetapkan batas frame di [game](games.md) dulu. "Tanpa kehilangan" berarti membuang hanya kerja yang tidak bisa dilihat siapa pun; resolusi, jarak atau efek yang lebih rendah adalah pengaturan mutu dan masuk ke preset. Isi: tahapan, metode, penghambat, GPU, CPU, memori, tersendat, upscaling, preset, mesin, kejutan.

## Tahapan

1. Ketahui sasarannya: GPU, memori video, CPU, resolusi keluaran, FPS.
2. **Segitiga terhadap piksel.** 1920 kali 1080 adalah 2,1 juta piksel. Di atas sekitar dua segitiga per piksel sebagian besar tidak terlihat: pakai LOD.
3. **Digambar tetapi tidak terlihat:** di belakang kamera atau dinding, di balik kabut, sisi belakang, bagian dalam, tanaman di bawah satu piksel.
4. **Bayangan yang tidak dilihat siapa pun:** rumput, prop kecil, pohon jauh.
5. **Piksel dibayar dua kali:** overdraw daun, partikel dan kaca; efek ukuran penuh yang terlihat sama pada setengah ukuran.
6. **Frame yang tidak perlu:** menu, jendela diminimalkan, animasi jauh, AI, pantulan.
7. **Dihitung tiap frame, tidak pernah berubah:** bake cahaya dan bayangan lampu yang tidak berubah. Lihat ke sini dulu bila segitiganya sedikit dan frame-nya lambat.
8. **Upscaling terakhir.** Ia menyembunyikan biaya.
9. Bandingkan gambar; kehilangan yang terlihat dikembalikan atau masuk preset lebih rendah.

## Metode

- Waktu frame dalam ms, ditambah 1% terlambat. Catat waktu CPU dan GPU terpisah, dari hasil ekspor, dan jelaskan cara membacanya di sana. Build rilis, resolusi sama, vertical sync mati, tersambung ke listrik dan bukan baterai, pemanasan, beberapa putaran dengan urutan berganti, median.
- Matikan fitur satu per satu untuk mengetahui kemungkinan kenaikan terbesarnya; bangun ini sebagai flag debug. Penghematan saling tumpang tindih dan tidak bisa dijumlahkan.
- Jalankan build yang sama dua kali untuk mengetahui deraunya. Satu jalan bisa meleset 20%. Tutup program berat lain. GPU 100% dengan FPS tanpa batas itu wajar.

| Uji | Penghambat |
|---|---|
| Resolusi turun, jauh lebih cepat | Piksel GPU: shading, overdraw, pasca, bandwidth |
| Resolusi turun, tidak berubah, GPU sibuk | Geometri atau bayangan |
| GPU di bawah 100%, satu core sibuk | Thread utama atau render CPU |
| Lonjakan | Garbage collection, kompilasi shader, pemuatan, fisika mengejar |
| Melambat setelah beberapa menit | Panas, kebocoran, daftar yang bertambah |

Alat: profiler mesin, RenderDoc, PIX, NVIDIA Nsight, Radeon GPU Profiler, PresentMon.

## GPU

- **Shader:** pembacaan murah menggantikan noise yang dihitung, half precision di ponsel, fitur tak terpakai tidak ikut dikompilasi, kerja dipindah ke tahap vertex. Back-face culling pada mesh tertutup; dua sisi hanya untuk daun dan kain.
- **Overdraw:** potong kartu mengikuti garis luar, opaque dari depan ke belakang, sedikit lapisan transparan. Ukur depth prepass sebelum mempertahankannya.
- **Culling:** frustum, jarak dengan fade, occlusion untuk ruangan dan kota. Hi-Z atau GPU-driven culling untuk jumlah sangat besar. Pecah mesh raksasa; gabungkan yang mungil dan selalu terlihat bersama.
- **LOD** menurut galat layar; jarak diukur ke pusat benda, jadi pohon tinggi dan sel besar berganti lebih awal: beri tingkat pertamanya jangkauan lebih. Optimalkan mesh untuk vertex cache, atau pakai virtual geometry.
- **Bayangan:** sering menjadi biaya terbesar pada daun alpha-tested. Apakah resolusinya per cascade atau untuk seluruh atlas? Lebih sedikit benda berbayang, cascade berakhir di kabut, peta tersimpan untuk lampu yang tidak berubah, dipotong ke bagian yang terlihat, tanpa filter anisotropik di bayangan alpha-tested, sedikit lampu berbayang sekaligus, beberapa sampel dulu dan filter penuh hanya di tepi lembut.
- **Cermin planar** menggambar adegan lagi: setengah resolusi, tanpa benda yang dipegang, tanaman kecil dan kabut. Hitung segitiganya.
- **Lampu:** Forward+ atau clustered, jangkauan ketat, keluar lebih awal di balik permukaan. **Efek** setengah ukuran dengan bilateral upsample, lebih sedikit pass layar penuh, tanpa buffer yang tidak dipakai. **Kabut:** froxel dengan noise temporal; kumpulkan lampu sekali per ray; peta bayangan lebih kecil membuatnya lebih murah. Kabut medium dengan beberapa light shaft card bisa terlihat seperti high. Variable rate shading cocok untuk area gelap atau buram.
- **Tekstur:** BC7, BC5 untuk normal, ASTC di ponsel, mipmap selalu kecuali pixel art, anisotropy hanya pada permukaan yang dilihat dari sudut landai.

## CPU, memori dan pemuatan

- Lebih sedikit draw call dan pergantian state: instancing, batching, atlas. Tidak mencari lewat nama tiap frame; event daripada polling; time slicing; benda jauh tidur.
- Tanpa alokasi di dalam frame: pool, tanpa merangkai string, incremental collection.
- Collider sederhana, matriks layer, langkah tetap yang wajar, benda tidur; jangan pernah memindahkan collider statis. Job, Burst atau tata data berorientasi data untuk loop berat. Selang-selingkan pathfinding dan AI. Lewati skeleton di luar layar dan perbarui yang jauh lebih jarang. Pisahkan UI bergerak dan diam, tanpa membangun ulang tata letak tiap frame.
- Memori: tekstur, render target, mesh, suara, dengan urutan itu. Render target membesar menurut resolusi, MSAA dan HDR. Pakai indeks 16-bit dan vertex terkompresi. Texture streaming gagal pada permukaan yang diberi tekstur menurut posisi dunia. Buang salinan di memori utama setelah diunggah; buang aset, modul dan varian shader tak terpakai. Stream audio panjang, dekompresi suara pendek, mono untuk yang berposisi.
- Muat secara asinkron dengan anggaran waktu, panaskan shader dan pipeline, isi pool di balik gambar pemuatan, sebarkan kerja awal. Sediakan mode latensi rendah. 60 yang stabil terasa lebih baik daripada 60 sampai 100; batas frame juga mengurangi panas.

## Upscaling

Bagian lebar dan tinggi yang dirender. Vendor sering mengubah versi dan dukungan: periksa halamannya sebelum menyebut kartu.

| Mode | DLSS, FSR 2 dan sesudahnya | XeSS 1.3 dan sesudahnya |
|---|---|---|
| Native AA | 100% | 100% |
| Quality | 67% | 59% (ultra quality 67%) |
| Balanced | 58 sampai 59% | 50% |
| Performance | 50% | 43% |
| Ultra performance | 33% | 33% |

- Upscaler temporal menggantikan anti-aliasing dan butuh motion vector untuk semua yang bergerak, termasuk angin, ditambah jitter, mipmap bias dan reactive mask untuk partikel.
- DLSS butuh kartu RTX; FSR 1 sampai 3 berjalan di hampir semua; FSR 4 butuh kartu Radeon baru; XeSS berjalan luas dan terbaik di Arc; MetalFX di Apple; TSR di Unreal; STP di Unity. Godot punya FSR 1, FSR 2 dan MetalFX.
- Gambar UI dan teks pada ukuran penuh sesudahnya. Tawarkan mode, ketajaman, native, sasaran resolusi dinamis dan frame generation sebagai sakelar sendiri; sembunyikan yang tidak didukung. Bawaan quality pada 1440p ke atas, native pada 1080p bila muat; di bawah keluaran 1080p, mode performance terlihat buruk.
- Uji saat bergerak untuk ghosting pada kabel, daun dan cermin, di tiap API grafis yang dirilis. Frame generation menambah kemulusan, bukan respons, dan butuh sekitar 60 FPS nyata. Resolusi dinamis melindungi komputer yang lemah.

## Preset

Sediakan rendah sampai ekstrem dan khusus, dengan opsi tunggal untuk tiap fitur mahal. Pilih preset pertama dari adegan yang diukur. Mengubah satu opsi menjadikannya khusus. Jangan pernah menghilangkan petunjuk atau membuat pihak yang mengendap-endap lebih mudah terlihat di tingkat rendah. Terbitkan persyaratan dari pengukuran dan tandai kartu yang belum diuji sebagai perkiraan.

## Unity

- SRP Batcher butuh nilai per material dalam satu constant buffer; Frame Debugger menyebut tiap batch yang pecah. GPU Resident Drawer dengan GPU occlusion culling membantu pada banyak mesh sama, seperti hutan. Ia butuh varian shader instancing tetap ikut dalam build, jadi uji di player build. Tandai tiap perubahan pada paket pipeline yang disalin. Bandingkan API grafis: yang lebih baru bisa lebih lambat.
- Bake: Contribute GI, Generate Lightmap UVs, matahari Mixed, lampu yang tidak berubah Baked, Adaptive Probe Volumes. Lewat skrip dengan `Lightmapping.Bake()` di metode editor, dijalankan dengan `-batchmode -executeMethod`. Bake setelah membuat adegan.
- HDRP: resolusi bayangan matahari **per cascade**, jadi 4096 dengan empat cascade adalah peta 8192. Izinkan hanya Deferred atau hanya Forward demi varian lebih sedikit. Pantulan screen-space di danau pecah di tepi layar; pakai planar probe dengan atmospheric scattering mati dan sedikit layer. Player build yang pertama mengompilasi shader bermenit-menit. Simpan material sebagai aset sebelum mengatur diffusion profile-nya, dan tambahkan profilnya ke daftar volume.
- Data tangan kanan: negatifkan Z pada posisi dan normal, quaternion `(-x, -y, z, w)`, V menjadi `1 - v`, balik segitiga; mesh yang memperlihatkan bagian dalamnya melewatkan langkah terakhir.

## Godot 4

- Baca Monitors dan Visual Profiler; ambil angka akhir dari hasil ekspor rilis. Ruangan butuh `OccluderInstance3D`. Pakai visibility range dengan mesh LOD. Pakai `MultiMeshInstance3D` untuk ribuan benda sama, dalam sel; material alpha-blended tidak di-instance otomatis. Di 2D jaga material dan lampu per canvas item tetap sedikit.
- `LightmapGI` untuk ruang tetap; impor dengan Static Lightmaps; Add UV2 pada mesh primitif. Ia hanya mem-bake node setingkat dan anaknya. Benda bergerak memakai GI mode Dynamic. Periksa nilai bawaan di kelasnya sendiri: `OmniLight3D` mengganti sebagian bawaan `Light3D`, dan pengaturan yang Anda sarankan mungkin sudah hidup. Bake lewat skrip butuh kartu grafis dan jendela, bukan `--headless`. Game hasil ekspor menampilkan bake tetapi tidak bisa membuatnya.
- Jaga jumlah ray bake 32 atau lebih; untuk uji cepat pakai quality Low dan texel lebih kasar. SDFGI cocok untuk lahan terbuka, VoxelGI untuk ruang kecil yang berubah; SDFGI, SSIL dan kabut volumetrik mahal, jadi matikan satu per satu dan ukur.
- Cahaya menembus sambungan: dinding lebih tebal, atau Interior hidup bila cahaya langit tidak boleh masuk.

## Unreal

- `stat unit`, lalu `stat gpu` atau `ProfileGPU`; Unreal Insights untuk lonjakan. Atur `r.VSync 0` dan `t.MaxFPS 0` selama mengukur, di build terpaket.
- Nanite, Lumen dan Virtual Shadow Maps masing-masing punya biaya: bandingkan dengan jalur yang lebih murah. Ruang tetap: Lightmass atau GPU Lightmass melawan Lumen pada pandangan sama.
- PSO precaching melawan tersendat karena shader, scalability group untuk preset, HLOD untuk dunia terbuka, TSR dengan `r.ScreenPercentage`.

## Hasil yang mengejutkan

Pengukuran dari sumber; pengingat untuk mengukur, bukan ramalan. Di sebuah game URP pada kartu laptop kelas menengah, depth prepass memakan sampai 0,9ms dan tidak menghemat apa-apa, dan occlusion hasil bake di desa terbuka tidak menghemat satu draw call pun. Di sebuah hutan HDRP pada 1600 kali 900 dengan RTX 4060 Laptop, dari 38,9ms dan 8,2 juta segitiga, mematikan satu hal menghemat: bayangan matahari 24,6ms, cermin danau 11,8ms, kabut volumetrik 8,6ms, pantulan screen-space 2,5ms, dan bayangan kontak, AO serta refleksi masing-masing di bawah 0,2ms. Perbaikan yang diterapkan: bayangan dari 4096 ke 2048 per cascade menghemat 16,8ms, kabut medium saja 7,5ms, dan adegannya berakhir di 18,2ms. Pohon lebih kasar di cermin dicoba lalu dibuang. Di game URP, cascade jauh yang digambar bergiliran dibuang, dan uji kedalaman untuk daun tersembunyi untung di satu pandangan sebesar ruginya di pandangan lain; kenaikan besarnya datang dari mengumpulkan lampu kabut sekali per ray, lima sampel bayangan sebelum filter penuh, kartu daun yang dipotong mengikuti garis luar dan tanpa filter anisotropik di bayangan daun.
