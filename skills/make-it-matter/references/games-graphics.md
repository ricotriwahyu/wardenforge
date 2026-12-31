# Grafis game, dunia dan benda

Cari istilah tebal bersama nama mesinnya dan cocokkan pengaturan dengan versi terpasang. Isi: gejala, cahaya, bake atau real-time, material, bentuk dan alam, air, orang, pascaproses, penataan, benda, senjata dan tangan, 2D, arah seni, dunia, tingkat, mata tajam.

## Dari gejala ke teknik

| Terlihat | Penyebab umum | Coba dulu |
|---|---|---|
| Kotak-kotak | Tepi 90° yang keras | **Bevel** dengan **weighted normals**, lis, bagian nyata, siluet yang dipecah |
| Plastik | Roughness rata, metalness salah | **Variasi roughness**, **detail normals**, nilai **PBR** yang benar |
| Datar | Satu warna ambient, tanpa kontak | **Cahaya pantul**, **GTAO**, **bayangan kontak**, lebih sedikit lampu pengisi |
| Berulang | Ubin | **Macro variation**, **hex tiling**, **decal**, material kedua yang dicampur lewat tinggi |
| Melar | UV buruk | **Triplanar mapping**, **texel density** yang tetap |
| Melayang | Tanpa kontak | Tempelkan dengan raycast, benamkan beberapa sentimeter, tanah atau rumput di kakinya |
| Kosong | Tanpa cerita | Penataan dalam tiga ukuran |
| Murahan | Langit dan material bawaan, cahaya rata, gaya campur aduk, efek di atas dasar yang lemah | Satu lembar seni, **key light** yang nyata, lebih sedikit efek, prop dikelompokkan dengan alasan |
| Merayap | Geometri tipis, specular tajam | **LOD**, **specular anti-aliasing**, mipmap, anti-aliasing temporal |

## Cahaya

- Satuan berbasis fisika. Satu key light per pandangan, sisi hangat dan sisi dingin, sudut gelap boleh ada. Area terang butuh sumber yang terlihat; permukaan emissive butuh lampu nyata di sebelahnya.
- Bayangan: **PCF** murah, **PCSS** melembut menurut jarak, cascade untuk matahari. Setel depth dan normal bias per lampu: terlalu rendah bergaris, terlalu tinggi terlepas. Beri matahari ukuran sudut mendekati 0,5° dan benda yang dipegang cascade pertama 1 sampai 2m.
- Benda yang dipegang butuh bayangan kontak supaya duduk di tangan. **Light cookie** memberi pola pada senter dan jendela, **profil IES** memberi lampu sebaran yang nyata, api sedikit berkedip.
- Ambient occlusion hanya menggelapkan cahaya ambient; setengah ukuran di luar ruang, ukuran penuh di dalam bila tepinya bergerigi.
- **Berkas matahari** butuh kabut tipis, matahari rendah dari samping atau depan dan penghalang bercelah. Kabut saja adalah selubung abu-abu. Tambahkan **light shaft card** lembut bila grid kabutnya kasar.
- Malam terbaca lewat ambient dingin, rim light dan siluet, bukan exposure. Batasi rentang dan laju exposure otomatis.
- **Reflection probe** dengan box projection di ruangan, **probe** untuk benda bergerak.

## Bake atau real-time

Tanya dulu: apakah cahaya atau ruangnya berubah saat dimainkan? Bake bukan rupa murahan; untuk ruang tetap biasanya lebih bagus dan lebih cepat. Jika proyek tidak menyebutkan, cari siklus hari, sakelar lampu dan penghancuran di kode; bila tidak ada, anggap cahayanya tetap dan katakan begitu.

