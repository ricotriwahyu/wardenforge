---
name: memory-puzzle
description: teka-teki ingatan: daftar yang sekali baca lalu terbakar, nama palsu, denah luntur, petunjuk darah
---
# memory-puzzle

Pemain harus mengingat, bukan bolak-balik membaca. Contoh jalan: `projects/kursi-turun-lengkap/src/client/DaftarTerbakar.luau`,
`src/server/Logic/Denah.luau` (murni), `src/server/Babak.luau`.

## Bentuknya
1. Dua sumber yang harus dicocokkan: denah duduk (siapa duduk di mana) dan daftar murid (siapa yang sungguh murid).
2. Salah satunya hanya bisa dibaca sekali. Kertasnya terbakar di tangan sesudah beberapa detik.
3. Petunjuk rusak dengan cara yang adil: huruf luntur (`S_ri`), nama ditulis merah, kursi berdarah.
4. Nama yang tidak ada di daftar adalah jebakan. Menyentuhnya punya akibat yang langsung terlihat: kursinya terlempar.

## Aturan adil
- Isi daftar tidak pernah ada di dunia atau di klien sebelum dibaca. Dindingnya hanya sampul "Dibaca sekali saja". Kalau tidak,
  orang tinggal memeriksa Explorer, dan teman bisa membacakannya terus.
- Server menghitung berapa kali tiap pemain membaca. Klien hanya memutar apinya.
- Beri tahu sebelum dibaca, dan perlihatkan sisa waktunya.
- Menjauh dari papan membakarnya saat itu juga. Pemain yang dikejar tidak boleh terkunci memegang kertas.
- Ulang babak = daftar utuh lagi. Mode mudah: dua kali baca dan lebih lama.
- Buktikan di tes: nama yang luntur tetap cocok dengan tepat SATU nama di daftar.

## Api di kertas tanpa gambar baru
Potong kertas jadi 85 kolom `Frame` dengan `ClipsDescendants`; tiap kolom memuat salinan isinya yang digeser. Api memendekkan tiap kolom
dengan tunda dari `math.noise`, ditambah gradien hangus dan garis bara di ujungnya. Buang salinan yang jatuh di luar kolom.

## Checklist uji
- [ ] Orang baru paham bahwa daftarnya hanya sekali SEBELUM membakarnya.
- [ ] Bot yang hanya memakai yang terlihat pemain bisa menang.
- [ ] Dikejar saat membaca: tangan bebas dalam empat detik.
- [ ] Mati lalu mengulang babak: daftarnya utuh lagi.
