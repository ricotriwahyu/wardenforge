# Memodelkan hantu dan orang

Yang membuatnya terlihat seperti mainan hampir selalu lima hal ini: badan kapsul tegak lurus, muka polos yang digambari mata, tangan tanpa
jari, baju yang menempel seperti cat, dan warna yang rata. Kerjakan kebalikannya.

## Urutan
1. **Siluet dulu.** Tulis satu kelainan yang terbaca dari ujung lorong gelap: bungkuk, terlalu tinggi, lengan sampai lutut, kepala rebah.
   Satu saja, dibesarkan. Tubuh manusia 5 stud; hantu 5.5 sampai 7.
2. **Badan dari `sculpt`** dengan profil lebar, tebal, dan garis punggung menurut tinggi. Garis punggung yang melengkung memberi pose.
3. **Kain**: lipatan dari `sin(a * 9)` ditambah derau, melebar ke bawah, hilang di bahu; ujungnya robek; lumpur naik dari bawah.
4. **Muka dipahat, bukan digambar**: rongga mata masuk 0.15, alis dan hidung keluar, pipi cekung, mulut masuk. Warna mengikuti dalamnya.
   Mata bola kecil basah di dalam rongga gelap; kiri dan kanan tidak kembar.
5. **Tangan**: siku dan pergelangan menonjol, di antaranya kurus. Empat jari beda panjang dan jempol, melengkung ke dalam.
   **Bahu**: ujung atas lengan ditutup kubah dan masuk ke badan (lihat `kubah` di contoh), lalu bahunya menurun. Lengan yang dipotong rata
   membuat hantu apa pun terlihat seperti balok kayu.
6. **Rambut dari `blade`**: 90 sampai 130 helai dari ubun-ubun, 0.04 stud di luar kulit. Buka celah di depan muka, tutup satu sisi.
7. `model_build`, lihat KEEMPAT sudut. Dari depan mukanya terbaca? Dari dekat ada bolong, sobekan aneh, atau bahu yang lepas?
   Dari belakang masih meyakinkan? Perbaiki satu hal, bangun lagi. Tiga putaran atau lebih itu biasa.

## Angka
- Segitiga (paling banyak 20.000): badan 4.000, muka 5.000, dua lengan 1.500, jari 1.500, sisanya rambut. Terlalu banyak? Kurangi helai rambut.
- Kulit pucat 0.3 sampai 0.4, kain 0.1 sampai 0.2. Yang lebih terang meledak putih kena senter.
- Bagian yang bersambung harus saling masuk 0.1 atau lebih: pangkal lengan di dalam bahu, leher di dalam kepala.
- `campur(warna, ..., wetness)`: angka keempat 1 untuk mata dan mulut, 0 untuk kain.
- Tanpa darah dan luka terbuka: gambar seperti itu bisa membuat akun kena moderasi. Seram dari bentuk, pose, dan mata.
- Pose jangan simetris dan jangan tegak: bungkuk minimal 0.5 stud di kepala, miring kepala minimal 15 derajat, satu bahu lebih rendah 0.1 sampai 0.2.
  Kurang dari itu tidak terbaca di foto.
- Baju harus dikenali dari potongannya, bukan warnanya: kerah, tepi bukaan di depan (dua lembar `sculpt` yang tidak bertemu), kancing, saku,
  tali, lengan baju yang lebih lebar dari tangannya. Kain yang melilit (perban, selendang) dibuat dari `tube` pipih atau pita yang bertumpuk
  dengan tepi timbul, bukan garis yang digambar.
- Tangan: telapaknya ada, jari mulai dari telapak, tebal 0.03 sampai 0.045. Lebih tipis terlihat seperti lidi.
- Atribut kecil menjelaskan siapa ia dulu: kerudung, lencana, sepatu sebelah, gelang nama. Satu atau dua cukup.