| Adegan | Cahaya pantul |
|---|---|
| Ruang tetap, koridor, menu | Bake di semua tingkat grafis |
| Ruang tetap, satu lampu bisa dinyalakan | Bake; coba dulu lampu itu real-time dan tidak ikut di-bake; satu peta per keadaan hanya bila pantulannya terasa hilang |
| Level tetap, orang bergerak | Bake ditambah probe |
| Siklus hari, penghancuran, dibangun pemain atau dibuat saat bermain | Real-time: SDFGI, VoxelGI, Lumen, ray tracing |
| Lahan terbuka luas | Real-time atau probe; bake bagian dalam bangunan |

1. Beri tiap mesh tetap **set UV kedua** tanpa tumpang tindih; tandai statis; kecualikan kaca, daun dan benda bergerak.
2. Cahaya langsung (direct) matahari tetap real-time dengan pantulan hasil bake; lampu yang tidak berubah di-bake penuh dengan ukuran nyata. Benda bergerak tidak berbayang dari lampu hasil bake, jadi biarkan cahaya langsungnya hidup pada satu atau dua lampu yang memperlihatkannya.
3. Hapus lampu pengisi, ambient tinggi dan pantulan screen-space, atau semuanya terhitung dua kali.
4. Satu reflection probe per ruang. Bake cepat bermutu rendah dulu: cari kebocoran, sambungan dan titik gelap.
5. Titik putih di tepi tipis: ganti MSAA dengan metode temporal atau supersampling dan lebarkan celah UV2. Gambar kain, kap lampu dan daun dua sisi dan hitung cahaya yang menembusnya. Jangan biarkan denoiser mengoleskan satu pulau UV ke yang lain.
6. Bake ulang setelah tiap perubahan dinding, lampu atau warna. Laporkan waktu bake dan ukuran peta, dan sebutkan untuk tiap gambar pembanding apakah hasil bake atau real-time.

## Material

- Albedo tanpa bayangan yang ikut tergambar; metal 0 atau 1 kecuali kotoran dan karat; roughness membawa karakter; specular kecil pada benda kering dan kayu; serat mengikuti sisi panjang; normal dan AO dari sumber yang sama.
- Lapisan: dasar, kotoran di cekungan, aus di tepi (**curvature mask**), debu di atas (**world-up mask**), lembap di bawah. Basah berarti lebih gelap dan lebih halus di tempat rendah, hanya pada material yang menahan air.
- **Subsurface** untuk kulit, daun, lilin; **anisotropy** untuk rambut dan logam sikat; **clear coat**, **sheen** untuk wol dan beludru; kaca dengan refraksi, fresnel dan tepi kotor, tidak pernah alpha abu-abu polos. Displacement untuk tanah dekat. **Parallax occlusion** gagal di siluet, jadi beri tepinya geometri nyata. **Trim sheet** dan atlas melayani banyak bagian kecil dengan satu material.

## Bentuk, alam dan air

- Beri bevel pada yang bisa disentuh tangan. Ketebalan nyata untuk pintu, papan dan kain. Siluet lebih dulu. **Kit modular** butuh varian: putar, ubah skala sedikit dan pecah pengulangan setinggi mata.
- Aturan prosedural memakai seed tetap, bobot dan pengecualian; hiasan baru mendapat aliran acak sendiri supaya penempatan lama tidak bergeser.
- Medan: **erosi**, **splat map** menurut kemiringan dan tinggi, jalan setapak yang aus, batu di kaki lereng. Tumbuhan bawah berkelompok dengan **Poisson disk** dan peta kepadatan, semak di batang dan dinding, tidak ada di jalan atau di dalam ruangan.
- Pohon: cabang meruncing, kartu daun dipotong mengikuti garis luar, alpha test dengan mipmap yang menjaga cakupan dan alpha-to-coverage, normal keluar, tembus cahaya, angin, **impostor** di kejauhan.
- Pohon hasil pindai dengan jutaan segitiga jarum tidak bisa dipakai apa adanya: ganti rantingnya dengan kartu yang dipotong dari tekstur pindaian itu sendiri, dua bersilang di dekat, satu di jauh, makin sedikit dan makin besar menurut jarak. Kartu tunggal raksasa di cakrawala terlihat seperti bulu: di sana pertahankan kartu yang lebih banyak dan lebih kecil.
- Kejauhan punya lapisan dengan kontras lebih kecil dan warna lebih biru.
- Air mengisi cekungan dan mengikuti kemiringannya: **flow map**, dua lapisan normal, **depth fade**, buih tepi, fresnel, pantulan. Danau tenang lebih gelap dari dugaan; birunya datang dari pantulan; terlalu biru biasanya berarti langit dipantulkan dua kali. Hujan jatuh dekat kamera dan hanya di bawah langit terbuka, membasahi permukaan, meriakkan air hanya selama hujan, dan punya suara yang cocok.

