# Sepasang sepatu sekolah kecil, menghadap -Z. Yang kiri talinya lepas.
import math


def build(kit):
    kit.dust = 0.75
    kulit = kit.painted("Sepatu", rough=0.6, spots=0.5, scale=8, bump=0.5)
    sol = kit.painted("Sol", rough=0.9, spots=0.4, scale=9, bump=0.4)
    tali = kit.painted("Tali", rough=0.9, spots=0.4, scale=12, bump=0.4)
    for s, putar, geser in ((-1, 0.1, 0.0), (1, -0.22, 0.12)):
        c, d = math.cos(putar), math.sin(putar)

        def pindah(x, y, z, s=s, c=c, d=d, geser=geser):
            return (s * 0.24 + x * c - z * d, y, geser + x * d + z * c)

        def tapak(z):
            return 0.165 - 0.035 * math.cos((z + 0.05) * 6.5) if abs(z) < 0.42 else 0.12

        def alas(u, v):
            a, z = math.tau * u, -0.5 + 1.0 * v
            w = tapak(z) * math.sin(math.pi * min(1, v * 0.96 + 0.02)) ** 0.3 + 0.015
            return pindah(w * math.cos(a), 0.045 + 0.045 * math.sin(a), z), (0.14, 0.13, 0.11, 0.0)

        def atas(u, v):
            a, z = math.tau * u, -0.47 + 0.93 * v
            w = tapak(z) * math.sin(math.pi * min(1, v * 0.95 + 0.03)) ** 0.35
            t = 0.17 + 0.15 * max(0.0, min(1.0, (v - 0.32) * 2.6)) - 0.05 * max(0.0, 0.25 - v)
            if v > 0.9:
                t *= math.sqrt(max(0.0, 1 - ((v - 0.9) / 0.1) ** 2 * 0.75))  # tumitnya membulat
            y = 0.08 + t * max(0.0, math.sin(a)) ** 0.7
            warna = (0.022, 0.02, 0.019, 0.05)
            # Lubang kaki: gelap dan masuk ke dalam.
            if 0.48 < v < 0.88 and math.sin(a) > 0.6:
                y -= 0.17 * min(1.0, (math.sin(a) - 0.6) * 6)
                warna = (0.004, 0.004, 0.004, 0.0)
            return pindah(w * math.cos(a), y, z), warna

        kit.sculpt("Sol", alas, low=(14, 12), high=(90, 70), material=sol)
        kit.sculpt("Atas", atas, low=(18, 16), high=(180, 150), material=kulit)
        for i in range(3):
            z = -0.2 + i * 0.085
            y = 0.275 + i * 0.03
            kit.tube("Tali", [pindah(-0.075, y - 0.015, z), pindah(0, y + 0.012, z - 0.01), pindah(0.075, y - 0.015, z)], 0.013, tali, sides=4, bend=0.03, color="#8d877a")
        if s < 0:
            kit.tube("TaliLepas", [pindah(0.07, 0.3, -0.05), pindah(0.17, 0.2, -0.12), pindah(0.24, 0.02, -0.2), pindah(0.36, 0.015, -0.14)], 0.013, tali, sides=4, bend=0.05, color="#8d877a")
