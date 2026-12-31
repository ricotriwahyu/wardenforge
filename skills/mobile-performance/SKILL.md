---
name: mobile-performance
description: tombol sentuh, streaming, dan batas lampu supaya lancar di HP lemah
---
# mobile-performance

Sebagian besar pemain Roblox memakai HP. Anggarannya: 30 fps di HP lama, 60 di HP baru, tombol terjangkau jempol.

## Pasang
```lua
Kualitas.mulai() -- lampu terdekat saja yang hidup; jumlahnya mengikuti fps sungguhan
local aksi = Tombol.mulai({
	{ nama = "Lari", teks = "LARI", tombol = Enum.KeyCode.LeftShift, gamepad = Enum.KeyCode.ButtonL3 },
	{ nama = "Senter", teks = "SENTER", tombol = Enum.KeyCode.F, gamepad = Enum.KeyCode.ButtonY },
})
aksi["Lari"].Pressed:Connect(function() end)
```
Lampu bertag `LampuPenting` (senter, tanda keluar) tidak pernah dimatikan. `Kualitas` hanya menyentuh `Enabled` dan `Shadows`.

Atribut pemain `SetMutu` 1..3 memaksa tingkatnya, 0 kembali otomatis. Layar setelannya: `graphics-settings`.

## Anggaran
| Hal | Batas |
| --- | --- |
| Part terlihat dari satu titik | 1.500 |
| Draw call | 500 |
| Lampu menyala | 8, berbayangan 2 |
| Segitiga satu model Blender | 20.000 |
| Tekstur | 1024 untuk yang dilihat dekat, 512 untuk sisanya |

`StreamingEnabled` harus menyala. Klien memakai `WaitForChild` untuk apa pun di Workspace.

## Poni dan jempol
- `IgnoreGuiInset` berhenti di tepi poni. Hitam, pita adegan, dan vinyet harus lewat: `ScreenInsets = None`, atau
  `ClipToDeviceSafeArea = false` dengan kotak yang dilebihkan 200 piksel supaya tulisannya tetap di daerah aman.
- Kedua pojok bawah milik jempol (jalan di kiri, lompat di kanan). Kartu dan tombol menu pindah ke atas.
- Tombol lari dan senter disembunyikan selama ada kertas atau panel di depan muka.
- Tombol minimal 40 piksel tinggi, berjarak. "Lanjut" dan "Keluar" yang tipis berdempetan salah tekan.
- Petunjuk tombol mengikuti `PreferredInput`: "Lewati (Spasi)" tidak ada artinya di HP.

## Checklist uji
- [ ] Device Simulator: HP kecil mendatar dan tegak. `studio_text` tidak melaporkan teks terpotong.
- [ ] Tombol tidak menutupi tombol lompat, joystick, atau teks tujuan.
- [ ] Statistik Studio (Shift+F5) di titik terberat map: draw call dan fps dicatat.
- [ ] HP sungguhan, 10 menit, sampai hangat. Simulator tidak meniru panas dan memori.
