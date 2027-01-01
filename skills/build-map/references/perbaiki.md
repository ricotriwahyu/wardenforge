# Memperbaiki map yang sudah ada

Kesalahan paling sering: hanya menggelapkan lampu dan menambah dua benda, lalu menyebutnya selesai. Pemain tidak akan melihat bedanya.
Sasarannya: orang yang melihat foto sebelum dan sesudah langsung tahu mana yang baru, di SETIAP ruangan.

1. **Foto dulu semuanya** (`map_photo`, lalu sisanya lewat `views`). Jangan menilai dari JSON.
2. Tulis `mood` dan `needs` tiap ruangan dari permintaan pengguna. `map_build` langsung menyebut yang belum ada.
3. Untuk tiap foto, tulis tiga hal terjelek: yang wajib tetapi tidak tampak, yang membuatnya terlihat seperti gedung baru, dan tembok atau
   lantai yang kosong. Mulai dari ruangan yang paling banyak dilihat pemain: muka gedung, lorong, ruangan pertama.
4. **Susun ulang, bukan menambal.** Pindahkan benda utama ke tempat yang kelihatan dari pintu, kelompokkan benda cerita di sekitarnya,
   rusak ruangannya (`peeling`, `debris`, plafon jebol, lampu mati), lalu atur satu kolam cahaya ke benda yang paling penting.
   Pertahankan yang sudah bagus: nama, tulisan, dan cerita yang masuk akal.
5. Cahaya paling akhir, sekali jalan.
6. Foto ulang dan bandingkan dengan foto pertama. Ruangan yang bedanya tidak langsung terlihat, kerjakan lagi.