## Orang

Kulit dengan subsurface, kilau dan garis kontak gelap di mata, asimetri sedikit, kedipan dan lirikan mata. IK kaki, look-at dengan batas dan jeda, napas, tidak ada sentakan saat percakapan dimulai. Pola kain mengikuti tubuh. Variasikan umur, perawakan, rambut, postur dan keausan, tidak hanya warna baju.

## Pascaproses

Terakhir dan kecil: tone mapping netral atau ACES, satu color grade per tempat, bloom dengan ambang tinggi, vignette dan grain tipis, motion blur dengan sakelar, depth of field pendek di cutscene. Chromatic aberration dan kotoran lensa hanya sebagai kejadian. Bloom, grain dan kabut di atas material datar terlihat lebih buruk.

## Penataan

Tanyakan siapa yang tinggal di sini, apa yang mereka lakukan sejam lalu, dan apa yang diperbuat waktu dan cuaca. Pakai jangkar (kompor), pembantu (alat) dan jejak (remah, noda, kabel). Kelompokkan dengan tumpang tindih dan sisakan area tenang. Lihat beberapa foto rujukan dulu dan pakai benda dari negeri dan zaman itu. Jangan menghalangi jalur, ayunan pintu atau benda yang bisa dipakai.

## Benda dan rujukan

- **Lisensi:** pakai CC0, CC BY dengan kredit, huruf OFL atau berkas yang dibeli. Jangan pernah mengambil aset apa pun dari game lain.
- **Prop realistis:** ambil model pindai CC0 dulu (Poly Haven, ambientCG) dan bangun dinding, lantai, jendela, tirai dan kabel dengan kode. **Game bergaya, voxel atau piksel:** jangan pernah mencampurkan hasil pindai.
- Ukur tiap pindaian: meter, arah depan, titik asal, segitiga. Pakai satu kepadatan tekstur: 2k dekat, 1k di tempat lain. Kurangi atau beri LOD pada prop kecil di atas sekitar 20.000 segitiga. Satukan pindaian dengan palet, keausan dan cahaya: beri tint pada yang ada sebelum menambah. Catat sumber dan lisensinya.
- Dari gambar, tulis proporsi, tiga bentuk utama, tepi tajam dan bulat, material dan cahaya. Bangun dari besar ke kecil dan bandingkan berdampingan dari sudut yang sama. Openverse dan koleksi akses terbuka museum adalah sumber yang baik. Gambar rujukan bukan aset; hilangkan logo asli dan nomor seri.
- **Permukaan keras:** jiplak profil samping, extrude, chamfer, lalu garis panel, sekrup dan aus di tempat bagian bergesek atau disentuh. Dua atau tiga material yang jelas berbeda; aus mengubah warna dan roughness, dan hampir tidak mengubah tinggi permukaan. Logam butuh sesuatu untuk dipantulkan; lampu dekat sudut cermin mengubah baja jadi bercak putih, jadi pindahkan lampunya. Goresan yang terlihat lebih halus dari permukaannya, goresan mikro lebih kasar.
- **Senjata:** dikenali dari pandangan pemain dalam satu detik; bentuk ulang model sumber yang tidak dikenali orang. Slide, magasin, pelatuk dan hammer adalah bagian terpisah dengan poros nyata. Baja sikat: metal 1 dengan roughness searah; rangka berlapis: gelap dan kasar; polimer: metal 0. Taruh tanda di normal map, dengan teks karangan. Di luar ruang pakai reflection probe lokal, atau logamnya jadi biru langit.
- **Tangan:** utamakan tangan ber-rig dengan lisensi yang cocok, seperti dasar MakeHuman CC0, dibagi halus dan didorong keluar sekitar 1mm untuk sarung tangan dengan jahitan dan kerutan rendah. Selesaikan genggaman alami lewat kontak dengan bendanya. Bantalan jari dan telapak menyentuh, tidak ada titik di dalam bendanya, dan sudut sendi tetap dalam batas manusia. Semua titik satu cincin di pergelangan berbagi bobot skin yang sama, atau mansetnya robek. Lengan baju berlanjut melewati siku. Tangan dari kode butuh satu kulit yang menyatu, tidak pernah kapsul lepas; sarung tangan menyembunyikan sebagian besar kesalahan.

