---
name: blender
description: model Blender dengan tekstur bake untuk benda dan makhluk yang tidak bisa dibuat dari part
---
# blender

Untuk benda yang dilihat dekat: hantu, properti kunci, perabot utama. Tembok, lantai, dan benda jauh tetap part.

## Sebelum mulai
`project_status` menyebut apakah Blender siap. Kalau belum, tawarkan sekali: `.\setup.ps1 -Blender ya` memasangnya di dalam
folder MCP ini, sekitar 400 MB, tanpa menyentuh Blender yang sudah ada. Tanpa Blender semua fitur lain tetap jalan.

## Alur
1. Tulis `models/<nama>.py` berisi `def build(kit):`. Fungsi bersama taruh di `models/_<nama>.py`.
2. `model_build` dengan `texture: 512` untuk draf. Gambarnya memuat empat sudut: serong, depan, dekat, belakang;
   makhluk dan benda tinggi ditambah dua foto gelap (senter dekat, ujung lorong). Lihat semuanya, perbaiki, ulangi.
3. `texture: 1024` untuk hasil akhir. Di bawah 20.000 segitiga per model.
4. `project_build { preview_models: true }` membuat place `-pratinjau.rbxl` yang menampilkan modelnya di Studio **tanpa mengunggah**.
   `studio_model` menaruh satu model di place yang sedang terbuka, `over` untuk membandingkan dengan versi part-nya.
5. Unggah hanya setelah pemilik setuju. Aset yang terunggah tidak bisa dihapus lewat API dan ikut dimoderasi.

## Menaruhnya di map
```json
{ "type": "model", "model": "ranjang", "at": [4, 12], "facing": "S" },
{ "type": "wall_model", "model": "telepon", "at": [-10, 3], "y": 5 },
{ "type": "small_model", "model": "botol_obat", "at": [4.6, 12.4], "scale": 0.8 }
```
Di layout, bersama potongan lain (`build-map`). Ukurannya dibaca dari modelnya, jadi `model_build` dulu. `map_photo` menampilkan bentuk
aslinya. Di game, panggil `ModelMap.mulai()` di klien. Catatan, lampu, dan buku berdiri di puncak modelnya; untuk kursi dan ranjang isi `"top"` dengan tinggi
dudukan atau kasurnya. Tirai model di jendela: `"over": true`. Pilih 3 sampai 6 benda yang paling dekat dengan mata dan paling penting untuk
cerita, bukan semuanya; pakai ulang modelnya dengan `yaw` dan `scale` berbeda.
Yang layak: benda 1.5 stud atau lebih yang tampak di foto ruangannya, menggantikan potongan bawaan (mesin, ranjang, kursi roda, meja).
Gembok atau kancing tidak mengubah apa pun. Benda besar sekitar 3.000 sampai 10.000 segitiga; di bawah 2.000 biasanya masih berupa balok.
Sesudah ditaruh, foto ruangannya: kalau modelnya tidak langsung terlihat, pindahkan.

## Kit
```python
def build(kit):
    kayu = kit.painted("Kayu", rough=0.7, spots=0.4, scale=3, streak=0.4, bump=0.5)

    def bentuk(u, v):  # u keliling, v dari bawah ke atas, keduanya 0..1
        a = math.tau * u
        r = 0.4 + 0.05 * math.sin(a * 6)
        return (r * math.cos(a), 2.0 * v, r * math.sin(a)), (0.3, 0.2, 0.1, 0.0)  # titik, warna + basah 0..1

    kit.sculpt("Tiang", bentuk, low=(24, 16), high=(240, 160), material=kayu)
```
- `sculpt`: versi rapat hanya dipakai saat bake; kerut, urat, dan gigi masuk ke normal map.
- `loft`, `mesh`: untuk bentuk yang tidak bulat.
- `head`, `hand`, `limb`: kepala, tangan, dan lengan atau kaki yang sudah dipahat; lihat part `makhluk`.
- `kit.detail = 2`: jatah tekstur lebih besar untuk bagian berikutnya; kembalikan ke 1 sesudahnya.
- `kit.floating = True`: benda yang memang tidak menyentuh lantai.
- Satuan stud, lantai di Y 0, depan ke -Z.
- `kit.rig(tulang, kulit)`: rangka supaya mesh melengkung, bukan patah di sambungan.

