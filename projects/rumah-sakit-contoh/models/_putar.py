"""Benda putar: garis luar (jari-jari, tinggi) diputar mengelilingi sumbu Y."""
import math


def putar(kit, nama, garis, bahan, keliling=20, rusak=None, warna=(0.5, 0.5, 0.5)):
    cincin, cat = [], []
    for r, y in garis:
        for k in range(keliling):
            a = math.tau * k / keliling
            q = r * (1 + (rusak(a, y) if rusak else 0))
            cincin.append((q * math.cos(a), y, q * math.sin(a)))
            cat.append((*warna, 0.0))
    n = keliling
    return kit.loft(nama, [cincin[i * n:(i + 1) * n] for i in range(len(garis))], cat, bahan)