## 2D dan pixel art

| Terlihat | Penyebab | Coba dulu |
|---|---|---|
| Buram | Filter bilinear, mipmap, kompresi | **Filter nearest**, tanpa yang lain |
| Berkilauan | Skala pecahan | **Integer scaling**, **kamera pixel perfect**, satu ukuran piksel |
| Datar | Kontras sama di mana-mana | **Paralaks**, lapisan atmosfer, bingkai depan gelap |
| Sulit dibaca | Gelap terang tokoh dan latar sama | Pisahkan gelap terangnya, rim atau garis luar, latar lebih tenang |
| Berulang | Satu ubin | Varian berbobot, **autotiling**, decal |
| Halo di tepi | Alpha bocor | **Premultiplied alpha**, padding warna, atlas extrude |
| Campur aduk | Aset dari beberapa sumber | Satu palet, arah cahaya, aturan garis luar dan ukuran texel |

Tetapkan resolusi dasar dan palet dulu. Geser bayangan ke dingin dan cahaya ke hangat; hindari pillow shading dan garis bergerigi, beri garis luar secara selektif. Pakai lampu 2D dengan normal map di tempat volume penting dan warna ambient per tempat. Rotasi merusak grid: gambar tiap sudutnya atau render kecil lalu perbesar seluruh gambar. Pakai waktu frame yang tidak rata, smear frame dan kamera dengan look-ahead serta dead zone yang menempel ke piksel setelah dihaluskan. Lapisan paralaks juga menempel ke piksel, berulang sepanjang level, dan bergerak dengan laju yang langkahnya rata pada kecepatan lari. Aset bergaya lukisan: panel 9-slice, animasi skeletal untuk tokoh besar, deformasi mesh untuk kain dan rambut; buat pada ukuran sasaran terbesar dengan mipmap. Urutkan menurut Y pada pandangan atas. Hentikan kamera di tepi level. Beri sprite bayangan kontak, debu saat mendarat dan gerak saat diam. Periksa 1x dan jendela terbesar, saat diam dan gulir pelan, dan resolusi ganjil dengan bilah hitam, bukan direntangkan.

## Arah seni

Satu lembar: palet, bahasa bentuk (bulat ramah, kotak kokoh, segitiga berbahaya), texel density, keausan, suasana cahaya, huruf, dan gambar yang tidak diinginkan. Tulis pada tiap gambar rujukan kenapa ada di sana. Teks SDF tetap tajam saat diskalakan. Satu palet per tempat. Nilai gelap terang sebelum rona; warna kuat hanya di tempat mata harus pergi. Periksa thumbnail 200px, skala abu-abu, dan adegannya tanpa HUD. Susun dengan titik fokus, garis pemandu, pembingkaian, latar depan ke belakang dan pembanding skala.

## Dunia

