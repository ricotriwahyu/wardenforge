# Tong sampah seng beralur, tutupnya miring dan tidak rapat. Tinggi sampai gagang tutup 2,95.
import math

from _putar import putar


def build(kit):
    kit.dust = 0.7
    seng, tua = kit.steel("#5d625f", "#5a3219"), kit.painted_metal("#4a514d", 0.95)
    alur = lambda a, y: (0.022 * math.cos(a * 14) if 0.2 < y < 2.45 else 0) - 0.06 * math.exp(-((a - 5.0) / 0.4) ** 2 - ((y - 1.4) / 0.4) ** 2)
    garis = [(0.8, 0.0), (0.84, 0.03), (0.82, 0.16), (0.82, 0.24), (0.85, 0.9), (0.88, 1.6), (0.905, 2.4), (0.91, 2.5), (0.95, 2.55), (0.95, 2.6), (0.88, 2.58), (0.86, 2.4)]
    putar(kit, "Badan", garis, seng, 56, alur)
    m = math.radians(5)
    geser = lambda x, y, z: (x * math.cos(m) - y * math.sin(m) + 0.1, 2.6 + x * math.sin(m) + y * math.cos(m) + 0.07, z + 0.05)
    n = 28
    tutup = [(1.03, -0.09), (1.05, -0.03), (1.03, 0.02), (0.85, 0.07), (0.5, 0.15), (0.16, 0.18)]
    cincin = [[geser(r * math.cos(math.tau * k / n), y, r * math.sin(math.tau * k / n)) for k in range(n)] for r, y in tutup]
    kit.loft("Tutup", cincin, [(0.5, 0.5, 0.5, 0.0)] * (n * len(tutup)), tua)
    kit.tube("GagangTutup", [geser(-0.2, 0.15, 0), geser(-0.2, 0.32, 0), geser(0.2, 0.32, 0), geser(0.2, 0.15, 0)], 0.03, seng, bend=0.07)
    for s in (-1, 1):
        kit.tube("Pegangan", [(-0.18, 2.05, s * 0.9), (-0.18, 2.0, s * 1.04), (0.18, 2.0, s * 1.04), (0.18, 2.05, s * 0.9)], 0.03, seng, bend=0.06)
