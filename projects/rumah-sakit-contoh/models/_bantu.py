"""Bentuk bersama untuk perabot rumah sakit: bubutan, roda, kain tebal."""
import math


def halus(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def campur(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def gelombang(x, y, s=0.0):
    return (math.sin(x * 3.1 + y * 1.7 + s) + 0.6 * math.sin(x * 6.7 - y * 4.3 + s * 2.1) + 0.35 * math.sin(x * 13.0 + y * 11.0 + s * 3.7)) / 1.95


def bubut(kit, nama, x, z, garis, bahan, warna=(0.5, 0.5, 0.5), n=16):
    """Benda putar: garis = [(jari, y)] dari bawah ke atas. `warna` satu, atau fungsi(y)."""
    cincin = [[(x + r * math.cos(math.tau * k / n), y, z + r * math.sin(math.tau * k / n)) for k in range(n)] for r, y in garis]
    kit.loft(nama, cincin, [warna(y) if callable(warna) else warna for _, y in garis], bahan)


def lingkar(pusat, r, sumbu="x", n=24):
    x, y, z = pusat
    sudut = [math.tau * k / n for k in range(n)] + [math.tau * 1.003]  # ujungnya saling masuk; kalau berimpit, tutupnya menyatu dan meshnya bocor
    t = [(r * math.cos(a), r * math.sin(a)) for a in sudut]
    return [(x, y + b, z + a) if sumbu == "x" else (x + a, y + b, z) if sumbu == "z" else (x + a, y, z + b) for a, b in t]


def roda(kit, x, z, karet, besi, r=0.2, arah=0.0):
    """Roda kecil berputar di garpunya; puncak garpunya di y = 2r + 0.16."""
    c, s = math.cos(arah), math.sin(arah)
    for d, rr, m in ((0.055, r, karet), (0.07, r * 0.45, besi)):
        kit.tube("Roda", [(x - d * c, r, z - d * s), (x + d * c, r, z + d * s)], rr, m, sides=16)
    for d in (-0.085, 0.085):
        kit.tube("Garpu", [(x + d * c, r, z + d * s), (x + d * c, 2 * r + 0.06, z + d * s), (x, 2 * r + 0.16, z)], 0.02, besi, sides=6, bend=0.05)


def kain(kit, nama, garis, dari, ke, bahan, warna, tebal=0.045, low=(40, 26), high=(300, 260), lipat=0.03, robek=0.0, s=0.0):
    """Kain tebal: `garis(u)` = (titik (a, b), arah luar) di penampang, dibentang dari z `dari` ke `ke`. warna(u, v) -> rgb."""

    def bentuk(u, v):
        luar = u < 0.5
        p = u * 2 if luar else 2 - u * 2
        (a, b), (na, nb) = garis(p)
        ujung = min(1.0, v / 0.02 + 0.05, (1 - v) / 0.02 + 0.05, p / 0.012 + 0.05, (1 - p) / 0.012 + 0.05)
        d = lipat * gelombang(p * 3.0, v * 2.4, s) + (tebal if luar else 0.0) * max(0.0, ujung)
        panjang = ke - dari
        z = dari + panjang * v - (robek * (0.5 + 0.5 * gelombang(p * 9, 0, s + 2)) * (1 if panjang > 0 else -1) * halus((v - 0.8) / 0.2))
        return (a + na * d, b + nb * d, z), warna(p, v)

    return kit.sculpt(nama, bentuk, low=low, high=high, material=bahan, cloth=True)
