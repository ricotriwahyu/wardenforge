# Mulai di sini

Folder ini adalah alat untuk membuat game Roblox lewat obrolan dengan AI. Bisa untuk genre apa pun, tapi sebagian besar
panduannya lahir dari game horor. Halaman ini memberi tahu apa yang bisa langsung dipakai dan apa yang belum ada.

- Untuk kamu: berkas ini. Rincian alat: `README.id.md`.
- Untuk AI: `AGENTS.md` (dibaca Claude Code lewat `CLAUDE.md`).

## 1. Pasang dari nol

Butuh Windows, Roblox Studio, dan internet.

1. Pasang **Node.js 24 atau lebih baru** dari https://nodejs.org.
2. Pasang **Claude Code** dan masuk ke akunmu.
3. Taruh folder ini di tempat tetap, misalnya `D:\wardenforge`. Jangan dijalankan dari dalam zip.
4. Buka PowerShell di folder ini, lalu:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

Ia bertanya soal Blender dan Blender MCP. Dua-duanya boleh dijawab tidak, dan bisa ditambah nanti. Semua unduhannya masuk ke
folder `.tools` di sini; kalau unduhannya putus, jalankan lagi perintah yang sama.

Mau memastikan pemasangannya benar?

```powershell
npm test
```

Hasil yang benar: `pass 30`, `fail 0`.

## 2. Sambungkan ke Claude Code

1. Di folder ini, jalankan `claude`.
2. Ia bertanya apakah server `roblox-mcp` boleh dipakai. Setujui. Ketik `/mcp` untuk melihat statusnya.
3. Tulis: *"pasang plugin Studio"*. Sesudah itu tutup dan buka lagi Roblox Studio.
4. Kalau Studio bertanya soal akses ke `localhost`, izinkan.

### MCP resmi Roblox (sangat disarankan)
Alat di folder ini **tidak** bisa memainkan game atau mengambil tangkapan layar. Itu tugas MCP resmi buatan Roblox. Nyalakan
di Roblox Studio lewat setelan MCP di jendela Assistant, lalu di PowerShell:

```powershell
claude mcp add Roblox_Studio -- cmd.exe /c '%LOCALAPPDATA%\Roblox\mcp.bat'
```

Letak tombolnya bisa berubah mengikuti versi Studio. Kalau tidak ketemu, cari "Studio MCP server" di https://create.roblox.com/docs.

## 3. Sambungkan Blender (boleh dilewati)

| Mau apa | Perintah |
|---|---|
| AI membuat model sendiri, tanpa membuka Blender | `powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Blender ya -BlenderMcp tidak` |
| AI juga mengendalikan jendela Blender yang terbuka | `powershell -ExecutionPolicy Bypass -File .\setup.ps1 -Blender ya -BlenderMcp ya` |

Pilihan pertama biasanya cukup. Blendernya sekitar 400 MB dan terpisah dari Blender lain di komputermu.

Pilihan kedua butuh `uv`: `winget install --id=astral-sh.uv -e`, lalu buka PowerShell baru dan jalankan setup lagi. Sesudah itu buka
`.tools\blender\blender.exe`, dan mulai ulang Claude Code. Ini buatan komunitas, bukan buatan Blender.

## 4. Mulai game baru

Tulis keinginanmu dengan kalimat biasa. Yang membantu AI: pemain melakukan apa berulang-ulang, cara menang, cara kalah, berapa
orang, dan suasananya. Tambahkan "pakai panduan make-game" dan "template kosong".

| Template | Untuk |
|---|---|
| `kosong` | semua genre selain horor |
| `horor` | contoh game horor utuh |
| `lorong` | satu lorong, satu monster, semua kode horor terpasang |

## 5. Panduan mana untuk genre apa

Ada 44 panduan di `skills/`.

**Dipakai di semua genre:** `make-game`, `build-map`, `write-code`, `judge`, `multiplayer-server`, `mobile-performance`,
`playtest-debug`, `playtest-bot`, `studio-capture`, `two-languages`, `graphics-settings`, `first-minutes`, `safe-upload`, `blender`,
`compare-versions`.

**Bisa dipakai kalau perlu, contohnya masih bertema horor:** `sfx-vfx` (kodenya umum, daftar suaranya seram), `level-puzzle`,
`difficulty-balance`, `party-lobby`, `robux-shop`, `achievements`, `story-endings`, `set-dressing`, `weather-fog`, `held-objects-ui`,
`lights-and-radio`, `cinematic-trailer`, `voice-dubbing`, `blender-film`.

**Khusus horor, lewati untuk genre lain:** `horror`, `horror-ai`, `scare-director`, `jumpscare`, `ghost-animation`, `hide-and-breath`,
`memory-puzzle`, `old-camera`, `easter-eggs`, `idle-ending`, `trailer-fx`. (`horror-ai` boleh dilirik kalau butuh musuh yang patroli dan
mengejar.)

