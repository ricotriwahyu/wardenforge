# Ranjang rumah sakit tua: rangka pipa bercat gading yang berkarat, kasur melorot, selimut wol terlipat, bantal kempis. Kepala di +Z.
import math

from _bantu import campur, gelombang, halus, kain, roda


def build(kit):
    kit.dust = 0.5
    cat, besi, karet = kit.painted_metal("#b9b59f", 0.9), kit.steel("#6d6a62"), kit.painted_metal("#171615", 0.15, "#2a2724")
    seprai, wol = kit.painted("Seprai", 0.95, 0.6, 2.2, 0.8, 0.45), kit.painted("Wol", 0.98, 0.5, 9, 1.0, 0.8)
    for z, h in ((3.28, 4.0), (-3.28, 3.0)):
        kit.tube("Ujung", [(-1.28, 0.55, z), (-1.28, h, z), (1.28, h, z), (1.28, 0.55, z)], 0.075, cat, sides=12, bend=0.45)
        kit.tube("Palang", [(-1.28, 1.72, z), (1.28, 1.72, z)], 0.05, cat)
        kit.tube("Palang", [(-1.28, h - 0.42, z), (1.28, h - 0.42, z)], 0.04, cat)
        for i in range(6):
            x = -0.9 + 0.36 * i
            kit.tube("Jeruji", [(x, 1.72, z), (x, h - 0.42, z)], 0.03, cat, sides=6)
        for x in (-1.28, 1.28):
            roda(kit, x, z, karet, besi, 0.2, 0.5 if x > 0 else 1.9)
            kit.tube("Cincin", [(x, 1.66, z), (x, 1.8, z)], 0.105, cat, sides=10)
    for x in (-1.28, 1.28):
        kit.box("Rel", x - 0.045, 1.52, -3.24, x + 0.045, 1.74, 3.24, cat, 0.02)
        for z in (-2.4, -0.8, 0.8, 2.4):
            kit.bolt(x + (0.05 if x > 0 else -0.05), 1.63, z, "x" if x > 0 else "-x", besi, 0.05, 0.035)
    for i in range(9):
        kit.box("Bilah", -1.24, 1.56, -2.95 + i * 0.72, 1.24, 1.61, -2.8 + i * 0.72, besi, 0.01)
    # Pagar samping yang satu turun, yang satu masih berdiri.
    kit.tube("Pagar", [(1.4, 1.7, -0.2), (1.4, 2.75, -0.2), (1.4, 2.75, 2.5), (1.4, 1.7, 2.5)], 0.04, cat, sides=8, bend=0.25)
    for z in (0.47, 1.15, 1.83):
        kit.tube("Pagar", [(1.4, 1.7, z), (1.4, 2.75, z)], 0.025, cat, sides=6)
    kit.tube("Engkol", [(0.3, 1.45, -3.1), (0.3, 1.45, -3.55), (0.3, 1.1, -3.55), (0.3, 1.1, -3.72)], 0.03, besi, sides=6, bend=0.05)

    def kasur(u, v):
        a = math.tau * u
        c, s = math.cos(a), math.sin(a)
        k = 1 / (abs(c) ** 6 + abs(s) ** 6) ** (1 / 6)
        e, tanda = min(1.0, min(v, 1 - v) * 7.5), -1 if v < 0.5 else 1  # empat cincin pertama membulatkan ujungnya
        z = tanda * (3.14 - 0.14 * (1 - math.cos(e * math.pi / 2))) if e < 1 else (v - 0.5) / (0.5 - 1 / 7.5) * 3.0
        ujung = math.sin(e * math.pi / 2)
        x = 1.19 * k * c * (0.9 + 0.1 * ujung)
        turun = 0.13 * math.exp(-((z - 0.5) / 1.4) ** 2) * max(0, 1 - (x / 1.1) ** 2) * (s > 0)
        y = 1.86 + 0.26 * k * s * (0.6 + 0.4 * ujung) - turun + 0.014 * gelombang(x * 2, z * 1.3)
        noda = halus((gelombang(x * 0.9 + 2, z * 0.7, 1.2) - 0.1) * 1.8) * (0.35 + 0.65 * (s > 0))
        garis = 0.14 * (math.sin(x * 26) > 0.55)
        return (x, y, z), campur(campur((0.36, 0.34, 0.28), (0.17, 0.19, 0.22), garis), (0.15, 0.11, 0.06), 0.75 * noda)

    kit.sculpt("Kasur", kasur, low=(32, 30), high=(260, 420), material=seprai)

    def bantal(u, v):
        a, b = math.tau * u, math.pi * (v - 0.5)
        c, s = math.cos(a), math.sin(a)
        k = 1 / (abs(c) ** 3.2 + abs(s) ** 3.2) ** (1 / 3.2)
        x, z = 0.86 * k * c * math.cos(b) ** 0.55, 0.44 * k * s * math.cos(b) ** 0.55
        penyok = 0.1 * math.exp(-(x / 0.35) ** 2 - (z / 0.24) ** 2) * (b > 0)
        y = 2.28 + 0.17 * math.sin(b) * (1 - 0.35 * (x / 0.86) ** 4) - penyok + 0.018 * gelombang(x * 4, z * 5, 2)
        return (x + 0.1, y, z + 2.48 + 0.1 * x), campur((0.42, 0.4, 0.33), (0.2, 0.15, 0.08), halus((gelombang(x * 1.6, z * 2, 4) + 0.25) * 1.1) * 0.8)

    kit.sculpt("Bantal", bantal, low=(32, 14), high=(220, 120), material=seprai)

    # Selimut wol kusut: menggantung lebih panjang di kanan, ujungnya tersibak.
    jalur = [(-1.5, 1.22), (-1.47, 1.7), (-1.36, 2.1), (-1.1, 2.19), (-0.4, 2.13), (0.4, 2.12), (1.1, 2.19), (1.36, 2.08), (1.47, 1.6), (1.54, 0.78)]

    def garis(p):
        q = p * (len(jalur) - 1)
        i = min(int(q), len(jalur) - 2)
        t = halus(q - i) * 0.5 + (q - i) * 0.5
        a, b = jalur[i], jalur[i + 1]
        titik = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        arah = max(-1.0, min(1.0, titik[0] / 1.3)) ** 3
        return titik, (arah, math.sqrt(max(0.0, 1 - arah * arah)))

    def warna(p, v):
        dasar = campur((0.20, 0.085, 0.07), (0.11, 0.05, 0.045), halus(gelombang(p * 5, v * 4, 3) + 0.4))
        if 0.8 < v < 0.9 or 0.07 < v < 0.13:
            dasar = campur(dasar, (0.36, 0.33, 0.26), 0.8)
        return campur(dasar, (0.06, 0.05, 0.04), 0.7 * halus(gelombang(p * 3 + 1, v * 3, 7) * 1.6 - 0.5))

    kain(kit, "Selimut", garis, -3.05, 0.95, wol, warna, tebal=0.06, lipat=0.055, robek=0.5, low=(48, 30), high=(420, 300), s=1.3)
