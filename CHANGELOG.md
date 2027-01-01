# Riwayat versi

## v0.1.2 (1 Januari 2027)
- 25 jenis potongan baru untuk map horor: retakan, jamur, bocor, jelaga, lumut, debu, kotoran, jejak kaki, telapak tangan, cakaran, jaring
  laba-laba, cermin, TV, rantai, loker, kabel putus, berkas cahaya, ubin dan kaca pecah, daun.
- Jendela bisa dibuat pecah: `"broken": true`.
- Cat mengelupas dan puing dibuat ulang.
- `set-dressing`: pilih penyebab kerusakannya dulu, baru tandanya.
- Hantu: `kit.head`, `kit.hand`, `kit.limb` (kepala berkelopak dengan ekspresi, tangan berbuku, lengan meruncing), dan panduan `makhluk` baru.
- `model_build` memotret makhluk dalam gelap: disorot senter dari dekat dan dari ujung lorong.
- `weather-fog`: `Cuaca.luau` siap pakai (hujan, kabut, asap, kilat, guntur), sudah direkam di Studio pada dua map.
- `set-dressing`: noda ditambahkan di atas kerusakan yang ada, bukan menggantikannya.
- Proyek baru menyalakan `GlobalShadows`: tanpa itu senter tidak membuat bayangan.
- Kode siap pakai: `Badai.luau` di `weather-fog`, `Bekal.luau` di `lights-and-radio`.
- Diperbaiki: `puddle` di dalam gedung selalu ditolak ("cuts into Floor"). Kini menempel di permukaan, juga di jalan.
- Diperbaiki: `planks` yang lebih lebar dari jendelanya ditolak karena menyentuh ambang.
- Diperbaiki: noda dan jejak di atas jalan terkubur di bawah aspal.
- Diperbaiki: pintu yang terbuka lebih dari 100 derajat menembus kusennya. Kini melipat ke tembok dengan engsel.
- Diperbaiki: cat kelupas di belakang lemari dianggap tabrakan.
- Diperbaiki: tekstur model berambut terbuang sampai 90%; kini tiap bagian satu lembar, dan muka mendapat jatah lebih.
- Diperbaiki: tulisan papan di map hanya 8 piksel di Studio (`TextWrapped` yang mati ikut mematikan `TextScaled`).
- Baru: `cloth=True` di `kit.loft` dan `kit.sculpt` untuk selimut dan tirai; tepinya dijahit, tidak lagi pecah jadi serpihan.
- Diperbaiki: lampu meja, buku, dan TV sekarang berdiri di atas meja Blender, tidak tenggelam di dalamnya.
- Diperbaiki: kain tipis dari `kit.sculpt` kadang hitam pekat karena arah mukanya terbalik saat dibake.
- Diperbaiki: `kit.loft` di Blender menolak satu warna atau satu warna per cincin dengan pesan yang tidak jelas.
- Diperbaiki: papan dengan teks satu sampai tiga huruf ("WC", "4") hampir tidak terbaca.
- Diperbaiki: gedung sempit bertingkat membuat `map_build` berhenti dengan pesan yang tidak jelas.
- Diperbaiki: benda bebas `"on": true` yang diputar terbenam di meja atau lantai.
- Diperbaiki: `light_shaft` dan `hanging_cable` ditolak di bawah plafon jebol; `wall_model` dengan `"over": true` ditolak di ambang jendela.
- Diperbaiki: `size` yang salah bentuk kini ditolak dengan nama potongannya.
- Diperbaiki: aset dari `asset_import` kini ikut difoto (mesh-nya sebagai kotak), dan foto lama dianggap usang sesudah impor.
- Diperbaiki: map kedua dalam satu proyek, dan map di komputer tanpa Blender, tidak pernah bisa `ready`.
- Diperbaiki: ruangan yang penuh sesak dilewati `map_photo` tanpa pemberitahuan.
- Diperbaiki: `Cuaca.luau`: hujan bisa menembus atap yang terlambat muncul, dan `ingat()` di tengah kilat membuat layar tetap terang.

## v0.1.0
- Versi yang dipakai semua model di uji Rumah Sakit: 76 jenis potongan, 44 skill.
