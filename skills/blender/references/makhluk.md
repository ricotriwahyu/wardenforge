# Memodelkan hantu dan orang

Yang membuatnya terlihat seperti mainan: berdiri lurus dengan tangan di samping, mata bola tanpa kelopak, kain bergaris tegak seperti kulit
kayu, dan warna yang rata. Kepala, tangan, dan lengan sudah ada pahatannya di kit; tenagamu dipakai untuk pose, baju, dan cerita.

## Urutan
1. **Satu kalimat kerja**, bukan kata sifat: "ia membungkuk untuk mengintip ke bawah ranjang". Kalimat itu menentukan posenya.
2. **Pose sebelum detail.** Tulis letak enam titik: pinggul, dada, kepala, dua tangan, lutut yang menekuk. Kepala paling sedikit 0.6 stud di
   depan pinggul atau 0.4 di sampingnya. Kedua tangan mengerjakan hal berbeda; paling banyak satu yang tergantung.
3. **Badan dari `sculpt`** menurut tinggi: lebar, tebal, garis punggung (depan-belakang), dan geseran (kiri-kanan). Pinggul dan bahu miring
   berlawanan arah.
4. **Kepala dari `kit.head`.** Pilih satu ekspresi, jangan semua sekaligus:
   | Kesan | Angka |
   |---|---|
   | kosong, menunggu | `lids=(.35, .3), jaw=.12, gaunt=.9` |
   | memohon | `lids=(.75, .6), jaw=.5, turn=(12, 0, -18)`, mata ke atas |
   | senang melihatmu | `lids=(.6, .6), grin=.8, jaw=.15`, kepala lurus ke pemain |
   | menjerit | `lids=(1, 1), jaw=1` — simpan untuk jumpscare |
   Dua mata tidak pernah sama: bedakan `lids` 0.1 sampai 0.4. Mata menatap pemain walau badannya menghadap ke lain arah.
   Yang mukanya tertutup (perban, masker, kerudung) tetap memakai `kit.head`, lalu penutupnya ditaruh 0.02 stud di luar kulitnya.
5. **Lengan `kit.limb`, tangan `kit.hand`.** Lengan lima titik: bahu, tengah, siku, tengah, pergelangan; jari-jari 0.15, 0.115, 0.10, 0.088,
   0.058. Pangkalnya masuk ke badan. `at` tangan = titik terakhir lengan, `along` = arah jarinya.
6. **Kain** ditarik dari titik yang menahannya (bahu, pinggul, lutut, siku), lihat `lipatan` di contoh. Lipatan sejajar di seluruh badan
   terlihat seperti kayu. Kotoran mengendap di lekuknya dan naik dari bawah.
7. **Rambut dari `blade`**, 70 sampai 90 helai, jatuh lurus ke bumi walau kepalanya rebah. Buka celah di depan muka.
8. `model_build`, lihat KEENAM gambar. Kolom kanan itulah yang dilihat pemain: disorot senter dari dekat, dan dari ujung lorong.
   Dari jauh: posenya masih terbaca? Dari dekat: mata dan mulutnya tidak tertutup? Dari belakang: ada lubang di leher atau bahu?
   Perbaiki satu hal, bangun lagi. Tiga putaran atau lebih itu biasa.

## Angka
- Segitiga (paling banyak 20.000): `head` 5.800, dua `hand` 3.200, dua lengan 800, badan dan baju 4.000, rambut 5.000, sisanya perlengkapan.
- `uvUsed` di bawah 0.5 berarti teksturnya terbuang. `kit.detail = 2` sebelum membuat bagian yang dilihat dekat (lencana, masker), lalu kembalikan
  ke 1. Muka dan tangan sudah mendapat jatah lebih.
- Tubuh manusia 5 stud; hantu 5.5 sampai 7. Kulit 0.25 sampai 0.35, kain 0.1 sampai 0.25. Yang lebih terang meledak putih kena senter.
- Bagian yang bersambung harus saling masuk 0.1 atau lebih: pangkal lengan di dalam bahu, leher di dalam kepala.
- Warna keempat = basah: 1 untuk mata dan mulut, 0.2 untuk kain lembap, 0 untuk kain kering.
- Tanpa darah dan luka terbuka: gambar seperti itu bisa membuat akun kena moderasi. Seram dari pose, mata, dan tangan.
- Baju harus dikenali dari potongannya, bukan warnanya: kerah, tepi bukaan di depan (dua lembar `sculpt` yang tidak bertemu), kancing, saku,
  tali, lengan baju yang lebih lebar dari tangannya. Kain yang melilit dibuat dari pita bertumpuk dengan tepi timbul, arah lilitannya
  berganti-ganti, dan ada ujung yang lepas.
