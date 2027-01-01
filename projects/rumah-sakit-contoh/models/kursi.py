# Kursi SD: dudukan papan di atas rangka pipa besi. Batas luarnya sama dengan kursi part di school_desk.
def build(kit):
    kit.dust = 0.55
    kayu = [kit.wood(c, "x", 0.85) for c in ("#6a4630", "#61412d", "#6e4a33", "#644430", "#5c3d2a")]
    besi = kit.painted_metal("#39423f", 0.75)
    baut = kit.steel()
    for i, (z0, z1, y) in enumerate(((0.95, 1.36, 0.0), (1.39, 1.81, -0.012), (1.84, 2.25, 0.0))):
        kit.box("Dudukan", -0.75, 1.45 + y, z0, 0.75, 1.57 + y, z1, kayu[i], 0.028)
    for i, (y0, y1) in enumerate(((2.42, 2.7), (2.76, 3.05))):
        kit.box("Sandaran", -0.64, y0, 2.05, 0.64, y1, 2.13, kayu[3 + i], 0.025, rotate=(-3, 0, 0))
    for x in (-0.62, 0.62):
        # Satu pipa: kaki belakang menerus jadi tiang sandaran.
        kit.tube("Tiang", [(x, 0.02, 2.24), (x, 1.3, 2.12), (x, 1.75, 2.12), (x, 3.08, 2.2)], 0.055, besi)
        kit.tube("KakiDepan", [(x, 0.02, 0.98), (x, 1.38, 1.06), (x, 1.4, 2.12)], 0.055, besi, bend=0.14)
        kit.tube("Palang", [(x, 0.5, 1.01), (x, 0.5, 2.19)], 0.035, besi)
        for z in (0.98, 2.24):
            kit.box("Tapak", x - 0.075, 0, z - 0.075, x + 0.075, 0.1, z + 0.075, baut, 0.02)
        for z in (1.16, 1.6, 2.02):
            kit.bolt(x * 0.92, 1.565 - (0.012 if z == 1.6 else 0), z, "y", baut, 0.035, 0.02)
        for y in (2.56, 2.9):
            kit.bolt(x * 0.92, y, 2.055, "-z", baut, 0.035, 0.03)
    kit.tube("PalangDepan", [(-0.62, 0.5, 1.6), (0.62, 0.5, 1.6)], 0.035, besi)
    kit.tube("PalangAtas", [(-0.62, 1.38, 1.1), (0.62, 1.38, 1.1)], 0.045, besi)
