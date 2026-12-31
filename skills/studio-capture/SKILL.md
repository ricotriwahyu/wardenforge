---
name: studio-capture
description: merekam dan memeriksa gambar bergerak dari Studio supaya bug visual ketahuan
---
# studio-capture

Yang tidak dilihat belum diperiksa. Tangkapan layar untuk yang diam, rekaman untuk yang bergerak.

## Cara
1. Mulai playtest, lewati peringatan dan pembuka, taruh pemain di titik uji, arahkan kamera.
2. `video_capture` mulai, picu kejadiannya, tunggu sampai SELESAI, berhenti.
3. Potong jadi lembar bingkai dan lihat:
```sh
ffmpeg -ss 2 -t 10 -i rekam.mp4 -map 0:v:0 -vf "fps=1.6,scale=480:-1,tile=5x4" -frames:v 1 lembar.png
```
`-map 0:v:0` wajib: rekaman Studio membawa gambar sampul sebagai aliran video kedua, dan ffmpeg memilih yang resolusinya terbesar.

## Yang tidak tertangkap
- `BillboardGui` (label prompt "E Buka", nama di atas kepala) TIDAK ikut di `screen_capture` maupun `video_capture`.
  Jangan menyimpulkan prompt hilang dari sana. Tangkap jendelanya: `code/jendela.ps1 -Id <pid Studio> -Ke <berkas.png>`.
- Sesudah `screen_capture`, `CameraType` tertinggal di `Scriptable` dan kamera pemain beku. Kembalikan ke `Custom`
  sebelum menguji apa pun yang bergantung pada arah pandang (prompt, sembunyi, senter).
- Memindah tokoh AI dengan `PivotTo` meninggalkan jalur lamanya. Pilih lantai kosong, bukan atas meja.

- Di Device Simulator, `user_mouse_input` dan `instance_path` meleset selebar poni dan bilah atas. Catat `InputBegan` sekali,
  hitung selisihnya, lalu pakai x dan y yang sudah digeser.
- Panggilan alat berjalan bergantian. Kejadian di server yang harus terekam dijadwalkan dulu dengan `task.delay`.

## Yang dicari
- Bingkai pertama dan terakhir tiap adegan: di situ pose melompat dan sisa GUI tertinggal.
- Yang gelap total: curiga lapisan hitam, bukan pencahayaan. Daftar semua `GuiObject` besar yang tidak tembus.
- Bayangan dan kilap: tekstur tanpa peta kasar membuat kayu terlihat seperti logam di bawah senter.
- Benda kecil dan jauh: perkecil `FieldOfView` untuk menilai modelnya, lalu nilai lagi dengan pandangan biasa.
- Partikel butuh waktu. Ambil gambar kabut 5 detik sesudah pindah tempat.

Simpan yang layak dilihat pemilik di `screenshot/`, dengan nama yang menjelaskan isinya.

## Checklist uji
- [ ] Berkas lembarnya BARU (hapus yang lama dulu); lembar lama mudah disangka hasil baru.
- [ ] Tiap perbaikan visual punya gambar sebelum dan sesudah dari titik yang sama.
