# Meja periksa kayu: daun meja lecet, dua laci, satu laci miring. Muka (laci) di -Z, 5 x 2,85 x 2,4.


def build(kit):
    kit.dust = 0.55
    daun, sisi, gelap = kit.wood("#5e3d26", "x", 0.95), kit.wood("#4c3120", "y", 0.8), kit.wood("#2c1d13", "x", 0.4)
    kuningan = kit.steel("#7d6a3c", "#3a2a14")
    for i in range(4):
        z = -1.2 + i * 0.6
        kit.box("Daun", -2.5, 2.68, z + 0.008, 2.5, 2.85 - 0.01 * (i % 2), z + 0.592, daun, 0.03)
    kit.box("Lis", -2.42, 2.52, -1.1, 2.42, 2.68, 1.1, gelap, 0.02)
    for x0, x1 in ((-2.4, -0.95), (0.95, 2.4)):
        kit.box("Badan", x0, 0.3, -1.02, x1, 2.52, 1.05, sisi, 0.03)
        kit.box("Alas", x0 - 0.03, 0.12, -1.06, x1 + 0.03, 0.32, 1.08, gelap, 0.03)
        for x in (x0 + 0.12, x1 - 0.12):
            for z in (-0.9, 0.92):
                kit.box("Kaki", x - 0.1, 0, z - 0.1, x + 0.1, 0.14, z + 0.1, gelap, 0.03, taper=0.75)
    for s in (-1, 1):
        for k, (y0, y1) in enumerate(((1.72, 2.44), (1.04, 1.66), (0.38, 0.98))):
            x0, x1 = sorted((s * 1.02, s * 2.33))
            maju = 0.3 if (s, k) == (1, 1) else 0.0
            kit.box("Laci", x0, y0, -1.12 - maju, x1, y1, -1.0 - maju, sisi, 0.035, rotate=(0, 0, 2.5 if maju else 0))
            kit.box("Panel", x0 + 0.12, y0 + 0.1, -1.15 - maju, x1 - 0.12, y1 - 0.1, -1.08 - maju, daun, 0.03, rotate=(0, 0, 2.5 if maju else 0))
            c, y = (x0 + x1) / 2, (y0 + y1) / 2
            kit.tube("Gagang", [(c - 0.2, y + 0.04, -1.14 - maju), (c - 0.2, y - 0.06, -1.25 - maju), (c + 0.2, y - 0.06, -1.25 - maju), (c + 0.2, y + 0.04, -1.14 - maju)], 0.024, kuningan, sides=6, bend=0.06)
            for d in (-0.2, 0.2):
                kit.bolt(c + d, y + 0.05, -1.15 - maju, "-z", kuningan, 0.05, 0.03)
            if maju:
                kit.box("IsiLaci", x0 + 0.06, y0 + 0.06, -1.05 - maju, x1 - 0.06, y1 - 0.1, -0.9, gelap, 0.01)
    kit.box("LaciTengah", -0.92, 2.1, -1.06, 0.92, 2.5, -0.96, sisi, 0.03)
    kit.bolt(0, 2.3, -1.06, "-z", kuningan, 0.07, 0.05)
    kit.box("Belakang", -0.95, 0.9, 0.9, 0.95, 2.52, 0.98, sisi, 0.02)
