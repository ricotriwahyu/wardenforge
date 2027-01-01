# Jam dinding sekolah/rumah sakit: bingkai kayu bundar, muka menguning, kaca retak, berhenti di 03:33. Muka -Z, garis tengah 2.
import math

from _bantu import campur, gelombang, halus, lingkar


def build(kit):
    kit.floating = True
    kit.dust = 0.3
    kayu, muka, hitam = kit.wood("#3a2416", "x", 0.8), kit.painted("Muka", 0.7, 0.5, 4, 1, 0.1), kit.painted_metal("#0e0d0c", 0.15, "#2a2622")
    retak = kit.painted_metal("#d9d9d2", 0.05, "#8a8a84")
    kit.tube("Bingkai", lingkar((0, 1, -0.14), 0.92, "z", 40), 0.11, kayu, sides=12, bend=0.02)
    kit.tube("Lis", lingkar((0, 1, -0.2), 0.81, "z", 40), 0.025, kit.steel("#7d6a3c", "#3a2a14"), sides=6, bend=0.01)

    def piring(u, v):
        a, r = math.tau * u, max(0.004, 0.88 * (1 - v))
        x, y = r * math.cos(a), r * math.sin(a)
        w = campur((0.47, 0.42, 0.28), (0.22, 0.15, 0.07), halus(gelombang(x * 2, y * 2, 2) * 1.3 - 0.1) * 0.7 + 0.3 * halus((r - 0.6) / 0.28))
        return (x, 1 + y, -0.13 if v > 0.02 else -0.02), w

    kit.sculpt("Piring", piring, low=(36, 5), high=(260, 120), material=muka)
    for i in range(60):
        a = math.tau * i / 60
        p, q = (0.66, 0.77) if i % 5 == 0 else (0.72, 0.77)
        kit.tube("Garis", [(p * math.sin(a), 1 + p * math.cos(a), -0.137), (q * math.sin(a), 1 + q * math.cos(a), -0.137)], 0.011 if i % 5 == 0 else 0.005, hitam, sides=4)
    for i in range(1, 13):
        a = math.tau * i / 12
        # Muka menghadap -Z: kanan pemirsa = -X.
        kit.text("Angka", str(i), -0.54 * math.sin(a), 1 + 0.54 * math.cos(a), -0.135, 0.17, hitam, 0.012, bold=0.03)
    for jam, r, tebal in (((3 + 33 / 60) / 12, 0.4, 0.024), (33 / 60, 0.62, 0.017)):
        a = math.tau * jam
        kit.tube("Jarum", [(0.1 * math.sin(a), 1 - 0.1 * math.cos(a), -0.165), (-r * math.sin(a), 1 + r * math.cos(a), -0.165)], tebal, hitam, sides=6)
    kit.tube("Poros", [(0, 1, -0.12), (0, 1, -0.2)], 0.045, hitam, sides=12)
    for p in (((-0.3, 1.25), (-0.12, 1.45), (0.02, 1.78)), ((-0.3, 1.25), (-0.55, 1.2), (-0.74, 1.28)), ((-0.3, 1.25), (-0.2, 1.02), (-0.28, 0.7), (-0.2, 0.3)), ((-0.3, 1.25), (-0.46, 1.5), (-0.5, 1.64))):
        kit.tube("Retak", [(x, y, -0.205) for x, y in p], 0.0055, retak, sides=4, bend=0.01)
