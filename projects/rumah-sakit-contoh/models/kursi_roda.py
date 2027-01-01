# Kursi roda tua: dudukan kulit sintetis melorot dan sobek, roda jari-jari berkarat, tumpuan kaki. Menghadap -Z.
import math

from _bantu import campur, gelombang, halus, kain, lingkar, roda


def build(kit):
    kit.dust = 0.5
    krom, karet, kulit = kit.steel("#8a8a86", "#5a2e18"), kit.painted_metal("#151413", 0.2, "#2b2826"), kit.painted("Kulit", 0.6, 0.45, 5, 0.9, 0.35)
    lengan = kit.painted_metal("#1b1a19", 0.5, "#6b6250")
    for s in (-1, 1):
        x = s * 1.16
        p = (x, 1.18, 0.55)
        kit.tube("Ban", lingkar(p, 1.1, n=36), 0.075, karet, sides=10, bend=0.02)
        kit.tube("Velg", lingkar(p, 0.99, n=36), 0.035, krom, sides=6, bend=0.02)
        kit.tube("Dorong", lingkar((x + s * 0.17, 1.18, 0.55), 0.92, n=32), 0.028, krom, sides=6, bend=0.02)
        for k in range(12):
            a = math.tau * k / 12 + 0.1
            if s > 0 and k == 4:
                continue  # satu jari-jari hilang
            kit.tube("Jari", [(x + s * 0.05, 1.18 + 0.1 * math.sin(a + 0.6), 0.55 + 0.1 * math.cos(a + 0.6)), (x, 1.18 + 0.98 * math.sin(a), 0.55 + 0.98 * math.cos(a))], 0.011, krom, sides=4)
        for k in range(4):
            a = math.tau * k / 4 + 0.4
            kit.tube("Pegas", [(x, 1.18 + 0.97 * math.sin(a), 0.55 + 0.97 * math.cos(a)), (x + s * 0.17, 1.18 + 0.92 * math.sin(a), 0.55 + 0.92 * math.cos(a))], 0.014, krom, sides=4)
        kit.tube("As", [(x - s * 0.22, 1.18, 0.55), (x + s * 0.09, 1.18, 0.55)], 0.11, krom, sides=14)
        y = s * 0.92
        kit.tube("Rangka", [(y, 0.62, -1.0), (y, 1.72, -1.0), (y, 1.72, 0.98), (y, 0.62, 0.98)], 0.045, krom, sides=8, bend=0.18)
        kit.tube("Rangka", [(y, 0.72, -1.0), (y, 0.72, 0.98)], 0.04, krom, sides=8)
        kit.tube("Tiang", [(y, 1.7, 0.92), (y, 3.5, 1.06), (y, 3.62, 1.5)], 0.045, krom, sides=8, bend=0.16)
        kit.tube("Genggam", [(y, 3.6, 1.34), (y, 3.64, 1.66)], 0.07, karet, sides=10)
        kit.tube("Lengan", [(y, 1.72, -0.72), (y, 2.5, -0.72), (y, 2.5, 0.94)], 0.035, krom, sides=8, bend=0.2)
        kit.box("Tumpu", y - 0.13, 2.5, -0.66, y + 0.13, 2.62, 0.5, lengan, 0.05)
        kit.tube("Kaki", [(y, 1.5, -1.0), (y * 0.93, 0.62, -1.62), (y * 0.93, 0.34, -1.72)], 0.035, krom, sides=8, bend=0.15)
        kit.box("Injak", min(y * 0.95, y * 0.14), 0.3, -2.02, max(y * 0.95, y * 0.14), 0.36, -1.5, lengan, 0.025, rotate=(8 if s > 0 else -6, 0, 0))
        roda(kit, y, -1.0, karet, krom, 0.27, 0.5 * s)
    for a, b in ((-0.92, 0.92), (0.92, -0.92)):
        kit.tube("Silang", [(a, 0.74, 0.1 + 0.05 * a), (b, 1.68, 0.1 + 0.05 * a)], 0.035, krom, sides=6)

    def warna(p, v):
        dasar = campur((0.055, 0.09, 0.085), (0.03, 0.045, 0.045), halus(gelombang(p * 4, v * 4) + 0.5))
        sobek = halus((0.05 - abs(p - 0.42 - 0.05 * math.sin(v * 9))) / 0.02) * (0.25 < v < 0.72)
        return campur(dasar, (0.45, 0.38, 0.22), 0.9 * sobek)

    def duduk(p):
        x = -0.9 + 1.8 * p
        return (x, 1.74 - 0.14 * (1 - (x / 0.9) ** 2)), (0.0, 1.0)

    kain(kit, "Duduk", duduk, -1.02, 0.9, kulit, warna, tebal=0.07, lipat=0.02, low=(28, 14), high=(260, 260))

    def sandar(u, v):
        luar = u < 0.5
        p = u * 2 if luar else 2 - u * 2
        x, y = -0.9 + 1.8 * p, 2.0 + 1.42 * v
        z = 0.95 + 0.08 * (y - 1.7) + 0.15 * (1 - (x / 0.9) ** 2) + 0.015 * gelombang(p * 3, v * 3, 5)
        tepi = min(1, v / 0.03 + 0.06, (1 - v) / 0.03 + 0.06, p / 0.02 + 0.06, (1 - p) / 0.02 + 0.06)
        return (x, y, z - (0.07 * tepi if luar else 0)), warna(p, v * 0.7)

    kit.sculpt("Sandar", sandar, low=(28, 12), high=(260, 200), material=kulit, cloth=True)
