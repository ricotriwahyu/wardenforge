# Lemari arsip besi: pintu berpanel, kisi udara, engsel, dan satu pintu yang tidak menutup rapat.
def build(kit):
    kit.dust = 0.7
    badan = kit.painted_metal("#56625b", 0.85)
    pintu = [kit.painted_metal("#5b685f", 0.9), kit.painted_metal("#525f58", 0.8)]
    logam = kit.steel()
    gelap = kit.painted_metal("#1c2120", 0.3)
    kit.box("Badan", -1.8, 0.18, -1.55, 1.8, 6.92, 0, badan, 0.04)
    kit.box("Tutup", -1.85, 6.88, -1.62, 1.85, 7.0, 0, badan, 0.03)
    kit.box("Rongga", -1.68, 0.36, -1.57, 1.68, 6.76, -1.5, gelap, 0.01)
    for x in (-1.72, 1.5):
        for z in (-1.5, -0.24):
            kit.box("Kaki", x, 0, z, x + 0.22, 0.22, z + 0.2, badan, 0.02, taper=0.8)
    for side, (x0, x1, z, turn) in enumerate(((-1.7, -0.02, -1.63, 0), (0.02, 1.7, -1.68, 3.2))):
        m = pintu[side]
        kit.box("Pintu", x0, 0.32, z - 0.03, x1, 6.8, z + 0.05, m, 0.025, rotate=(0, turn, 0))
        depth = z - 0.05 if side == 0 else z - 0.055
        # Bingkai timbul: dua panel di tiap pintu.
        for y0, y1 in ((0.55, 3.25), (3.75, 6.55)):
            for a, b, c, d in ((x0 + 0.16, y0, x1 - 0.16, y0 + 0.07), (x0 + 0.16, y1 - 0.07, x1 - 0.16, y1),
                               (x0 + 0.16, y0, x0 + 0.23, y1), (x1 - 0.23, y0, x1 - 0.16, y1)):
                kit.box("Bingkai", a, b, depth, c, d, depth + 0.1, m, 0.018, rotate=(0, 0, 0))
        for i in range(5):
            y = 5.75 + i * 0.13
            kit.box("Kisi", x0 + 0.45, y, depth - 0.005, x1 - 0.45, y + 0.055, depth + 0.1, gelap, 0.01, rotate=(18, 0, 0))
        hinge = x0 if side == 0 else x1
        for y in (1.1, 3.5, 5.9):
            kit.tube("Engsel", [(hinge, y - 0.16, -1.66), (hinge, y + 0.16, -1.66)], 0.04, logam)
        inner = x1 - 0.12 if side == 0 else x0 + 0.12
        kit.tube("Gagang", [(inner, 3.3, depth + 0.02), (inner, 3.3, depth - 0.1), (inner, 3.85, depth - 0.1), (inner, 3.85, depth + 0.02)], 0.03, logam, bend=0.05)
        kit.box("LubangKunci", inner - 0.06, 3.05, depth, inner + 0.06, 3.2, depth + 0.08, logam, 0.012)
    kit.box("PelatNama", -1.12, 4.9, -1.7, -0.6, 5.15, -1.62, logam, 0.012)
