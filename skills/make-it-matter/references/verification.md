# Perbandingan yang dapat diperiksa

Gunakan bahan dan kriteria yang sama. Jika hasil lama tidak tersedia, sebut perbandingannya ilustrasi. Tandai bukti sebagai **diamati**, **dihitung**, **diperkirakan** atau **belum diuji**. Jangan pernah mengarang perbaikan, waktu, biaya, jumlah token atau FPS.

| Bidang | Ukuran yang berguna | Yang dijaga | Cara membandingkan |
|---|---|---|---|
| Tulisan | Jumlah kata, fakta yang dipertahankan, skor lima dimensi | Makna, sumber, suara, syarat | Daftar nama, angka dan negasi yang dicocokkan |
| UI | Langkah sampai selesai, aksi terjaga, status tertangani | Aksesibilitas, pemulihan, tautan dan handler | Viewport, tema dan isi sama, berdampingan |
| Game | Waktu frame, respons, hasil simulasi | Aturan, platform, mutu visual sebanding | Kamera, rute, seed dan jenis build tetap |
| Kode | Kasus yang lulus, cabang, dependensi, titik perubahan | Kontrak, validasi, keutuhan data | Input sama lewat kode lama dan baru |
| Kecepatan | Median dan ekor, selisih mutlak | Mutu, memori, akses | Beberapa kali jalan dengan urutan berganti |

## Membandingkan dengan adil

1. Tulis kriteria dan tugasnya sebelum melihat salah satu hasil.
2. Bandingkan dulu dua kali jalan tanpa perubahan. Selisihnya adalah derau; perubahan di dalam derau berarti seri.
3. Ubah satu hal. Jika dua hal berubah, katakan penyebabnya belum terpisah.
4. Periksa pembandingnya: bandingkan dengan alternatif yang jelas, bukan hanya dengan tanpa apa-apa. Mengalahkan "tanpa panduan" tidak membuktikan satu panduan mengalahkan panduan lain.
5. Sembunyikan label saat orang atau agen menilai rupa, dan acak urutannya.
6. Sebutkan ukuran sampel. Satu kali jalan per kondisi adalah contoh, bukan persentase.
7. Minta peninjau baru menilai bila memungkinkan. Beri hasil dan kriterianya, bukan kesimpulan Anda. Skor yang diberikan sendiri adalah pendapat; sebut begitu.

## Klaim yang perlu hati-hati

- "Aksesibel", "cepat", "aman" dan "sudah optimal" butuh uji, cakupan dan perangkat di baliknya. Jika tidak ada, sebutkan apa yang diperiksa.
- Pemindaian yang bersih hanya membuktikan pemindaian itu tidak menemukan apa-apa.
- Simulator, browser tanpa tampilan atau build debug mendukung klaim tata letak dan logika, bukan kecepatan atau rasa.
- Baris yang dihemat dari kode yang tidak pernah ditulis tidak bisa diukur.

## Laporan

Tunjukkan **sebelum**, **sesudah**, **bukti**, dan **biaya atau batasan**. Sebutkan hasil seri dan yang memburuk. Lampirkan gambar bila rupanya berubah dan angka bila kecepatannya berubah. Untuk tugas biasa, kembalikan hasil yang diminta dan hanya batasan yang memengaruhi pemakaiannya.