```python
kit.rig([("atas", None, (0.4, 4.5, 0)), ("bawah", "atas", (1.0, 2.9, 0.1))],
        lambda x, y, z: {"atas": 1 - halus(3.3 - y, 0, 0.8), "bawah": halus(3.3 - y, 0, 0.8)})
```
Bobot dicampur di sepanjang 0,6 sampai 0,9 stud di sekitar sendi; paling banyak empat tulang per titik. `ModelBlender.ambil`
memasang `Bone` bernama sama; gerakkan `Bone.Transform`. Rangkanya juga ikut di berkas `.glb` untuk diunggah.

## Di game
```lua
local part = ModelBlender.ambil("hantu_muka") -- nil kalau belum ada: tampilkan penggantinya
part.CFrame = tempat * CFrame.new(part:GetAttribute("Tengah"))
```
MeshPart hasil unggah ditaruh di `ReplicatedStorage.ModelBlender`, bernama sama, dengan atribut `Tengah` = `(low + high) / 2`
dari `report.json`.

## Kalau model tidak muncul di pratinjau
Mesh dan gambar pratinjau berbagi satu jatah memori klien. Begitu habis, model yang datang belakangan hilang tanpa galat yang jelas.
`ModelBlender` mengukur sisa jatahnya dan memilih warna saja (tanpa relief) kalau tinggal sedikit. Bantu dengan:
- tekstur 256 untuk benda kecil,
- `ModelBlender.datar[nama] = true` untuk benda latar, `ModelBlender.utama[nama] = true` untuk yang dilihat dekat,
- membuka model berat saat layar memuat, bukan di tengah permainan.

Peringatan "Failed to create empty EditableImage" berasal dari pengukuran ini. Hasil unggah tidak terkena jatah itu dan selalu lengkap.
Uji sekali: panggil `ModelBlender.ambil` untuk SEMUA nama dan hitung yang `nil`.

## Makhluk yang seram
Hantu, orang, dan hewan: baca part `makhluk` dulu (cara memahat muka, tangan, kain, rambut, dengan contoh yang jalan).
Bagian di bawah ini untuk makhluk yang bergerak.
- Pecah jadi badan, muka, rambut, dan lengan, lalu beri tulang: pinggul, dada, leher, siku, pergelangan, jari, rok, rambut, rahang.
  Lengan yang hanya punya sendi bahu dan gaun satu balok terlihat kaku, sebagus apa pun teksturnya.
- Tiap sendi memakai pegas dengan kekakuan berbeda. Rambut dan jari tertinggal lalu menyusul; itu yang membuatnya hidup.
- Setiap state punya pose sendiri: curiga (diam, kepala rebah pelan), mencari (meraba), mengejar (mencakar bergantian).
- Langkahnya pincang dan panjang siklusnya mengikuti laju, supaya kakinya tidak meluncur.
- Kejang = dorongan ke laju pegas, bukan mengganti pose. Pose patah-patah 11 kali per detik terbaca sebagai lag.
- Hitung geraknya di modul murni dan uji: tidak ada lompatan sudut, tidak pernah membeku, 30 dan 120 fps sama.
- Salah satu saja: satu mata hilang lebih mengganggu daripada dua.
- Setitik pantulan di mata terbaca dari ujung lorong yang gelap.
- Muka terburuk disimpan untuk skill `jumpscare`.
- Darah di tekstur memengaruhi rating; baca `jumpscare`.

## Checklist uji
- [ ] `problems` kosong; tidak ada muka terbalik atau lubang dari arah pemain melihat.
- [ ] Dilihat di Studio dengan cahaya gamenya, bukan hanya di Blender.
- [ ] Tidak ada bagian yang saling menembus saat pose paling ekstrem.
- [ ] Statistik Studio (Shift+F5) sebelum dan sesudah.
