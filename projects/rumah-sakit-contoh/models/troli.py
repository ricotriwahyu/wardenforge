# Troli obat tiga tingkat: baki enamel gompal, botol, kain kasa, nampan ginjal. Panjangnya di sumbu Z.
import math

from _bantu import bubut, campur, gelombang, halus, roda


def build(kit):
    kit.dust = 0.5
    cat, besi, karet = kit.painted_metal("#8f9a92", 0.95), kit.steel("#74736c"), kit.painted_metal("#171615", 0.15, "#2a2724")
    enamel = kit.painted_metal("#c9c6b4", 0.55, "#2b2521")
    kaca, kertas, kasa = kit.painted("Kaca", 0.12, 0.35, 5, 0.7, 0.05), kit.painted("Etiket", 0.9, 0.6, 6, 1, 0.1), kit.painted("Kasa", 0.95, 0.5, 5, 1, 0.5)
    for x in (-0.95, 0.95):
        for z in (-1.55, 1.55):
            kit.tube("Tiang", [(x, 0.5, z), (x, 3.3, z)], 0.055, cat, sides=8)
            roda(kit, x, z, karet, besi, 0.19, 0.4 + x + z)
    kit.tube("Dorong", [(-0.95, 3.25, 1.55), (-0.95, 3.5, 1.86), (0.95, 3.5, 1.86), (0.95, 3.25, 1.55)], 0.05, cat, sides=10, bend=0.2)
    for y in (0.75, 1.95, 3.15):
        kit.box("Papan", -0.93, y, -1.53, 0.93, y + 0.05, 1.53, cat, 0.02)
        for x in (-0.95, 0.95):
            kit.box("Bibir", x - 0.025, y, -1.53, x + 0.025, y + 0.2, 1.53, cat, 0.015)
        for z in (-1.55, 1.55):
            kit.box("Bibir", -0.93, y, z - 0.025, 0.93, y + 0.2, z + 0.025, cat, 0.015)
    alas = 3.2
    kit.box("Baki", -0.72, alas, -1.3, 0.72, alas + 0.03, 0.1, enamel, 0.01)
    for a in ((-0.75, -1.33, 0.75, -1.27), (-0.75, 0.07, 0.75, 0.13), (-0.75, -1.3, -0.69, 0.1), (0.69, -1.3, 0.75, 0.1)):
        kit.box("TepiBaki", a[0], alas, a[1], a[2], alas + 0.12, a[3], enamel, 0.02)
    botol = [(0.0, 0.0), (0.13, 0.0), (0.14, 0.04), (0.14, 0.42), (0.1, 0.5), (0.055, 0.55), (0.055, 0.66)]
    for i, (x, z, y, s, w) in enumerate((
        (-0.48, -1.0, alas + 0.03, 1.0, (0.13, 0.055, 0.02)), (-0.15, -1.08, alas + 0.03, 0.85, (0.13, 0.055, 0.02)), (0.45, -0.95, alas + 0.03, 1.1, (0.03, 0.09, 0.05)),
        (-0.5, 1.1, 2.0, 1.1, (0.13, 0.055, 0.02)), (-0.18, 1.2, 2.0, 1.0, (0.3, 0.32, 0.29)), (0.2, 1.05, 2.0, 0.9, (0.13, 0.055, 0.02)), (0.5, 1.2, 2.0, 1.15, (0.03, 0.09, 0.05)),
        (-0.5, -0.9, 2.0, 1.2, (0.3, 0.32, 0.29)))):
        bubut(kit, "Botol", x, z, [(r * s, y + h * s) for r, h in botol], kaca, w, 14)
        bubut(kit, "Tutup", x, z, [(0.0, y + 0.64 * s), (0.068 * s, y + 0.64 * s), (0.068 * s, y + 0.76 * s), (0.0, y + 0.76 * s)], karet, n=12)
        bubut(kit, "Etiket", x, z, [(0.1424 * s, y + 0.14 * s), (0.1436 * s, y + 0.15 * s), (0.1436 * s, y + 0.35 * s), (0.1424 * s, y + 0.36 * s)], kertas, (0.42, 0.36, 0.23), 14)

    def ginjal(u, v):  # nampan ginjal: cekung, bibir tebal
        a = math.tau * u
        r = 0.34 * (1 + 0.42 * math.cos(a) ** 2) * (1 - 0.28 * max(0, math.sin(a)))
        q, y = ((v / 0.45) * 0.82, 0.02) if v < 0.45 else (0.82 + 0.18 * halus((v - 0.45) / 0.3), 0.02 + 0.13 * halus((v - 0.45) / 0.3)) if v < 0.75 else (1.0 - 0.95 * halus((v - 0.75) / 0.25), 0.15 - 0.16 * halus((v - 0.75) / 0.25) ** 0.5)
        return (0.05 + r * q * math.cos(a), alas + 0.04 + y, -0.4 + r * q * math.sin(a)), (0.5, 0.5, 0.45)

    kit.sculpt("Ginjal", ginjal, low=(30, 12), high=(120, 60), material=kit.painted("Ginjal", 0.3, 0.4, 5, 1, 0.05))
    kit.tube("Gunting", [(-0.2, alas + 0.09, -0.52), (0.28, alas + 0.13, -0.3)], 0.018, besi, sides=5)
    kit.tube("Gunting", [(-0.2, alas + 0.09, -0.42), (0.28, alas + 0.13, -0.42)], 0.018, besi, sides=5)
    for x, z in ((-0.28, -0.53), (-0.28, -0.41)):
        kit.tube("Cincin", [(x + 0.07 * math.cos(math.tau * k / 12), alas + 0.09, z + 0.055 * math.sin(math.tau * k / 12)) for k in range(13)], 0.014, besi, sides=5, bend=0.01)

    def lipatan(u, v):
        a = math.tau * u
        c, s = math.cos(a), math.sin(a)
        k = 1 / (abs(c) ** 5 + abs(s) ** 5) ** 0.2
        b = math.pi * (v - 0.5)
        x, z = 0.42 * k * c * math.cos(b) ** 0.3, 0.3 * k * s * math.cos(b) ** 0.3
        y = alas + 0.16 + 0.15 * math.sin(b) + 0.02 * gelombang(x * 5, z * 5)
        lapis = 0.5 + 0.5 * math.sin(v * 40)
        return (x - 0.35, y, z + 0.85), campur(campur((0.4, 0.38, 0.31), (0.25, 0.22, 0.16), lapis * 0.5), (0.16, 0.11, 0.05), halus(gelombang(x * 2, z * 2, 3) * 1.5))

    kit.sculpt("Kasa", lipatan, low=(28, 12), high=(160, 120), material=kasa)
    for z in (0.62, 1.0):
        kit.tube("Perban", [(0.35, alas + 0.13, z), (0.72, alas + 0.13, z)], 0.13, kasa, sides=14, color=(0.38, 0.35, 0.27))
    kit.box("Kotak", -0.55, 0.8, -1.2, 0.35, 1.3, -0.3, enamel, 0.04, rotate=(0, 12, 0))