## Contoh yang jalan
Tiru cara menyusunnya, bukan tokohnya. Fungsi bantu di atasnya boleh disalin apa adanya.
```python
"""Penunggu sumur: perempuan tua bungkuk berkerudung kain basah. Berdiri di Y 0, menghadap -Z."""
import math
import random

from mathutils import Vector, noise

KULIT, MEMAR, GELAP = (0.36, 0.36, 0.31), (0.13, 0.10, 0.13), (0.006, 0.005, 0.006)
KAIN, LUMPUR = (0.12, 0.13, 0.11), (0.035, 0.028, 0.02)
KEPALA = (0.0, 5.05, -0.55)  # condong ke depan: badannya bungkuk


def campur(a, b, t):
    t = max(0.0, min(1.0, t))
    a, b = (*a, 0)[:4], (*b, 0)[:4]
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def halus(x, a, b):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def antara(daftar, y):
    for (y0, v0), (y1, v1) in zip(daftar, daftar[1:]):
        if y <= y1:
            return v0 + (v1 - v0) * halus(y, y0, y1)
    return daftar[-1][1]


def acak(x, y, z=0.0, skala=1.0, oktaf=3):
    return noise.fractal(Vector((x * skala, y * skala, z * skala)), 1.0, 2.0, oktaf)


def lekuk(x, y, cx, cy, rx, ry):  # 1 di pusat, 0 di tepi lonjong
    return max(0.0, 1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)


def badan(kit):
    kain = kit.painted("Kain", rough=0.85, spots=0.5, scale=2.6, streak=0.4, bump=0.6)
    lebar = [(0, 0.95), (1.4, 0.72), (2.8, 0.50), (3.7, 0.60), (4.3, 0.62), (4.75, 0.24), (5.0, 0.16)]
    tebal = [(0, 0.85), (1.4, 0.62), (2.8, 0.38), (3.7, 0.46), (4.3, 0.42), (4.75, 0.22), (5.0, 0.15)]
    tengah = [(0, 0.25), (2.0, 0.20), (3.4, 0.28), (4.3, 0.05), (5.0, -0.42)]  # garis punggung: inilah bungkuknya

    def bentuk(u, v):
        a = math.tau * u
        ca, sa = math.cos(a), math.sin(a)
        robek = 0.35 * abs(acak(ca, sa, 1, 5)) + 0.12 * abs(math.sin(a * 17))
        y = robek * (1 - v) + 5.0 * v
        jatuh = max(0.0, 1 - y / 3.8)  # lipatan melebar ke bawah, hilang di bahu
        lipat = (0.5 * math.sin(a * 9 + 1.5 * acak(ca, sa, y * 0.3, 1.5)) + 0.5 * acak(ca * 2, y * 0.4, sa * 2, 2.2)) * (0.02 + 0.13 * jatuh)
        warna = campur(KAIN, LUMPUR, halus(2.4 - y + 0.9 * acak(ca, y * 0.6, sa, 1.7), 0, 2.2))
        return ((antara(lebar, y) + lipat) * ca, y, antara(tengah, y) + (antara(tebal, y) + lipat) * sa), warna

    kit.sculpt("Badan", bentuk, (64, 34), (260, 170), kain)


def muka(kit):
    kulit = kit.painted("Kulit", rough=0.55, spots=0.35, scale=7, streak=0.5, bump=0.35, veins=0.9)
    px, py, pz = KEPALA

    def bentuk(u, v):
        a, fi = math.tau * u, math.pi * (0.012 + 0.976 * v)
        x, y, z = 0.34 * math.sin(fi) * math.cos(a), -0.52 * math.cos(fi), 0.42 * math.sin(fi) * math.sin(a)
        x *= 1 - 0.38 * halus(-y, 0.05, 0.5)  # rahang sempit
        warna, masuk = campur(KULIT, MEMAR, 0.6 * halus(acak(x, y, z, 4), 0, 0.5)), 0.0
        if z < 0:
            ax = abs(x)
            mata = lekuk(ax, y, 0.135, 0.05, 0.10, 0.075)
            alis = lekuk(ax, y, 0.13, 0.16, 0.17, 0.05)
            pipi = lekuk(ax, y, 0.20, -0.21, 0.10, 0.15)
            hidung = lekuk(x, y, 0, -0.02, 0.04, 0.14)
            mulut = lekuk(x, y, 0.01, -0.31, 0.11, 0.035 + 0.02 * math.sin(x * 40))
            masuk = 0.15 * math.sqrt(mata) + 0.14 * mulut ** 0.5 + 0.06 * pipi - 0.05 * alis - 0.07 * hidung
            masuk += 0.007 * math.sin(y * 80 + 6 * acak(x, y, 0, 3)) * halus(y, 0.18, 0.26)  # kerut dahi
            warna = campur(campur(campur(warna, MEMAR, 0.7 * pipi), GELAP, 1.6 * mata), GELAP, 2.5 * mulut)
        return (px + x, py + y, pz + z + masuk + 0.01 * acak(x, y, z, 7)), warna

    kit.sculpt("Muka", bentuk, (56, 44), (260, 220), kulit)
    licin = kit.painted("Mata", rough=0.25, spots=0.0, bump=0.0)
    for sisi, besar in ((-1, 0.022), (1, 0.034)):  # dua mata tidak kembar
        cincin = [[(px + sisi * 0.13 + besar * math.sin(f) * math.cos(t), py + 0.045 + besar * math.sin(f) * math.sin(t), pz - 0.27 - besar * math.cos(f))
                   for t in (math.tau * i / 10 for i in range(10))] for f in (math.pi * (0.05 + 0.9 * k / 6) for k in range(7))]
        kit.loft("Mata", cincin, [(0.42, 0.40, 0.32, 1.0)] * 70, licin)


def lengan(kit, sisi):
    kulit = kit.painted("KulitTangan", rough=0.55, spots=0.45, scale=6, streak=0.4, bump=0.4, veins=0.9)
    # (titik, jari-jari): siku dan pergelangan menonjol, di antaranya kurus.
    jalur = [((0.36, 4.42, 0.03), 0.20), ((0.60, 4.05, 0.03), 0.15), ((0.72, 3.5, 0.1), 0.10), ((0.76, 3.0, 0.05), 0.115), ((0.70, 2.3, -0.35), 0.065), ((0.66, 1.95, -0.52), 0.08), ((0.65, 1.7, -0.6), 0.10)]

    def di(t):
        s = min(t * (len(jalur) - 1), len(jalur) - 1.001)
        k, f = int(s), halus(s - int(s), 0, 1)
        (p, r), (q, w) = jalur[k], jalur[k + 1]
        return Vector(p).lerp(Vector(q), s - k), r + (w - r) * f

    def bentuk(u, v):
        # Ujung atas ditutup kubah, bukan dipotong rata: bahu yang terpotong terlihat seperti balok.
        p, r = di(max(0.0, (v - 0.12) / 0.88))
        kubah = min(1.0, v / 0.12) * math.pi / 2
        naik, r = r * math.cos(kubah), r * max(0.05, math.sin(kubah))
        a = math.tau * u
        r *= 1 + 0.12 * acak(math.cos(a), math.sin(a), v * 8, 1.4)
        return (sisi * (p.x + r * math.cos(a)), p.y + naik, p.z + r * (0.65 if v > 0.9 else 1) * math.sin(a)), campur(KULIT, MEMAR, 0.3 + 0.7 * v)

    kit.sculpt("Lengan", bentuk, (12, 26), (80, 170), kulit)
    for k, geser in enumerate((-0.075, -0.025, 0.025, 0.075)):  # empat jari berbuku, panjangnya beda
        panjang = (0.62, 0.78, 0.74, 0.55)[k]
        titik = [(sisi * (0.65 + geser * (1 + t)), 1.75 - panjang * t, -0.6 - 0.22 * math.sin(t * 2.6)) for t in (0, 0.35, 0.7, 1)]
        kit.tube("Jari", titik, 0.026, kulit, sides=7, color=campur(MEMAR, GELAP, 0.4))
    kit.tube("Jempol", [(sisi * 0.58, 1.85, -0.6), (sisi * 0.50, 1.6, -0.72), (sisi * 0.52, 1.4, -0.78)], 0.028, kulit, sides=7, color=MEMAR)


def rambut(kit):
    r = random.Random(4)
    bahan = kit.painted("Rambut", rough=0.7, spots=0.3, scale=20, streak=0.05, bump=0.9)
    px, py, pz = KEPALA
    for k in range(110):  # helai pipih dari ubun-ubun; di depan muka hampir semua dilewati, satu sisi tetap tertutup
        a = math.tau * k / 110 + r.uniform(-0.03, 0.03)
        if -math.sin(a) > 0.3 and -0.75 < math.cos(a) < 0.5 and r.random() < 0.9:
            continue
        panjang, ombak = r.uniform(1.3, 2.4), r.uniform(-0.12, 0.12)

        def pusat(t, a=a, panjang=panjang, ombak=ombak):
            turun = max(0.0, t - 0.3) / 0.7
            f = (0.06 + 0.94 * min(1.0, t / 0.3)) * math.pi / 2
            return (px + (0.40 * math.sin(f) + 0.10 * turun) * math.cos(a) + ombak * turun * math.sin(turun * 5),
                    py + 0.58 * math.cos(f) - panjang * turun, pz + (0.49 * math.sin(f) + 0.06 * turun) * math.sin(a))

        kit.blade("Helai", pusat, lambda t: 0.045 * (1 - 0.85 * t) + 0.004, 0.012, 10, bahan, color=(0.012, 0.011, 0.012))


def build(kit):
    badan(kit)
    muka(kit)
    lengan(kit, 1)
    lengan(kit, -1)
    rambut(kit)
```
