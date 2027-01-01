# Tirai jendela 5 x 5,2: dua lembar kain berlipat di batang kuningan, yang kanan sobek dan lepas dari dua cincin. Punggung di +Z.
import math

from _bantu import campur, gelombang, halus, lingkar


def build(kit):
    kit.floating = True
    kit.dust = 0.4
    batang, kain = kit.steel("#7d6a3c", "#3a2a14"), kit.painted("Kain", 0.97, 0.6, 3.2, 0.35, 0.55)
    kit.tube("Batang", [(-2.5, 4.98, -0.2), (2.5, 4.98, -0.2)], 0.055, batang, sides=10)
    for s in (-1, 1):
        kit.tube("Bola", [(s * 2.46, 4.98, -0.2), (s * 2.62, 4.98, -0.2)], 0.1, batang, sides=12)
        kit.tube("Siku", [(s * 2.2, 4.98, -0.2), (s * 2.2, 4.92, -0.02)], 0.035, batang, sides=6)

    def lembar(x0, x1, lipat, lepas, seed):
        def bentuk(u, v):
            depan = u < 0.5
            p = u * 2 if depan else 2 - u * 2
            y = 4.9 - 4.75 * v
            rapat = 1 - 0.16 * math.sin(math.pi * min(1, v * 1.1)) * (1 if seed == 1 else 0.6)
            tengah = x0 if seed == 1 else x1
            x = tengah + (x0 + (x1 - x0) * p - tengah) * rapat
            f = math.sin(p * math.tau * lipat + 0.5 * math.sin(v * 3 + seed))
            z = -0.2 + 0.1 * f * (0.6 + 0.4 * v) + 0.03 * gelombang(p * 4, v * 3, seed)
            turun = 0.0
            if lepas:  # pojok atasnya terkulai
                turun = 0.75 * halus((p - 0.62) / 0.38) * (1 - v) ** 1.2
                z -= 0.12 * halus((p - 0.6) / 0.4) * (1 - v)
            gerigi = halus((v - 0.86) / 0.14) * (0.45 * (0.5 + 0.5 * gelombang(p * 5, 1, seed * 3)) + 0.16 * (0.5 + 0.5 * math.sin(p * 47 + seed)))
            tebal = 0.035 * min(1, v / 0.02 + 0.06, (1 - v) / 0.02 + 0.06, p / 0.01 + 0.03, (1 - p) / 0.01 + 0.03)
            w = campur((0.105, 0.135, 0.10), (0.20, 0.215, 0.16), halus(0.5 + 0.5 * f))
            air = halus((v - 0.62 + 0.14 * gelombang(p * 3, 0, seed + 4)) / 0.2)
            w = campur(w, (0.05, 0.045, 0.03), 0.75 * air)
            if abs(((p * 9) % 1) - 0.5) < 0.1:
                w = campur(w, (0.24, 0.22, 0.15), 0.4)
            return (x, y - turun + gerigi, z - (tebal if depan else 0)), w

        kit.sculpt("Lembar", bentuk, low=(76, 16), high=(560, 300), material=kain, cloth=True)
        for k in range(7):
            p = (k + 0.5) / 7
            if lepas and p > 0.65:
                continue
            x = x0 + (x1 - x0) * p
            kit.tube("Cincin", lingkar((x, 4.98, -0.2), 0.1, "x", 12), 0.014, batang, sides=5, bend=0.01)

    lembar(-2.4, -0.75, 5, False, 1)
    lembar(0.85, 2.4, 5, True, 2)
