# Tiang infus: kaki bintang beroda, tiang krom berkarat, kantong kempis dengan sisa cairan, selang menjuntai.
import math

from _bantu import bubut, campur, gelombang, halus, roda


def build(kit):
    kit.dust = 0.4
    krom, karet = kit.steel("#8a8a86", "#5a2e18"), kit.painted_metal("#171615", 0.15, "#2a2724")
    plastik, kertas = kit.painted("Plastik", 0.18, 0.4, 4, 0.7, 0.25), kit.painted("Etiket", 0.9, 0.6, 6, 1, 0.1)
    for k in range(5):
        a = math.tau * k / 5 + 0.2
        x, z = 0.8 * math.cos(a), 0.8 * math.sin(a)
        kit.tube("Kaki", [(0, 0.66, 0), (x * 0.6, 0.56, z * 0.6), (x, 0.44, z)], 0.045, krom, sides=8, bend=0.1)
        roda(kit, x, z, karet, krom, 0.13, a + 1.1)
    kit.tube("Tiang", [(0, 0.5, 0), (0, 3.4, 0)], 0.055, krom, sides=10)
    kit.tube("TiangAtas", [(0, 3.3, 0), (0, 6.0, 0)], 0.036, krom, sides=8)
    kit.tube("Kunci", [(0, 3.28, 0), (0, 3.52, 0)], 0.09, karet, sides=12)
    kit.tube("Putaran", [(0.05, 3.4, 0), (0.24, 3.4, 0)], 0.045, karet, sides=8)
    for s in (-1, 1):
        kit.tube("Kait", [(0, 5.95, 0), (s * 0.5, 5.95, 0), (s * 0.62, 5.8, 0), (s * 0.7, 5.98, 0)], 0.026, krom, sides=6, bend=0.1)

    def kantong(u, v):
        a = math.tau * u
        c, s = math.cos(a), math.sin(a)
        k = 1 / (abs(c) ** 3 + abs(s) ** 3) ** (1 / 3)
        lebar = 0.33 * min(1.0, (math.sin(math.pi * min(1, v * 1.02 + 0.02)) * 2.6 + 0.05)) if 0 < v < 1 else 0.0
        isi = 0.14 * math.exp(-((v - 0.24) / 0.2) ** 2) + 0.045
        x, z, y = lebar * k * c, isi * k * s * (lebar / 0.33), 4.5 + 1.18 * v
        z += 0.02 * gelombang(x * 7, v * 4) * (lebar / 0.33)
        cair = halus((0.3 - v) / 0.03)
        return (x - 0.62, y, z), campur((0.46, 0.47, 0.41), (0.2, 0.15, 0.05), 0.85 * cair)

    kit.sculpt("Kantong", kantong, low=(24, 18), high=(180, 180), material=plastik)
    kit.box("EtiketKantong", -0.8, 4.98, -0.13, -0.44, 5.32, -0.1, kertas, 0.005)
    kit.tube("Gantung", [(-0.62, 5.64, 0), (-0.62, 5.82, 0)], 0.02, krom, sides=5)
    bubut(kit, "Tetes", -0.62, 0, [(0.0, 4.14), (0.05, 4.14), (0.065, 4.2), (0.065, 4.42), (0.03, 4.52), (0.0, 4.52)], plastik, (0.4, 0.4, 0.34), 10)
    kit.tube("Selang", [(-0.62, 4.15, 0), (-0.64, 3.2, 0.05), (-0.5, 2.1, 0.12), (-0.16, 1.5, 0.1), (-0.1, 2.3, 0.1), (-0.14, 2.75, 0.02), (-0.3, 1.9, -0.1), (-0.42, 1.25, -0.16)], 0.022, plastik, sides=6, bend=0.3, color=(0.4, 0.4, 0.33))
