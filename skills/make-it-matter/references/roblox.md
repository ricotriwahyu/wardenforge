# Roblox: menerjemahkan panduan game ke mesin ini

Referensi game lain memakai istilah Unity, Godot dan Unreal. Baca ini lebih dulu, lalu ambil prinsipnya, bukan nama
pengaturannya. Nama properti di bawah sudah dicocokkan dengan Studio; angka bertanda (awal) adalah titik awal, setel dengan mata.

## Yang tidak ada di Roblox
Bake lightmap, reflection probe buatan sendiri, sakelar SSAO/GI, kabut volumetrik, light cookie, profil IES, shader buatan
sendiri. Jangan mencarinya. Penggantinya ada di tabel.

| Panduan bilang | Di Roblox |
|---|---|
| Cahaya pantul, isi ruang | `Lighting.Ambient` rendah (dalam ruang), `OutdoorAmbient` (luar), `EnvironmentDiffuseScale`; lalu satu PointLight lemah tanpa bayangan di dekat permukaan yang seharusnya memantulkan |
| Bayangan kontak, benda terasa duduk | `CastShadow`, lampu dengan `Shadows = true` dekat benda; di tempat gelap tambahkan part tipis gelap transparan atau decal noda di kaki benda |
| Berkas cahaya | `Beam` lebar dengan `LightEmission` kecil dan transparansi memudar, atau `SunRaysEffect` di luar ruang |
| Kabut | `Atmosphere` (Density, Haze); debu melayang lewat `ParticleEmitter` pelan dan jarang |
| Tone map, grade | `ColorCorrectionEffect`, `ColorGradingEffect`, `ExposureCompensation`; satu grade per tempat, kecil saja |
| Variasi roughness, material kedua | Ganti `Material` antar bagian, `MaterialVariant`, `SurfaceAppearance` pada mesh, `Texture`/`Decal` noda di atas dasar |
| Bevel | Lis, kusen, plin, papan tipis yang menonjol 0.05 sampai 0.2 stud; siluet dipecah dengan part kecil, bukan satu balok |
| Lampu emissive | Part Neon SELALU ditemani Light sungguhan; warna Neon jangan putih penuh, dan beri rumah lampu |
| Pegas, hit stop, guncangan | Hitung di `RenderStepped` memakai dt; `Humanoid.CameraOffset` untuk ayunan, bukan menimpa CFrame kamera |

## Skala
Satu stud sekitar 0.28 m, tapi pemain tinggi sekitar 5 stud dan kamera setinggi 4.5 sampai 5. Pintu 7 sampai 8, meja 2.6 sampai 3,
dudukan 1.7 sampai 2, langit-langit 10 sampai 12. Ukur terhadap pemain, bukan meter dari tabel sumber.

## Menghindari ruangan yang kosong dan datar
Bagian paling sering gagal di game buatan AI. Untuk tiap ruang, sebelum menulis part:
1. Siapa yang memakai ruang ini, apa yang terakhir terjadi, apa yang diperbuat waktu dan air. Tulis satu kalimat.
2. Lapisan: struktur (kusen, plin, balok langit-langit, tiang), jangkar (lemari, meja guru), pembantu (buku, ember, sapu),
   jejak (noda, kertas jatuh, bekas bingkai, retak, kabel).
3. Pecah pengulangan: beberapa kursi miring, satu meja bergeser, satu lampu mati atau miring. Jangan semua sejajar grid.
4. Dinding panjang polos di atas 10 stud selalu butuh sesuatu: papan, peta, jendela berkusen, rak, noda.
5. Satu titik terang yang menarik mata per ruang, sudut gelap boleh ada.
Benda yang bisa dipakai pemain harus tetap paling mudah terlihat; hiasan tidak boleh mirip dengannya.

## Suara
Audio API: `AudioPlayer`, `AudioEmitter`, `AudioListener`, `AudioReverb`, `AudioFilter`, `Wire`. Rekaman dari Creator Store
(lisensinya berlaku di dalam Roblox); catat id dan pembuatnya. Dengungan ruang, langkah menurut lantai, bunyi tunggal acak.

## Anggaran
Sasaran utama ponsel: 60 FPS berarti 16.7 ms. Titik awal (awal): di bawah 10 lampu berbayangan, `CastShadow = false` pada
hiasan kecil, `CanCollide/CanTouch/CanQuery = false` pada hiasan, sedikit partikel dan transparansi bertumpuk, benda yang
bergerak tidak dibuat ulang tiap frame. Ukur dengan `Stats` atau MicroProfiler sebelum dan sesudah; Studio di komputer tidak
membuktikan kecepatan di ponsel.

## Jebakan
- Permukaan sejajar berjarak di bawah 0.05 stud berkedip. Noda dan kertas pakai Decal/Texture atau naikkan 0.05.
- Beberapa detik pertama playtest gelap karena cahaya belum terhitung.
- `Lighting.Technology` harus tertulis di project file, atau Studio mengubah pencahayaan saat membuka place.
