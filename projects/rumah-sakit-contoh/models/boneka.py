# Boneka kain duduk: kepala miring, satu mata kancing menggantung, rambut benang, baju lusuh. Menghadap -Z, tinggi 1,35.
import math
import random

from _bantu import campur, gelombang, halus


def build(kit):
    kit.dust = 0.3
    acak = random.Random(4)
    kulit, baju, benang = kit.painted("KainKulit", 0.95, 0.55, 7, 1, 0.7), kit.painted("KainBaju", 0.95, 0.5, 8, 1, 0.8), kit.painted("Benang", 0.95, 0.3, 14, 0.4, 0.8)
    kancing = kit.painted_metal("#0d0c0c", 0.2, "#2c2a28")
    warnaKulit, kotor = (0.4, 0.29, 0.19), (0.1, 0.07, 0.045)

    def kepala(u, v):
        a, b = math.tau * u, math.pi * (v - 0.5)
        x, y, z = math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)
        r = 0.27 * (1 + 0.03 * gelombang(x * 3, y * 3))
        px, py, pz = r * x * 1.04, r * y, r * z * 0.92
        m = 0.16
        px, py = px * math.cos(m) - py * math.sin(m), px * math.sin(m) + py * math.cos(m)
        w = campur(warnaKulit, kotor, 0.75 * halus(gelombang(x * 2, y * 2 + z, 3) * 1.5))
        if z < 0:
            jahit = abs(y + 0.36 + 0.28 * x * x - 0.05) < 0.035 and abs(x) < 0.5
            tegak = -0.5 < y < -0.18 and abs(x) < 0.5 and abs((x * 11) % 1 - 0.5) < 0.1
            pipi = math.exp(-((abs(x) - 0.52) / 0.15) ** 2 - ((y + 0.12) / 0.14) ** 2)
            w = campur(w, (0.3, 0.09, 0.07), 0.6 * pipi)
            if jahit or tegak:
                w = (0.03, 0.02, 0.02)
        return (px - 0.03, py + 1.02, pz - 0.02), w

    kit.sculpt("Kepala", kepala, low=(28, 18), high=(320, 240), material=kulit)
    kit.tube("Mata", [(0.07, 1.085, -0.24), (0.075, 1.085, -0.285)], 0.055, kancing, sides=14)
    kit.tube("Mata", [(-0.15, 0.96, -0.25), (-0.16, 0.95, -0.29)], 0.055, kancing, sides=14)
    kit.tube("BenangMata", [(-0.14, 1.06, -0.235), (-0.155, 0.99, -0.275)], 0.006, benang, sides=4, color=(0.03, 0.02, 0.02))

    def badan(u, v):
        a = math.tau * u
        r = 0.17 + 0.2 * (1 - v) ** 1.4 + 0.022 * math.sin(a * 9) * (1 - v)
        if v < 0.04:
            r *= v / 0.04
        if v > 0.96:
            r *= max(0, (1 - v) / 0.04)
        w = campur((0.16, 0.05, 0.055), (0.09, 0.03, 0.035), halus(gelombang(u * 9, v * 4) + 0.4))
        if ((u * 14) % 1 - 0.5) ** 2 + ((v * 5) % 1 - 0.5) ** 2 < 0.045:
            w = (0.38, 0.34, 0.27)
        return (r * math.cos(a), 0.02 + 0.76 * v, r * math.sin(a) * 0.85), campur(w, kotor, 0.7 * halus(gelombang(u * 5, v * 3, 6) * 1.4))

    kit.sculpt("Baju", badan, low=(30, 12), high=(300, 200), material=baju)
    for s in (-1, 1):
        kit.limb("Lengan", [(s * 0.15, 0.7, 0), (s * 0.3, 0.5, -0.06), (s * 0.34, 0.27, -0.14)], [0.065, 0.06, 0.075], kulit, (warnaKulit, (0.25, 0.18, 0.11)), low=(10, 10), high=(60, 80), seed=3 + s)
        kit.limb("Kaki", [(s * 0.12, 0.1, -0.15), (s * 0.17, 0.11, -0.45), (s * 0.24, 0.1, -0.72)], [0.085, 0.08, 0.075], kulit, (warnaKulit, (0.25, 0.18, 0.11)), low=(10, 10), high=(60, 80), seed=6 + s)
        kit.limb("Sepatu", [(s * 0.24, 0.09, -0.72), (s * 0.26, 0.2, -0.8)], [0.095, 0.075], baju, (0.035, 0.03, 0.03), low=(10, 8), high=(40, 40), seed=9 + s)
    for k in range(46):
        a = acak.uniform(-0.15, math.pi + 0.15)
        b = acak.uniform(0.5, 1.45)
        x, y, z = 0.285 * math.cos(a) * math.cos(b), 0.28 * math.sin(b), 0.26 * math.sin(a) * math.cos(b)
        p = acak.uniform(0.35, 0.62)
        t = 1.3 + 0.25 * math.cos(b)
        kit.tube("Rambut", [(x * 0.3 - 0.05, 1.3, z * 0.3), (x - 0.05, 1.03 + y * 0.85, z), (x * t - 0.04, 1.03 + y - p * 0.5, z * t + 0.02), (x * t * acak.uniform(0.9, 1.15), 1.03 + y - p, z * t + 0.03)], 0.017, benang, sides=5, bend=0.12, color=(0.1 + acak.random() * 0.05, 0.045, 0.02))
    for s in (-1, 1):
        for k in range(4):
            kit.tube("Poni", [(-0.04, 1.3, -0.02), (-0.04 + s * (0.05 + k * 0.045), 1.24 - k * 0.01, -0.2), (-0.05 + s * (0.09 + k * 0.055), 1.13 - k * 0.03, -0.245 + k * 0.03)], 0.016, benang, sides=5, bend=0.08, color=(0.11, 0.05, 0.022))
