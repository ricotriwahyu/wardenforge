# Radio transistor tua: badan kayu lapis, kisi pengeras suara, jendela gelombang, dua kenop, antena bengkok.
import math


def build(kit):
    kit.dust = 0.45
    badan = kit.painted_metal("#4a2417", 0.45, "#7a5a3a")
    muka = kit.painted_metal("#1d1a17", 0.3, "#3c352c")
    gading = kit.painted_metal("#a08f66", 0.3, "#4a3a22")
    logam = kit.steel("#8d8a82")
    kit.box("Badan", -0.95, 0.06, -0.27, 0.95, 1.08, 0.27, badan, 0.07)
    kit.box("Muka", -0.87, 0.14, -0.3, 0.87, 1.0, -0.2, muka, 0.03)
    for i in range(9):  # kisi
        y = 0.23 + i * 0.081
        kit.box("Kisi", -0.8, y, -0.335, 0.12, y + 0.034, -0.27, gading, 0.008)
    kit.box("Jendela", 0.22, 0.66, -0.33, 0.8, 0.92, -0.27, gading, 0.02)
    for i in range(7):  # garis gelombang
        x = 0.29 + i * 0.07
        kit.box("Garis", x, 0.72, -0.342, x + 0.012, 0.86 if i % 3 == 0 else 0.8, -0.32, muka, 0.002)
    kit.box("Jarum", 0.545, 0.69, -0.35, 0.565, 0.9, -0.325, kit.painted_metal("#a02a1c", 0.2), 0.003)
    for x in (0.36, 0.67):
        kit.tube("Kenop", [(x, 0.38, -0.27), (x, 0.38, -0.42)], 0.105, gading, sides=16)
        kit.box("Tanda", x - 0.012, 0.4, -0.435, x + 0.012, 0.48, -0.41, muka, 0.003)
    for x in (-0.75, 0.75):
        for z in (-0.17, 0.17):
            kit.box("Kaki", x - 0.08, 0.0, z - 0.05, x + 0.08, 0.09, z + 0.05, muka, 0.015)
    # Gagangnya rebah ke belakang.
    kit.tube("Gagang", [(-0.72, 1.02, 0.1), (-0.72, 1.24, 0.16), (0.5, 1.24, 0.16), (0.5, 1.02, 0.1)], 0.035, logam, sides=8)
    kit.tube("Antena", [(0.8, 1.02, 0.14), (0.86, 1.55, 0.17), (1.12, 1.98, 0.12)], 0.018, logam, sides=8)