| Jenis | Inti | Risiko terbesar |
|---|---|---|
| Dunia terbuka | Heightmap, streaming, bioma, HLOD, floating origin | Lahan kosong, memori |
| Level FPS | Balok kasar, jalur, jarak perlindungan, garis pandang, logika spawn | Alur buruk di balik rupa bagus |
| Voxel | Chunk, greedy meshing, noise 3D, kompresi palet, cahaya flood-fill | Tersendat saat bangun ulang |
| Roguelike | Ruang BSP, wave function collapse, graf ruang, seed | Ruang terasa sama |
| Pulau | Falloff radial, erosi, sebaran sumber daya | Berjalan tanpa tujuan |
| Kota | Graf jalan atau jalan L-system, kavling, tata bahasa fasad, interior mapping | Draw call |
| Bagian dalam | Ruang modular, portal, penataan | Skala salah |
| Planet | Cube sphere, LOD quadtree, pergeseran origin | Presisi |

Selesaikan satu potongan seukuran layar pada mutu akhir, lalu perluas: bentuk (**fBm**, **domain warping**, **ridged noise**), erosi dan sungai yang mengalir ke bawah, jalan yang mengikuti lahan, bioma dari tinggi, kemiringan, kelembapan dan suhu dengan batas yang dicampur, penanda dan jalur, sebaran, kehidupan (angin, hewan, cuaca, siang dan malam, suara latar suasana), anggaran. Jaga satu tujuan terlihat dari tiap titik pandang. Seed yang sama menghasilkan dunia yang sama. Jalani tanpa peta, cari sambungan chunk, tanaman melayang, jebakan tanpa jalan keluar, batu berulang dan benda yang muncul tiba-tiba, dan ukur saat bergerak cepat.

## Tingkat grafis pada 1080p

Titik awal; betulkan dengan pengukuran. Pakai **tinggi** bila tidak disebut, dan katakan begitu. Periksa perangkat kerasnya dulu. Bangun pada tingkat yang dipilih, lalu turunkan yang lain. Tiap tingkat mempertahankan tata letak, suasana dan petunjuk yang terbaca; rendah adalah rupa yang dirancang. Di tempat pantulan real-time dimatikan, bake, probe atau warna ambient yang dirancang menggantikannya, atau ruangnya jadi hitam: lihat gambar tingkat rendahnya.

| | Rendah | Sedang | Tinggi | Ekstrem |
|---|---|---|---|---|
| Sasaran | GPU terintegrasi atau lama | Kartu 6 GB | Kartu 8 GB | Kartu terbaru, atau mode foto |
| Frame | 16,7 sampai 33ms | 16,7ms | 16,7ms | 16,7ms dengan upscaling |
| Segitiga digambar | di bawah 1 juta | 1 sampai 3 juta | 3 sampai 8 juta | 8 juta+ dengan virtual geometry atau LOD ketat |
| Tekstur | 512 sampai 1k | 1k | 2k | 4k dekat, 2k jauh |
| Ruang tetap | Bake, peta kecil | Bake, reflection probe | Bake, peta halus, probe | Bake, peta terhalus, pantulan ray traced |
| Cahaya berubah | Probe ambient | Probe | SDFGI, Lumen, screen space | Ray atau path traced |
| Bayangan matahari | 1 cascade, 1024, keras | 2, 2048, filter kecil | 4, 4096, lembut | 4+, 8192, contact hardening atau ray traced |
| AO | Tidak ada atau bake | Setengah ukuran | GTAO | Ray traced atau GTAO penuh |
| Pantulan | Satu probe | Probe | Screen space ditambah probe | Ray traced atau planar, ukuran penuh |
| Kabut | Jarak | Ketinggian | Volumetrik | Volumetrik, resolusi tinggi, semua lampu |
| Kepadatan tanaman | 30%, jarak pendek | 65% | 100% | 150%, jarak jauh, angin pada semuanya |
| Material | Albedo, normal | Tambah roughness, AO | Tambah detail map, parallax, basah | Tambah lapisan, subsurface, clear coat, displacement |
| Anti-aliasing | FXAA | MSAA 2x atau TAA | TAA, upscaler, atau MSAA 2x dengan FXAA | DLAA, native atau supersampling |
| Pasca | Tone map | Tambah bloom, grading | Tambah depth of field, opsi motion blur | Tambah kamera fisik, efek lensa sebagai kejadian |

