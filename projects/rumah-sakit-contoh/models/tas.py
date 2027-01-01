# Tas ransel anak yang terkulai di lantai, ritsletingnya terbuka. Muka depannya -Z.
import math


def build(kit):
    kit.dust = 0.7
    kain = kit.painted("Kain", rough=0.93, spots=0.5, scale=6, bump=0.6)
    tali = kit.painted("Tali", rough=0.92, spots=0.4, scale=9, bump=0.5)
    logam = kit.steel()
    MERAH, BIRU = (0.17, 0.035, 0.03), (0.03, 0.055, 0.1)

    def badan(u, v):
        a, y = math.tau * u, 1.62 * v
        # Kotak bersudut bulat yang ambruk ke depan dan menggembung di bawah.
        c, s = math.cos(a), math.sin(a)
        kotak = (abs(c) ** 5 + abs(s) ** 5) ** (-0.2)
        gemuk = 1 + 0.16 * math.sin(math.pi * min(1, v * 1.5)) - 0.2 * v ** 3
        x, z = 0.56 * kotak * c * gemuk, 0.33 * kotak * s * gemuk
        z -= 0.22 * v ** 2
        lipat = 0.022 * math.sin(v * 19 + c * 3) * (0.3 + v) + 0.012 * math.sin(a * 13 + v * 21)
        x, z = x * (1 + lipat), z * (1 + lipat)
        warna = MERAH if v < 0.66 else BIRU
        if 0.655 < v < 0.68 or 0.9 < v < 0.915:
            warna = (0.02, 0.02, 0.02)
        if v > 0.93:
            y -= 0.14 * (v - 0.93) / 0.07 * (1 + 0.4 * c)  # mulutnya terbuka ke dalam
            x, z = x * 0.8, z * 0.62 - 0.05
            warna = (0.006, 0.006, 0.006)
        return (x, y + 0.02 * math.sin(a * 3) * v, z), (*warna, 0.0)

    kit.sculpt("Badan", badan, low=(20, 14), high=(300, 260), material=kain)

    def saku(u, v):
        a = math.tau * u
        c, s = math.cos(a), math.sin(a)
        kotak = (abs(c) ** 5 + abs(s) ** 5) ** (-0.2)
        tutup = math.sin(math.pi * min(1, v * 0.9 + 0.05)) ** 0.35
        warna = BIRU if v < 0.72 else (0.02, 0.035, 0.065)
        return (0.4 * kotak * c * tutup, 0.12 + 0.68 * v, -0.4 + 0.15 * kotak * s * tutup - 0.03 * v), (*warna, 0.0)

    kit.sculpt("Saku", saku, low=(12, 6), high=(180, 120), material=kain)
    for x in (-0.3, 0.3):
        s = 1 if x > 0 else -1
        kit.tube("Tali", [(x, 1.4, 0.1), (x + s * 0.1, 1.2, 0.5), (x + s * 0.14, 0.45, 0.55), (x + s * 0.06, 0.08, 0.36)], 0.055, tali, sides=6, bend=0.25, color="#1c1b1a")
    kit.tube("Jinjing", [(-0.14, 1.5, 0.02), (-0.12, 1.76, 0.0), (0.12, 1.76, 0.0), (0.14, 1.5, 0.02)], 0.035, tali, sides=6, bend=0.08, color="#1c1b1a")
    kit.box("Gesper", -0.09, 0.66, -0.63, 0.09, 0.77, -0.58, logam, 0.015)
    # Gantungan kunci anak: boneka kain kecil.
    kit.tube("Gantungan", [(0.38, 0.72, -0.47), (0.44, 0.5, -0.55)], 0.012, tali, sides=4, color="#5a4a30")

    def boneka(u, v):
        a, p = math.tau * u, math.pi * v
        r = 0.075 * math.sin(p) ** 0.7 * (1.0 if v < 0.45 else 0.8 + 0.4 * v)
        return (0.45 + r * math.cos(a), 0.5 - 0.24 * v, -0.56 + r * 0.8 * math.sin(a)), (0.16, 0.12, 0.07, 0.0)

    kit.sculpt("Boneka", boneka, low=(6, 5), high=(60, 50), material=kain)
