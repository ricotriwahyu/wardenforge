"""Rak kayu 4,6 x 7,2 x 1,2: satu papan melorot. Isinya buku lapuk atau botol obat."""
import random

from _bantu import bubut


def rak(kit, obat, benih):
    kit.dust = 0.6
    acak = random.Random(benih)
    kayu, tegak = kit.wood("#4a3020", "x", 0.9), kit.wood("#432b1c", "y", 0.9)
    for s in (-1, 1):
        x0, x1 = sorted((s * 2.3, s * 2.18))
        kit.box("Sisi", x0, 0, -0.6, x1, 7.2, 0.6, tegak, 0.03)
    for i in range(4):
        kit.box("Belakang", -2.2 + i * 1.1 + 0.01, 0.1, 0.54, -1.1 + i * 1.1 - 0.01, 7.1, 0.59, tegak, 0.01)
    kit.box("Topi", -2.4, 7.12, -0.68, 2.4, 7.26, 0.62, kayu, 0.04)
    kit.box("Kaki", -2.2, 0.02, -0.5, 2.2, 0.28, -0.42, kayu, 0.02)
    lantai = [0.3, 1.72, 3.1, 4.48, 5.85]
    miring = {3: -2.2}
    for i, y in enumerate(lantai):
        kit.box("Papan", -2.19, y - 0.1, -0.58, 2.19, y, 0.54, kayu, 0.02, rotate=(0, 0, miring.get(i, 0)))
    kertas = kit.painted_metal("#a4946c", 0.2, "#4a3820")
    if obat:
        kaca, tutup = kit.painted("Kaca", 0.12, 0.35, 5, 0.7, 0.05), kit.painted_metal("#191817", 0.2, "#3a3733")
        etiket = kit.painted("Etiket", 0.9, 0.6, 6, 1, 0.1)
        bentuk = [[(0, 0), (0.15, 0), (0.16, 0.04), (0.16, 0.5), (0.11, 0.6), (0.06, 0.64), (0.06, 0.74)], [(0, 0), (0.2, 0), (0.21, 0.03), (0.21, 0.42), (0.17, 0.48), (0.14, 0.5), (0.14, 0.56)], [(0, 0), (0.1, 0), (0.11, 0.03), (0.11, 0.66), (0.06, 0.78), (0.04, 0.8), (0.04, 0.92)]]
        warna = [(0.13, 0.055, 0.02), (0.13, 0.055, 0.02), (0.03, 0.09, 0.05), (0.32, 0.33, 0.29), (0.03, 0.05, 0.1)]
        for i, y in enumerate(lantai):
            x = -1.95
            while x < 1.95:
                if acak.random() < (0.3 if i == 3 else 0.17):
                    x += acak.uniform(0.3, 0.8)
                    continue
                g, s, w = acak.choice(bentuk), acak.uniform(0.85, 1.2), acak.choice(warna)
                r = g[2][0] * s
                z, dy = acak.uniform(-0.38, -0.05), (-x * 0.038 if i == 3 else 0)
                kit_y = y + dy
                bubut(kit, "Botol", x + r, z, [(a * s, kit_y + b * s) for a, b in g], kaca, w, 12)
                a, b = g[-1][0] * s * 1.3, kit_y + g[-1][1] * s
                bubut(kit, "Tutup", x + r, z, [(0, b - 0.03), (a, b - 0.03), (a, b + 0.08), (0, b + 0.08)], tutup, n=10)
                t = g[3][1] * s
                bubut(kit, "Etiket", x + r, z, [(r * 1.01, kit_y + t * 0.3), (r * 1.025, kit_y + t * 0.32), (r * 1.025, kit_y + t * 0.78), (r * 1.01, kit_y + t * 0.8)], etiket, (0.42, 0.36, 0.23), 12)
                x += 2 * r + acak.uniform(0.03, 0.16)
        return
    sampul = [kit.painted_metal(c, 0.7, b) for c, b in (("#3d2320", "#8a7a58"), ("#26333a", "#8a7a58"), ("#39402a", "#8a7a58"), ("#5b4a30", "#a08e66"), ("#1f1d1c", "#6f6450"))]
    for i, y in enumerate(lantai):
        x = -2.05
        while x < 1.9:
            if acak.random() < 0.1:
                x += acak.uniform(0.4, 0.9)
                continue
            dy = -x * 0.038 if i == 3 else 0
            t, l, d = acak.uniform(0.72, 1.1), acak.uniform(0.12, 0.26), acak.uniform(0.6, 0.8)
            m, rebah = acak.choice(sampul), acak.uniform(-3, 3) if acak.random() < 0.8 else acak.uniform(8, 13)
            if acak.random() < 0.14:  # setumpuk rebah
                for k in range(acak.randint(2, 4)):
                    kit.box("Rebah", x, y + dy + k * 0.15, -0.5 + k * 0.02, min(2.1, x + 0.85), y + dy + 0.14 + k * 0.15, 0.1, acak.choice(sampul), 0.02, rotate=(0, acak.uniform(-8, 8), 0))
                x += 1.0
                continue
            kit.box("Buku", x, y + dy, -0.5, x + l, y + dy + t, -0.5 + d, m, 0.025, rotate=(0, 0, rebah))
            kit.box("Isi", x + 0.02, y + dy + t - 0.03, -0.46, x + l - 0.02, y + dy + t + 0.004, -0.5 + d - 0.03, kertas, 0.003, rotate=(0, 0, rebah))
            x += l + 0.015 + abs(rebah) * 0.012