### Yang jujur belum ada
Tidak ada panduan khusus untuk **obby, tycoon, simulator, RPG, balapan, atau pertarungan**. Juga belum ada panduan atau kode siap pakai untuk:
- uang dalam game, upgrade, dan rebirth,
- menyimpan kemajuan pemain (hanya ada contoh kecil di `projects/kursi-turun-lengkap/src/server/Arsip.luau`),
- tas barang, misi dan dialog, pertarungan, hewan peliharaan, kendaraan, hadiah acak.

AI tetap bisa membuatnya, tapi menulisnya dari awal. Minta aturannya ditulis sebagai modul yang bisa dites. Kalau MCP resmi Roblox
tersambung, minta juga ia membaca panduan resminya dulu.

### Obby
- Pakai: panduan semua genre, `level-puzzle` untuk checkpoint, `difficulty-balance` untuk cara mengatur sulitnya.
- **Awas:** pemeriksa map menolak pijakan yang melayang, dan hanya memeriksa jalan kaki, bukan lompatan. Beri pijakan tiang sampai tanah,
  atau minta pijakannya dibuat oleh skrip dari daftar angka, dengan tes jarak lompatnya.

> Pakai panduan make-game, template kosong. Buat obby 15 rintangan bertema pasar malam untuk 1 sampai 8 orang. Jatuh kembali ke checkpoint
> terakhir. Pijakannya dibuat skrip dari satu daftar, dan ada tes bahwa semua lompatan bisa dilewati. Harus enak di HP.

### Tycoon
- Pakai: panduan semua genre, `robux-shop` kalau mau berjualan, `achievements`.
- Dibuat dari awal: uang, tombol beli, kepemilikan lahan, simpan data.

> Pakai panduan make-game, template kosong. Buat tycoon warung bakso untuk 6 orang, satu lahan per orang. Server yang menghitung uang.
> Buat dulu modul uang dan upgrade dengan tes: 20 menit bermain normal harus sampai membuka cabang kedua. Belum perlu Robux.

### Simulator
- Pakai: panduan semua genre, `difficulty-balance` untuk cara menguji angka, `robux-shop`.
- Dibuat dari awal: kumpul dan jual, upgrade, area baru, hewan peliharaan. Hadiah acak yang dibayar Robux punya aturan khusus dari Roblox:
  minta AI memeriksanya dulu.

> Pakai panduan make-game, template kosong. Buat simulator memancing di danau desa. Lempar, tarik, jual, beli joran lebih bagus. Tiga area.
> Tampilkan tabel harga dan hasil simulasinya sebelum membuat map.

### RPG
- Pakai: panduan semua genre, `story-endings`, `level-puzzle` (kunci, pintu, tujuan), `set-dressing`, `weather-fog`, `held-objects-ui`.
- Dibuat dari awal: pertarungan, level, tas barang, misi, dialog, simpan data. Mulai dari satu desa dan satu misi.

> Pakai panduan make-game, template kosong. Buat RPG kecil: satu desa, satu hutan, satu misi mengantar obat, satu jenis musuh. Pertarungan
> dihitung server. Selesaikan ini sampai bisa dimainkan sebelum menambah apa pun.

### Main bareng beronde (tebak-tebakan, sembunyi-cari, bertahan hidup)
- Pakai: panduan semua genre, `party-lobby`, `difficulty-balance`, `achievements`. Ini yang paling banyak tertolong selain horor.

> Pakai panduan make-game, template kosong. Buat sembunyi-cari 2 sampai 10 orang di sekolah. Yang sembunyi bisa menyamar jadi kursi.
> Satu ronde 4 menit, dan penjaganya bergantian.

### Horor
- Pakai: `horror` dulu, lalu template `lorong`. Baca bagian 6 sebelum mengunggah.

## 6. Sebelum menerbitkan

- **Jangan mengunggah gambar atau model berdarah.** Satu gambar saja bisa membuat akunmu dihukum. Hantu bawaan template `lorong` **berdarah**:
  aman untuk dicoba di Studio, jangan diunggah.
- AI harus menunjukkan gambar tiap aset dan menunggu kamu menyetujui **namanya satu per satu**.
- Berkas yang namanya berakhir `-pratinjau.rbxl` hanya untuk dicoba. Jangan diterbitkan.
- Coba sendiri di HP sungguhan. Seru, seram, dan suaranya tidak bisa dinilai AI.

## 7. Kalau macet

| Masalah | Coba |
|---|---|
| `setup.ps1` tidak boleh dijalankan | pakai perintah lengkap dengan `-ExecutionPolicy Bypass` |
| "Node.js terlalu lama" | pasang versi 24 ke atas, lalu buka PowerShell baru |
| Alat `studio_*` bilang Studio tidak ada | plugin belum terpasang, Studio belum dibuka ulang, atau akses `localhost` ditolak |
| Map ditolak | bacakan pesannya ke AI; map lama tidak berubah |
| Lainnya | tulis *"cek project_status"* |

## Isi paket ini
Folder `projects/` hanya berisi **cuplikan** kode yang ditunjuk panduan, bukan game utuh. Jangan dihapus: panduannya membacanya.