- Atribut kecil menjelaskan siapa ia dulu: kerudung, lencana, sepatu sebelah, gelang nama. Satu atau dua cukup.

## Contoh yang jalan
Tiru cara menyusunnya, bukan tokohnya. Fungsi bantu di atasnya boleh disalin apa adanya.
```python
"""Penunggu sumur: perempuan membungkuk, satu tangan meraih, kepala menoleh ke yang melihat. Berdiri di Y 0, menghadap -Z."""
import math
import random

from mathutils import Vector, noise
KULIT, MEMAR = (.30, .30, .25), (.12, .09, .11)
KAIN, LUMPUR, BASAH = (.17, .175, .15), (.035, .027, .018), (.07, .075, .065)
KEPALA = (.10, 4.62, -1.02)

def halus(x, a, b):
    t = max(0., min(1., (x - a) / (b - a))); return t * t * (3 - 2 * t)
def campur(a, b, t):
    t = max(0., min(1., t)); return tuple(x + (y - x) * t for x, y in zip(a, b))
def antara(daftar, y):
    for (y0, v0), (y1, v1) in zip(daftar, daftar[1:]):
        if y <= y1: return v0 + (v1 - v0) * halus(y, y0, y1)
    return daftar[-1][1]
def acak(x, y, z=0., skala=1., oktaf=3): return noise.fractal(Vector((x * skala, y * skala, z * skala)), 1., 2., oktaf)

# Kain ditarik dari titik-titik yang menahannya: (sudut keliling, tinggi, banyak lipatan, panjang, dalam)
TAHAN = [(0.15, 4.3, 7, 1.5, .050), (3.0, 4.15, 7, 1.6, .050), (-1.05, 2.0, 6, 1.5, .075), (-2.4, 3.0, 5, 1.2, .045), (1.6, 3.5, 6, 2.0, .050)]
def lipatan(a, y):
    d = 0.
    for s, t, n, panjang, dalam in TAHAN:
        g = math.atan2(math.sin(a - s), math.cos(a - s)) * .8; j = math.hypot(g, t - y)
        d += halus(t + .3 - y, 0, .5) * dalam * math.cos(math.atan2(g, t - y + .12) * n + 2.2 * acak(g, y * .5, s, 1.1)) * math.exp(-(j / panjang) ** 2) * halus(j, .02, .3)
    return d

def badan(kit):
    kain = kit.painted("Kain", rough=.8, spots=.45, scale=2.6, streak=.5, bump=.5)
    lebar = [(0, .92), (1., .74), (2.3, .56), (3., .44), (3.7, .52), (4.15, .52), (4.42, .36), (4.6, .17)]
    tebal = [(0, .80), (1., .66), (2.3, .50), (3., .34), (3.7, .40), (4.15, .36), (4.42, .26), (4.6, .15)]
    punggung = [(0, .30), (1.4, .18), (2.5, .30), (3.3, .22), (4., -.22), (4.6, -.82)]
    geser = [(0, 0), (1.6, .10), (2.6, .12), (3.6, -.02), (4.6, .06)]
    def bentuk(u, v):
        a = math.tau * u; ca, sa = math.cos(a), math.sin(a)
        robek = .30 * abs(acak(ca, sa, 1, 2.5)) + .22 * max(0, acak(ca, sa, 4, 7)); y = robek * (1 - v) + 4.6 * v
        lutut = .24 * math.exp(-((a - 5.25) / .42) ** 2 - ((y - 1.75) / .55) ** 2)         # satu lutut mendorong kainnya
        juntai = halus(2.2 - y, 0, 2) * (.11 * math.sin(a * 5 + 1.8 * acak(ca, sa, y * .25, 1.2)) + .05 * math.sin(a * 11 + 3 * acak(ca, sa, y * .3, 1.5)))
        d = lipatan(a if a < math.pi else a - math.tau, y) + juntai + lutut + .035 * acak(ca * 1.5, y * .8, sa * 1.5, 1.6)
        iga = .012 * math.sin(y * 26) * math.exp(-((y - 3.75) / .25) ** 2) * (1 if sa < 0 else .4)
        warna = campur(KAIN, LUMPUR, halus(1.9 - y + 1.1 * acak(ca, y * .5, sa, 1.5), 0, 1.9)); warna = campur(warna, BASAH, .8 * halus(acak(ca, y * .35, sa, 1.1) + .3 * (y - 3), .1, .5))
        warna = campur(warna, (.02, .018, .015), halus(-d, .01, .10) * .6)                         # kotoran mengendap di lekuk
        return (antara(geser, y) + (antara(lebar, y) + d + iga) * ca, y, antara(punggung, y) + (antara(tebal, y) + d + iga) * sa), (*warna, .25 * halus(y, 2.5, 4))
    kit.sculpt("Badan", bentuk, (50, 36), (300, 240), kain)

def anggota(kit):
    kulit = kit.painted("Kulit", rough=.5, spots=.4, scale=6, streak=.35, bump=.4, veins=.9)
    kit.limb("Leher", [(.02, 4.16, -.42), (.05, 4.34, -.72), (.10, 4.50, -.95)], [.17, .14, .15], kulit, KULIT, (12, 8))
    # kanan: meraih ke depan, telapak ke bawah
    kit.limb("LenganKanan", [(.36, 4.08, -.24), (.60, 3.74, -.52), (.74, 3.42, -.95), (.66, 3.52, -1.45), (.56, 3.62, -1.95)], [.15, .115, .10, .088, .058], kulit, (KULIT, campur(KULIT, MEMAR, .4)), (11, 18), seed=3)
    kit.hand((.56, 3.62, -1.95), (-.15, -.05, -1), (0, 1, -.1), size=1.12, curl=.35, spread=.9, side=1, skin=KULIT, nails=.5, seed=4)
    # kiri: tergantung terlalu panjang, punggung tangannya ke depan
    kit.limb("LenganKiri", [(-.36, 4.02, -.22), (-.64, 3.58, -.26), (-.78, 3.02, -.22), (-.80, 2.45, -.38), (-.76, 1.92, -.52)], [.15, .115, .10, .088, .058], kulit, (KULIT, campur(KULIT, MEMAR, .6)), (11, 18), seed=6)
    kit.hand((-.76, 1.92, -.52), (.06, -1, -.12), (-.35, 0, -1), size=1.12, curl=.55, spread=.3, side=-1, skin=campur(KULIT, MEMAR, .25), nails=.5, seed=8)

def rambut(kit):
    r = random.Random(4); bahan = kit.painted("Rambut", rough=.45, spots=.2, scale=20, streak=.05, bump=.9); px, py, pz = KEPALA; px -= .01
    for k in range(84):
        a = math.tau * k / 84 + r.uniform(-.04, .04); depan = -math.sin(a)
        if depan > .35 and -.80 < math.cos(a) < .62 and r.random() < .95: continue
        panjang, ombak, ikal = r.uniform(1.0, 2.2), r.uniform(-.10, .10), r.uniform(0, 6)
        def pusat(t, a=a, panjang=panjang, ombak=ombak, ikal=ikal):
            j = max(0., t - .34) / .66; f = (.05 + .95 * min(1., t / .34)) * math.pi / 2
            x, y, z = .405 * math.sin(f) * math.cos(a), .50 * math.cos(f), .05 + .455 * math.sin(f) * math.sin(a)
            # kepala rebah: rambutnya jatuh lurus ke bumi, bukan ikut miring
            c, s = math.cos(-.34), math.sin(-.34); x, y = x * c - y * s, x * s + y * c
            return px + x + ombak * j * math.sin(j * 4 + ikal), py + y - panjang * j, pz + z + .04 * j * math.sin(j * 5 + ikal) + (.10 * j if math.sin(a) > 0 else -.02 * j)
        kit.blade("Helai", pusat, lambda t: .060 * (1 - .8 * t) + .004, .012, 8, bahan, color=(.010, .009, .010))

def build(kit):
    badan(kit); anggota(kit)
    kit.head(at=KEPALA, turn=(10, 6, -20), skin=KULIT, bruise=MEMAR, gaunt=1, jaw=.55, lids=(.75, .30), gaze=(0, 4), age=.7, seed=5)
    rambut(kit)
```
