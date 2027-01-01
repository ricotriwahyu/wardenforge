# Ember seng penyok: bibir digulung, dua gelang, telinga, dan gagang kawat yang rebah. Tinggi 1,06.
import math

from _putar import putar


def build(kit):
    kit.dust = 0.5
    seng, kawat = kit.steel("#6b706f", "#5a3018"), kit.steel("#4c4f4f", "#4a2817")
    penyok = lambda a, y: -0.07 * math.exp(-((a - 2.1) / 0.35) ** 2 - ((y - 0.5) / 0.22) ** 2) - 0.04 * math.exp(-((a - 4.6) / 0.3) ** 2 - ((y - 0.75) / 0.2) ** 2)
    n = 24
    garis = [(0.36, 0.0), (0.375, 0.03), (0.41, 0.3), (0.45, 0.62), (0.5, 1.0), (0.53, 1.04), (0.53, 1.06), (0.485, 1.05), (0.47, 0.9), (0.4, 0.3), (0.35, 0.05)]
    titik = [(r * (1 + penyok(a, y)) * math.cos(a), y, r * (1 + penyok(a, y)) * math.sin(a)) for r, y in garis for a in (math.tau * k / n for k in range(n))]
    muka = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(garis) - 1) for k in range(n)]
    muka += [tuple(range(n))[::-1], tuple((len(garis) - 1) * n + k for k in range(n))]
    kit.mesh("Badan", titik, muka, [(0.5, 0.5, 0.5, 0.0)] * len(titik), seng)
    for y, r in ((0.32, 0.418), (0.74, 0.47)):
        kit.tube("Gelang", [(r * math.cos(math.tau * k / n), y, r * math.sin(math.tau * k / n)) for k in range(n + 1)], 0.014, seng, sides=5, bend=0.01)
    for s in (-1, 1):
        kit.box("Telinga", min(s * 0.47, s * 0.55), 0.82, -0.07, max(s * 0.47, s * 0.55), 1.0, 0.07, seng, 0.012)
    kit.tube("Gagang", [(0.55 * math.cos(b), 0.92 - 0.02 * math.sin(b), 0.6 * math.sin(b)) for b in (math.pi * k / 12 for k in range(13))], 0.016, kawat, sides=6, bend=0.02)
