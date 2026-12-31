---
name: level-puzzle
description: kunci, petunjuk, pintu, tujuan, checkpoint, dan beberapa ending yang terbukti tidak bisa buntu
---
# level-puzzle

Kunci, pintu, tujuan, checkpoint, dan beberapa ending, ditulis sebagai data. `Rancangan.periksa` mencoba semua urutan main dan
menolak rancangan yang bisa buntu, sebelum gamenya dijalankan.

## Rancangan
```lua
return {
	mulai = "lorong",
	pintu = {
		{ id = "kelas", dari = "lorong", ke = "kelas" },
		{ id = "aula", dari = "lorong", ke = "aula", butuh = { "kunciAula" } },
	},
	benda = { { id = "kunciAula", nama = "Kunci aula", ruang = "kelas", petunjuk = "Tertulis: AULA" } },
	tujuan = { { id = "kunci", teks = "Cari kunci aula di ruang kelas", selesai = { "kunciAula" } } },
	akhir = { { id = "keluar", ruang = "serambi", judul = "KAMU KELUAR", teks = "Tapi kursinya kosong." } },
}
```
`butuh` dan `tanpa` di `akhir` membedakan ending baik dan buruk. Template `lorong` punya contoh lengkap di `TekaTeki.luau`.

Di map, benda dikenali dari tag dan atribut:

| Tag | Atribut |
| --- | --- |
| `Benda` | `BendaId` |
| `Pintu` | `PintuId`, `Engsel` 1 atau -1; tulis `canCollide: false`, dipadatkan saat main |
| `TempatSembunyi` | `TempatId` |
| `Checkpoint` | `CheckpointId` |
| `JalanKeluar` | `Ruang` |

```lua
local misi = Misi.new(TekaTeki)
Interaksi.mulai(misi, kait) -- kait: hidup, bunyi, sembunyi, penghuni, pesan, kejadian
```

Tempat sembunyi boleh diberi atribut `Nama` ("Kolong meja"). `Interaksi.pintuDekat` dan `Interaksi.usil` membuat pintu yang membuka
sendiri lalu terbanting.

## Terhalang tembok
Prompt bawaan Roblox menembus tembok. `Jangkau` memeriksanya di server dan `PromptJujur` menyembunyikannya di klien dengan aturan yang sama.
Pintu diperiksa dari MUKANYA, bukan titik tengahnya, karena daunnya duduk di dalam bukaan. Potongan tembok di sekitar jendela pendek-pendek;
beri nama `Wall`, `Kaca`, atau `PapanTutup` supaya tetap dihitung tembok. Audit: dari titik di balik tiap tembok, tidak ada prompt yang aktif.

## Merancang
- Pemain harus melihat pintu terkunci **sebelum** menemukan kuncinya.
- Benda tidak pernah habis dipakai. Aturan inilah yang membuat jalan buntu bisa dibuktikan tidak ada.
- Ending bagus menuntut sesuatu yang ditawarkan, bukan disembunyikan.
- Petunjuk ada di dunia (cahaya, jejak, bunyi); teks tujuan hanya pengingat.

## Checklist uji
- [ ] Tes `periksa` untuk `TekaTeki` lolos di `project_check`.
- [ ] Tiap ending dicapai sungguhan di Studio.
- [ ] Tertangkap setelah checkpoint: hidup di sana, benda tetap ada.
- [ ] Dua pemain menekan benda yang sama bersamaan: hanya satu yang tercatat.
- [ ] Orang yang belum pernah main tahu harus ke mana dalam 60 detik.
