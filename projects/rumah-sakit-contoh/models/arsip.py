# Lemari arsip empat laci: cat hijau tentara mengelupas, laci kedua macet terbuka penuh map. Muka di -Z.
import random


def build(kit):
    kit.dust = 0.55
    acak = random.Random(7)
    cat, dalam, krom = kit.painted_metal("#4d5a50", 0.95), kit.painted_metal("#262b28", 0.6), kit.steel("#8a8a82")
    kertas = [kit.painted_metal(c, 0.15, "#3a2c1a") for c in ("#a8966a", "#8f7d55", "#b5a880", "#6d5f45")]
    kit.box("Badan", -0.83, 0.12, -0.9, -0.76, 4.5, 1.05, cat, 0.02)
    kit.box("Badan", 0.76, 0.12, -0.9, 0.83, 4.5, 1.05, cat, 0.02)
    kit.box("Atas", -0.85, 4.46, -0.95, 0.85, 4.58, 1.06, cat, 0.03)
    kit.box("Belakang", -0.8, 0.12, 0.98, 0.8, 4.5, 1.05, cat, 0.01)
    kit.box("Alas", -0.8, 0.02, -0.84, 0.8, 0.2, 1.03, dalam, 0.02)
    for i in range(4):
        y = 0.24 + i * 1.06
        maju = 0.85 if i == 2 else 0.05 if i == 0 else 0.0
        z = -0.93 - maju
        kit.box("Muka", -0.74, y, z, 0.74, y + 0.98, z + 0.07, cat, 0.03, rotate=(0, 0, -1.2 if i == 2 else 0))
        kit.box("Bingkai", -0.66, y + 0.08, z - 0.018, 0.66, y + 0.9, z + 0.02, cat, 0.03)
        kit.tube("Gagang", [(-0.24, y + 0.36, z), (-0.24, y + 0.36, z - 0.13), (0.24, y + 0.36, z - 0.13), (0.24, y + 0.36, z)], 0.03, krom, sides=8, bend=0.05)
        kit.box("Plat", -0.26, y + 0.56, z - 0.045, 0.26, y + 0.8, z - 0.01, krom, 0.015)
        kit.box("Label", -0.21, y + 0.6, z - 0.052, 0.21, y + 0.76, z - 0.03, kertas[i % 3], 0.002)
        kit.bolt(0.52, y + 0.74, z - 0.02, "-z", krom, 0.055, 0.03)
        if maju > 0.1:
            kit.box("Sisi", -0.72, y + 0.05, z + 0.05, -0.69, y + 0.66, 0.85, dalam, 0.005)
            kit.box("Sisi", 0.69, y + 0.05, z + 0.05, 0.72, y + 0.66, 0.85, dalam, 0.005)
            kit.box("Dasar", -0.7, y + 0.03, z + 0.05, 0.7, y + 0.07, 0.85, dalam, 0.005)
            for k in range(15):
                t = z + 0.16 + k * 0.1
                kit.box("Map", -0.6 + acak.uniform(-0.05, 0.05), y + 0.08, t, 0.6, y + acak.uniform(0.72, 0.9), t + 0.035, kertas[acak.randrange(4)], 0.004, rotate=(acak.uniform(-9, 9), 0, acak.uniform(-3, 3)))
        else:
            kit.box("Celah", -0.76, y - 0.07, -0.88, 0.76, y + 1.0, -0.84, dalam, 0.005)
    for k in range(5):
        kit.box("Tumpuk", -0.5, 4.58 + k * 0.05, -0.55, 0.3, 4.625 + k * 0.05, 0.5, kertas[k % 4], 0.006, rotate=(0, acak.uniform(-14, 14), 0))