Ukuran bayangan untuk semua cascade bersama; sebagian mesin meminta per cascade, di mana 2048 dengan empat cascade setara kolom 4096. Anggaran segitiga: senjata dan tangan 30 sampai 100k, tokoh utama 50 sampai 150k, prop 1 sampai 10k, latar di bawah 1k. LOD0 membawa bevel, sekrup dan jahitan; LOD1 sekitar separuh, LOD2 seperempat, lalu impostor atau tidak ada; berganti saat selisihnya di bawah satu piksel, dengan fade atau dither.

Untuk ekstrem, cari path tracing, ReSTIR, ray reconstruction, virtual geometry, strand hair, material berlapis, volumetrik froxel, laut FFT, profil subsurface, facial capture, wrinkle map, satuan kamera fisik dan keluaran HDR. Tidak satu pun memperbaiki komposisi, cahaya, skala atau roughness yang lemah. Neural rendering bisa membuat wajah terasa janggal.

## Mata tajam

Lihat seluruh gambar, lalu pada ukuran piksel penuh di tangan, benda yang dipegang, tepi jauh dan ujung tiap pandangan. Ambil gambar dari tinggi mata: tiap ruang dari pintunya, tiap jalur dua arah, siang dan malam, dekat dinding, di bawah lampu dan dengan senter. Cari juga teks terbalik, sisi belakang yang hilang, dua matahari dan garis bayangan. Satu jawaban ya berarti masih ada pekerjaan.

| Kesalahan | Perbaikan pertama |
|---|---|
| Rona oranye: kertas atau langit-langit jauh lebih tinggi merahnya daripada birunya | Dinding dan lampu lebih pucat; siang yang netral |
| Warna remuk: kayu menyala merah, seratnya hilang | Kurangi saturasi di tint tekstur, bukan di grading |
| Bercak matahari terbakar, pola lantai hilang di dalamnya | Matahari atau exposure dikurangi, cahaya langit ditambah |
| Lubang hitam di bawah meja | Pantulan lebih banyak atau dinding lebih pucat, tanpa lampu pengisi |
| Skala salah | Pintu 2,0 sampai 2,1m, meja 0,72 sampai 0,78, dudukan 0,42 sampai 0,48, bufet 0,75 sampai 0,9, buku 0,18 sampai 0,30, langit-langit 2,4 sampai 2,9 |
| Material salah untuk tempatnya | Periksa teksturnya foto apa; beri tiap benda miliknya sendiri |
| Ubin terlihat, kayu plastik | Tekstur kedua, putar dan geser; roughness map yang nyata |
| Perabot melayang atau terbenam | Dudukkan di permukaannya; lihat dari setinggi lantai |
| Kayu atau kain jadi hitam | Metal diatur ke 0; pastikan metalness membaca kanal tekstur yang benar |
| Garis terang di sambungan dinding | Penghalang tebal di belakang dinding |
| Semuanya terlalu rapi | Kursi yang agak diputar, buku bersandar, cangkir, kabel |
| Satu warna datar di luar jendela | Langit foto lebih terang dari ruangnya, matahari dari sisi yang sama |
| Tangan aneh | Hitung jari, sisi jempol, ruas, kontak |
| Kerlip di air jauh: piksel putih yang berpindah di antara dua frame | Mipmap normal, smoothness jauh diturunkan |
| Jalan berakhir di dinding polos | Jendela, pintu, lampu, atau sesuatu di depannya |
