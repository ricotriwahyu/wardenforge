---
name: horror-ai
description: monster yang patroli, mendengar, melihat, mencari, dan mengejar tanpa menembus tembok atau nyangkut
---
# horror-ai

Monster yang melihat, mendengar, ingat, dan bisa dikelabui. `Otak` memutuskan tanpa menyentuh Roblox, jadi satu malam bisa
disimulasikan di `tests/`. `Monster` menjalankan keputusannya di server.

patroli → curiga → investigasi → cari → kembali → patroli; dari mana pun bisa → kejar

## Pasang
```lua
local monster = Monster.new({
	model = model, -- Humanoid + HumanoidRootPart
	aturan = Config.Monster,
	titik = Config.Patroli,
	sembunyi = { lemari = Vector3.new(22, 3, 0) }, -- titik berdiri di depannya
	acak = function() return angka:NextNumber() end,
	pemain = daftarPemain, -- { id, posisi, sembunyi } yang hidup dan boleh terlihat
	bukaPintu = function(pintu) end,
	tangkap = function(id, lewat) end, -- lewat = id tempat sembunyi kalau ditemukan di sana
})
monster:mulai()
monster:dengar(posisi, 32) -- radius bunyi dalam stud
monster:lupakan(player.UserId, titikHidup) -- setelah menangkap: ia menjauh dulu
```

Pilihan, semuanya boleh dikosongkan:

| Isi | Hasil |
| --- | --- |
| `aturan.waktuIntip`, `dalam`, `intip`, `tarik` | lemari melindungi: ia mengintip dulu, menarik hanya kalau tahu. Lihat `hide-and-breath` |
| `gaya` | kadang merangkak, tiarap, atau terbang; klien membaca atribut `Gaya`. Lihat `ghost-animation` |
| `rasa` | menangis, terkikik, tertawa; klien membaca atribut `Rasa` |

## Adil itu bagian dari seram
- `waktuSadar`: jeda antara terlihat dan dikejar. Di bawah 0.6 detik terasa curang.
- Laju kejar sedikit di bawah lari pemain, sedikit di atas jalan.
- Pemain yang baru hidup dan belum melangkah **jangan** dimasukkan ke daftar `pemain`. Tanpa itu, pemain yang diam membaca
  tujuan mati berulang sampai nyawanya habis; ini pernah terjadi di template `lorong`.
- Beri tanda sebelum terlihat: ratapan, langkah, lampu. Kematian tanpa tanda terasa acak.

## Debug
Atribut Workspace `DebugMonster` = true menggambar jalur, kerucut pandang, keadaan, dan hitungan macet. `MonsterButa` = true
(hanya di Studio) membuatnya tidak melihat siapa pun, untuk memeriksa map dengan tenang.

## Kalau ia tidak pernah sampai
Jari-jari navigasi (`AgentRadius`, bawaan modul ini 1) harus lebih kecil dari separuh celah antar perabot. Dengan 1,5, lemari di kelas yang
mejanya berjarak 2,3 stud tidak pernah ia capai, dan pemain di sana aman selamanya tanpa ada yang melapor. Hitung jalur dari
titik patroli ke semua tempat sembunyi sebelum rilis.

Penyebab lain: `Humanoid:MoveTo` berhenti sendiri setelah 8 detik, jadi pecah jalannya jadi titik pendek. `Path.Blocked` juga menyala untuk
titik yang sudah lewat; hitung ulang hanya kalau titik itu masih di depan. Celah lebih rendah dari `AgentHeight` dianggap buntu.
Pintu `PassThrough` membuat jalur menembus pintu, tetapi pintunya tetap harus dibuka.

## Checklist uji
- [ ] Satu lorong, satu monster, sebelum map penuh.
- [ ] Diam di titik hidup 60 detik: tidak mati.
- [ ] Terlihat dari depan → dikejar. Berdiri di balik tembok → tidak.
- [ ] Lari bikin ia datang memeriksa; jalan pelan tidak.
- [ ] Sembunyi sebelum terlihat → lolos. Sembunyi di depan matanya → ditemukan.
- [ ] Patroli 5 menit: atribut `Macet` tetap kecil dan ia tidak pernah diam di sudut.
- [ ] Pintu tertutup dibuka, pintu terkunci dihindari.
