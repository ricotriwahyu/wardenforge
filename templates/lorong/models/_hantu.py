"""Hantu wanita: bungkuk, kurus, satu matanya kosong, pipinya sobek, tangannya terlalu panjang.

Enam bagian supaya bisa bergerak sendiri di Roblox: tubuh, muka, rambut, dua lengan, dan muka terkam
(rahangnya copot; hanya keluar saat jumpscare). Semuanya satu ruang koordinat: berdiri di Y=0, menghadap -Z.
"""
import math
import random

from mathutils import Vector, noise

KAIN, KOTOR, TANAH = (0.165, 0.15, 0.118), (0.085, 0.068, 0.045), (0.028, 0.021, 0.016)
KULIT, MEMAR, HIJAU = (0.40, 0.40, 0.355), (0.105, 0.085, 0.115), (0.20, 0.22, 0.165)
DARAH, DARAH_TUA, DAGING = (0.115, 0.004, 0.003), (0.030, 0.002, 0.002), (0.125, 0.018, 0.014)
RAMBUT, HITAM = (0.009, 0.008, 0.009), (0.002, 0.0015, 0.002)
KEPALA = (0.0, 5.72, -0.42)  # condong ke depan karena punggungnya bungkuk


def campur(a, b, t):
    t = max(0.0, min(1.0, t))
    a, b = (*a, 0)[:4], (*b, 0)[:4]
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def basah(c, w=1.0):
    return (*c[:3], w)


def halus(x, a, b):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def antara(daftar, y):
    for (y0, v0), (y1, v1) in zip(daftar, daftar[1:]):
        if y <= y1:
            return v0 + (v1 - v0) * halus(y, y0, y1)
    return daftar[-1][1]


def acak(x, y, z=0.0, skala=1.0, oktaf=3):
    """Derau -1..1 yang sama di setiap pembuatan."""
    return noise.fractal(Vector((x * skala, y * skala, z * skala)), 1.0, 2.0, oktaf)


def lekuk(x, y, cx, cy, rx, ry):
    return max(0.0, 1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)


# ── Tubuh ─────────────────────────────────────────────────────────────────────
def gaun(kit):
    kain = kit.painted("Kain", rough=0.88, spots=0.5, scale=2.6, streak=0.3, bump=0.6)
    lebar = [(0, 0.98), (1.2, 0.80), (2.6, 0.55), (3.4, 0.37), (4.0, 0.47), (4.45, 0.64), (4.72, 0.60), (4.92, 0.30), (5.1, 0.155), (5.45, 0.145)]
    tebal = [(0, 0.92), (1.2, 0.70), (2.6, 0.44), (3.4, 0.25), (4.0, 0.33), (4.45, 0.36), (4.72, 0.32), (4.92, 0.22), (5.1, 0.15), (5.45, 0.14)]
    tengah = [(0, 0.34), (2.0, 0.22), (3.4, 0.16), (4.1, 0.20), (4.55, 0.06), (4.9, -0.12), (5.45, -0.36)]
    puncak = 5.45
    kit.floating = True  # ujungnya compang-camping dan tidak menyentuh lantai

    def robek(a):
        """Ujung gaun: compang-camping, ada sobekan yang naik jauh."""
        x, z = math.cos(a), math.sin(a)
        gigi = abs(acak(x, z, 1, 5.5, 2)) * 0.75 + 0.18 * abs(math.sin(a * 19 + 3 * acak(x, z, 4, 2)))
        return 0.05 + gigi + 1.15 * max(0, acak(x, z, 9, 2.2, 1) - 0.18)

    def bentuk(u, v):
        a = math.tau * u
        ca, sa = math.cos(a), math.sin(a)
        if v < 0.06:  # sisi dalam: gelap, supaya dari bawah tidak bolong
            t = v / 0.06
            y = robek(a) + 0.75 * (1 - t)
            dalam = 0.62 + 0.33 * t
        else:
            t = (v - 0.06) / 0.94
            bawah = robek(a)
            y, dalam = bawah + (puncak - bawah) * t, 1.0
        jatuh = max(0.0, 1 - y / 3.6)
        lipat = 0.5 * math.sin(a * 8 + 1.4 * acak(ca, sa, y * 0.35, 1.5)) + 0.35 * math.sin(a * 15 + y * 0.8) + 0.5 * acak(ca * 2, y * 0.4, sa * 2, 2.2)
        kusut = acak(ca * 1.3, y * 1.6, sa * 1.3, 3.4, 4) * 0.03 * halus(4.9 - y, 0, 0.5)
        tebalLipat = lipat * (0.022 + 0.15 * jatuh) * halus(4.8 - y, 0, 0.6) + kusut
        rx, rz = antara(lebar, y) + tebalLipat, antara(tebal, y) + tebalLipat
        x, z = rx * ca, antara(tengah, y) + rz * sa
        depan = -sa
        dada = halus(y + 0.10 * acak(ca, sa, 2, 6), 4.82, 4.90) if depan > -0.2 else halus(y, 4.86, 4.96)
        if dada > 0:  # kulit di atas kerah: tulang selangka, dada cekung
            for sisi in (-1, 1):
                garis = abs((y - 4.70) - 0.16 * (abs(x) - 0.08))
                z -= 0.045 * (1 - halus(garis, 0.0, 0.055)) * halus(abs(x), 0.05, 0.10) * (1 - halus(abs(x), 0.42, 0.55)) * (depan > 0.2) * 0.5
            z += 0.035 * (depan > 0.2) * (1 - halus(abs(x), 0.05, 0.13)) * (1 - halus(abs(y - 4.72), 0.02, 0.13))
        if y > 4.95:  # urat leher
            urat = 0.022 * abs(math.sin(a * 4 + 0.6))
            x += urat * ca
            z += urat * sa
        if depan < -0.35 and 2.9 < y < 4.9:  # tulang punggung menonjol di balik kain
            ruas = max(0.0, math.sin(y * 17)) * (1 - halus(abs(x), 0.02, 0.10))
            z += 0.055 * ruas
        c = campur(KAIN, KOTOR, 0.35 + 0.65 * halus(3.6 - y + 0.8 * acak(ca, y * 0.5, sa, 1.8), 0, 2.6))
        c = campur(c, TANAH, halus(1.75 - y + 0.9 * acak(ca * 2, y, sa * 2, 1.6), 0, 1.5))
        c = campur(c, campur(KULIT, MEMAR, 0.35 + 0.5 * halus(y, 4.85, 5.2)), dada)
        # Darah: mengalir dari mulut ke dada, meresap ke perut, menetes di lipatan.
        if depan > 0:
            lari = acak(x * 9, y * 0.9, 3, 1, 2)
            jalur = 1 - halus(abs(x + 0.06 * math.sin(y * 2.3)) - 0.10 * lari, 0.05, 0.20 + 0.16 * halus(4.4 - y, 0, 1.4))
            panjang = halus(y, 1.9 + 1.0 * lari, 3.1 + 1.0 * lari)
            c = campur(c, basah(campur(DARAH_TUA, DARAH, 0.35 + 0.5 * lari), 0.8), 0.97 * jalur * panjang)
        rembes = halus(acak(ca * 1.5, y * 0.55, sa * 1.5, 1.4, 4), 0.22, 0.5) * halus(3.9 - y, 0, 0.6)
        c = campur(c, basah(DARAH_TUA, 0.45), 0.85 * rembes)
        if v < 0.06:
            c = HITAM
        return (x * dalam, y, antara(tengah, y) + (z - antara(tengah, y)) * dalam), c

    kit.sculpt("Gaun", bentuk, (84, 40), (300, 180), kain)


def tabung(kit, nama, jalur, jari, warna, bahan, sisi=10, rapat=None, benjol=0.0):
    """Tabung lentur mengikuti `jalur`; `jari` = (samping, depan-belakang). `rapat` memahat kulitnya."""
    jumlah = len(jalur) - 1

    def di(v):
        s = min(v * jumlah, jumlah - 1e-6)
        k, t = int(s), s - int(s)
        p = [jalur[max(0, min(jumlah, k + j))] for j in (-1, 0, 1, 2)]
        pusat = Vector([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)])
        h = t * t * (3 - 2 * t)
        return pusat, [x + (y - x) * h for x, y in zip(jari[k], jari[k + 1])], campur(warna[k], warna[k + 1], t)

    def bentuk(u, v):
        pusat, (rs, rt), c = di(v)
        arah = (di(min(1, v + 0.01))[0] - di(max(0, v - 0.01))[0]).normalized()
        acuan = Vector((1, 0, 0)) if abs(arah.x) < 0.9 else Vector((0, 1, 0))
        t = arah.cross(acuan).normalized()
        s = t.cross(arah)
        a = math.tau * u
        tonjol = 1 + benjol * acak(math.cos(a), math.sin(a), v * 9, 1.3, 3)
        return tuple(pusat + t * math.cos(a) * rt * tonjol + s * math.sin(a) * rs * tonjol), c

    if rapat:
        return kit.sculpt(nama, bentuk, (sisi, jumlah * 2), rapat, bahan)
    baris = jumlah
    cincin = [[bentuk(u / sisi, v / baris)[0] for u in range(sisi)] for v in range(baris + 1)]
    cat = [bentuk(0, v / baris)[1] for v in range(baris + 1) for _ in range(sisi)]
    return kit.loft(nama, cincin, cat, bahan)


def lengan(kit, sisi):
    """sisi = 1 kanan (+X), -1 kiri. Sikunya bengkok, tangannya terkulai sampai ke lutut."""
    kit.floating = True
    kulit = kit.painted("Kulit", rough=0.55, spots=0.45, scale=6, streak=0.45, bump=0.4, veins=0.85)
    kain = kit.painted("Lengan", rough=0.88, spots=0.5, scale=3.0, streak=0.3, bump=0.6)
    x = lambda v: v * sisi

    pusat = [(0, (0.42, 4.52, 0.05)), (0.25, (0.70, 4.38, 0.06)), (0.6, (0.88, 3.85, 0.10)), (1, (0.95, 3.15, 0.06))]
    jari = [(0, 0.12), (0.25, 0.21), (0.6, 0.18), (1, 0.27)]

    def lenganBaju(u, v):
        a = math.tau * u
        ca, sa = math.cos(a), math.sin(a)
        dalam = v > 0.9
        t = min(1, v / 0.9)
        p = [antara([(k, q[m]) for k, q in pusat], t) for m in range(3)]
        lipat = 1 + (0.05 + 0.10 * t) * math.sin(a * 6 + 2 * acak(ca, sa, t, 1.4)) + 0.12 * acak(ca, t * 4, sa, 1.8)
        r = antara(jari, t) * lipat * (1 - 0.55 * max(0, (v - 0.9) / 0.1))
        sobek = (abs(acak(ca, sa, 7, 4, 2)) * 1.1 + 0.4 * max(0, acak(ca, sa, 2, 2, 1))) * halus(t, 0.55, 1)
        y = p[1] - sobek * 0.75 + (0.5 * (v - 0.9) / 0.1 if dalam else 0) + (-0.15 * ca if t < 0.12 else 0)
        c = campur(campur(KAIN, KOTOR, 0.35 + 0.5 * t), TANAH, 0.45 * halus(t + 0.3 * acak(ca, t * 3, sa, 2), 0.55, 1))
        c = campur(c, basah(DARAH_TUA, 0.5), 0.9 * halus(acak(ca, t * 2, sa, 1.6, 3), 0.15, 0.45) * halus(t, 0.3, 0.8))
        return (x(p[0] + ca * r), y, p[2] + sa * r), HITAM if dalam else c

    kit.sculpt("LenganBaju", lenganBaju, (30, 14), (160, 90), kain)

    m1, m2, gelap = campur(KULIT, MEMAR, 0.25), campur(KULIT, MEMAR, 0.6), campur(HIJAU, MEMAR, 0.6)
    jalur = [(x(0.90), 3.75, 0.10), (x(0.96), 3.25, 0.12), (x(0.99), 2.95, 0.10), (x(1.0), 2.45, -0.04), (x(0.99), 1.95, -0.20), (x(0.97), 1.72, -0.27), (x(0.96), 1.52, -0.28), (x(0.955), 1.30, -0.27)]
    tabung(kit, "Lengan", jalur, [(0.085, 0.085), (0.078, 0.075), (0.105, 0.10), (0.075, 0.07), (0.058, 0.05), (0.075, 0.05), (0.135, 0.055), (0.12, 0.042)],
           [KULIT, KULIT, m1, m1, m2, m2, gelap, gelap], kulit, 12, (72, 150), 0.10)
    # Jari berbuku-buku dan bengkok tidak wajar; ujungnya kuku patah berlumur darah.
    ujung = basah(DARAH_TUA, 0.9)
    for k, geser in enumerate((-0.105, -0.037, 0.034, 0.100)):
        panjang = (0.98, 1.16, 1.10, 0.86)[k]
        belok = (0.10, -0.03, 0.05, 0.16)[k]
        ruas = [(-0.06, 0), (0.16, 0.05), (0.33, 0.10), (0.38, 0.10), (0.58, 0.0), (0.64, -0.035), (0.80, -0.16), (0.90, -0.26), (1.0, -0.38)]
        jalur = [(x(0.955 + geser * (1 + 0.7 * t) + belok * t * t), 1.36 - t * panjang * 0.9, -0.27 - 0.01 * k + m * panjang * 0.8) for t, m in ruas]
        besar = [0.036, 0.026, 0.040, 0.036, 0.022, 0.033, 0.021, 0.017, 0.003]
        warna = [gelap, gelap, m2, m2, gelap, m2, campur(MEMAR, HITAM, 0.6), ujung, ujung]
        tabung(kit, f"Jari{k}", jalur, [(b, b) for b in besar], warna, kulit, 7, (28, 60), 0.10)
    jalur = [(x(0.86), 1.52, -0.29), (x(0.75), 1.34, -0.38), (x(0.70), 1.14, -0.46), (x(0.71), 0.96, -0.50), (x(0.75), 0.78, -0.47)]
    tabung(kit, "Jempol", jalur, [(0.045, 0.045), (0.030, 0.030), (0.036, 0.036), (0.020, 0.020), (0.004, 0.004)], [m2, m2, gelap, ujung, ujung], kulit, 7, (28, 50), 0.10)


# ── Muka ──────────────────────────────────────────────────────────────────────
def muka(kit, g=0.0):
    """g = 0 muka sehari-hari, 1 muka terkam: rahangnya copot sampai ke dada."""
    kit.floating = True
    r = random.Random(3)
    kulit = kit.painted("Wajah", rough=0.55, spots=0.30, scale=7, streak=0.7, bump=0.35, veins=1.0)
    licin = kit.painted("Mata", rough=0.30, spots=0.0, scale=5, bump=0.0)
    gigi = kit.painted("Gigi", rough=0.32, spots=0.5, scale=12, streak=0.3, bump=0.3)
    px, py, pz = KEPALA
    mx, my = 0.012, -0.335 - 0.17 * g  # tengah mulut
    mrx, mry = 0.125 + 0.035 * g, 0.105 + 0.285 * g

    def bentuk(u, v):
        a, fi = math.tau * u, math.pi * (0.012 + 0.976 * v)
        x, y, z = 0.365 * math.sin(fi) * math.cos(a), -0.60 * math.cos(fi), 0.45 * math.sin(fi) * math.sin(a)
        if y < 0:  # rahang sempit; saat menerkam seluruh rahangnya turun
            x *= 1 - (0.40 - 0.12 * g) * halus(-y, 0.05, 0.58)
            z *= 1 - 0.16 * halus(-y, 0.2, 0.6)
            y *= 1.12 + 0.50 * g * halus(-y, 0.12, 0.5)
        c = campur(KULIT, HIJAU, 0.55 * halus(acak(x, y, z, 5, 3), -0.1, 0.5))
        c = campur(c, MEMAR, 0.55 * halus(acak(x, y, z + 7, 3.4, 3), 0.05, 0.5))
        dalam = 0.0
        if z < -0.02:
            ax = abs(x)
            kiri = x > 0  # sisi yang tertutup rambut: rongganya kosong
            alis = lekuk(ax, y, 0.15, 0.185 - 0.05 * (1 - halus(ax, 0.02, 0.2)), 0.19, 0.062)
            mata = lekuk(ax, y, 0.148, 0.055, 0.118, 0.098 if kiri else 0.086)
            tulangPipi = lekuk(ax, y, 0.255, -0.075, 0.10, 0.055)
            cekung = lekuk(ax, y, 0.215, -0.265 - 0.06 * g, 0.115, 0.185 + 0.1 * g)
            hidung = lekuk(x, y, 0.004, -0.015, 0.036, 0.135)
            lubang = lekuk(ax, y, 0.024, -0.148, 0.021, 0.034)
            mulut = lekuk(x, y, mx, my, mrx * (1 + 0.10 * math.sin(y * 40)), mry)
            # Pipi sobek: celah dari sudut mulut naik ke tulang pipi, tersisa beberapa urat.
            sx = (ax - mrx * 0.75) / (0.285 - mrx * 0.75)
            sy = my + 0.12 * g + (0.145 + 0.02 * g) * max(0, sx) ** 1.4
            lebarSobek = (0.030 + 0.045 * g) * (1 - 0.75 * max(0, sx)) * (1.15 if kiri else 0.85)
            sobek = max(0.0, 1 - ((y - sy) / lebarSobek) ** 2) if 0 < sx < 1 else 0.0
            urat = halus(math.sin(ax * 95 + 2 * acak(x, y, 0, 9)), 0.45, 0.8)
            sobekDalam = sobek * (1 - 0.8 * urat)
            dalam = 0.20 * math.sqrt(mata) + (0.25 + 0.06 * g) * mulut ** 0.38 + 0.09 * math.sqrt(sobekDalam) + 0.075 * math.sqrt(lubang)
            dalam += 0.075 * cekung - 0.055 * alis - 0.038 * tulangPipi - 0.052 * hidung * (1 - lubang)
            # Kerut: melingkar menjauhi mulut dan mata, kulitnya tertarik.
            jauhMulut = math.hypot((x - mx) / mrx, (y - my) / mry)
            sudut = math.atan2((y - my) / mry, (x - mx) / mrx)
            dalam += 0.0085 * math.sin(sudut * 26 + 3 * acak(x, y, 1, 6)) * halus(jauhMulut, 0.95, 1.1) * (1 - halus(jauhMulut, 1.3, 2.3))
            jauhMata = math.hypot((ax - 0.148) / 0.118, (y - 0.055) / 0.098)
            dalam += 0.006 * math.sin(jauhMata * 27) * halus(jauhMata, 0.95, 1.1) * (1 - halus(jauhMata, 1.3, 1.9))
            dalam += 0.007 * math.sin(y * 85 + 6 * acak(x, y, 0, 3)) * halus(y, 0.20, 0.28) * (1 - halus(ax, 0.12, 0.26))
            c = campur(c, MEMAR, 0.95 * lekuk(ax, y, 0.148, 0.02, 0.225, 0.205) ** 0.7 + 0.6 * cekung)
            c = campur(c, campur(DARAH_TUA, HITAM, 0.4), 1.7 * mata)
            c = campur(c, HITAM, 3 * lubang)
            c = campur(c, basah(DAGING, 0.7), 0.9 * (1 - halus(jauhMulut, 1.02, 1.32)) + 0.95 * halus(sobek, 0.02, 0.4))
            c = campur(c, basah(DARAH_TUA, 0.8), 0.9 * sobekDalam)
            c = campur(c, HITAM, 2.6 * mulut)
            # Darah: dari rongga mata yang kosong, dari mata satunya, dan dari dagu.
            alir = acak(x * 2, y * 0.35, 5, 7, 2)
            for tx, tebal, atas, bawah in ((0.150, 0.050, 0.02, -0.62), (0.105, 0.022, 0.0, -0.40), (0.195, 0.026, 0.0, -0.52), (-0.150, 0.016, -0.01, -0.34), (-0.12, 0.010, 0.0, -0.22)):
                garis = 1 - halus(abs(x - tx - 0.016 * math.sin(y * 17 + tx * 30)) - 0.014 * alir, tebal * 0.45, tebal)
                kuat = garis * halus(y, bawah, bawah + 0.05) * (1 - halus(y, atas, atas + 0.03))
                c = campur(c, basah(campur(DARAH_TUA, DARAH, 0.55), 1.0), 0.97 * kuat)
                dalam -= 0.006 * kuat
            dagu = halus(-(y - my) / mry, 0.55, 1.05) * (1 - halus(ax + 0.05 * alir, 0.07, 0.17))
            c = campur(c, basah(campur(DARAH_TUA, DARAH, 0.5 + 0.4 * alir), 1.0), 0.95 * dagu * (mulut < 0.12))
        dalam += 0.012 * acak(x, y, z, 7, 4)
        return (px + x, py + y, pz + z + dalam), c

    kit.sculpt("Muka", bentuk, (72, 60), (300, 270), kulit)

    # Mata yang tersisa: keruh, berurat merah, pupilnya setitik, setengah tenggelam di rongganya.
    ex, ey, ez, er = px - 0.146, py + 0.052, pz - 0.262, 0.070

    def bola(u, v):
        a, fi = math.tau * u, math.pi * (0.02 + 0.96 * v)
        # Kutubnya menghadap depan supaya iris bulat sempurna.
        n = Vector((math.sin(fi) * math.cos(a), math.sin(fi) * math.sin(a), -math.cos(fi)))
        jauh = math.acos(max(-1, min(1, -n.z)))
        c = campur((0.36, 0.31, 0.22), (0.20, 0.02, 0.012), 0.9 * halus(abs(math.sin(a * 7 + 3 * acak(n.x, n.y, 0, 5))), 0.80, 1) * halus(jauh, 0.45, 0.8) + halus(jauh, 0.75, 1.15))
        c = campur(c, (0.05, 0.05, 0.045), 1 - halus(jauh, 0.40, 0.46))
        c = campur(c, (0.27, 0.29, 0.27), 1 - halus(jauh, 0.33, 0.39))
        c = campur(c, HITAM, 1 - halus(jauh, 0.21, 0.25))
        return (ex + n.x * er, ey + n.y * er, ez + n.z * er), basah(c)

    kit.sculpt("BolaMata", bola, (18, 12), (120, 90), licin)
    # Kelopak atas yang turun, supaya tatapannya bukan melotot tapi mengincar.
    cincin, cat = [], []
    for k in range(9):
        a = math.pi * (0.04 + 0.92 * k / 8)
        cincin.append([(ex - 0.082 * math.cos(a), ey + 0.030 + 0.030 * math.sin(a) + 0.022 * math.sin(b), ez - 0.055 * math.sin(a) - 0.018 + 0.020 * math.cos(b)) for b in (math.tau * i / 8 for i in range(8))])
        cat += [campur(MEMAR, HITAM, 0.35)] * 8
    kit.loft("Kelopak", cincin, cat, kulit)

    # Gigi jarum, tidak rata, ada yang patah; gusinya berdarah.
    for atas in (True, False):
        jumlah = 13
        for k in range(jumlah):
            t = (k - (jumlah - 1) / 2) / ((jumlah - 1) / 2)
            if r.random() < 0.10:
                continue
            lengkung = math.sqrt(max(0.03, 1 - (0.90 * t) ** 2))
            tinggi = r.uniform(0.045, 0.085) * (1 + 0.75 * g) * (1.35 if abs(abs(t) - 0.55) < 0.15 else 1)
            x0 = px + mx + mrx * 0.90 * t + r.uniform(-0.006, 0.006)
            y0 = py + my + (1 if atas else -1) * mry * lengkung * 0.99
            y1 = y0 + (-tinggi if atas else tinggi)
            z0 = pz - 0.385 + 0.10 * t * t + (0.02 if atas else 0.045 + 0.05 * g)
            cat = [basah(DARAH_TUA), basah(campur((0.22, 0.17, 0.09), DARAH, 0.45)), basah((0.30, 0.25, 0.15)), basah((0.26, 0.21, 0.12))]
            miring = r.uniform(-0.022, 0.022)
            tabung(kit, "Gigi", [(x0, y0 - (y1 - y0) * 0.35, z0 + 0.02), (x0, y0, z0), (x0 + miring * 0.5, (y0 + y1) / 2, z0 - 0.012), (x0 + miring, y1, z0 - 0.004)],
                   [(0.013, 0.013), (0.0125, 0.012), (0.009, 0.009), (0.0015, 0.0015)], cat, gigi, 5)
    if g > 0.5:  # benang liur dan darah di antara rahang
        for k in range(4):
            x0 = px + mx + (-0.085, -0.03, 0.045, 0.09)[k]
            jalur = [(x0, py + my + mry * 0.8, pz - 0.36), (x0 + 0.012, py + my + 0.05, pz - 0.35), (x0 - 0.008, py + my - mry * 0.75, pz - 0.33)]
            tabung(kit, "Liur", jalur, [(0.008, 0.008), (0.0025, 0.0025), (0.009, 0.009)], [basah(DARAH_TUA), basah(DARAH), basah(DARAH_TUA)], licin, 5)


# ── Rambut ────────────────────────────────────────────────────────────────────
def rambut(kit):
    kit.floating = True
    r = random.Random(11)
    bahan = kit.painted("Rambut", rough=0.50, spots=0.3, scale=22, streak=0.04, bump=1.0)
    px, py, pz = KEPALA
    nu, nv, cincin, warna = 40, 20, [], []
    for v in range(nv + 1):
        fi = math.pi * (0.02 + 0.96 * v / nv)
        satu = []
        for u in range(nu):
            a = math.tau * u / nu
            y = -math.cos(fi)
            depan = halus(-math.sin(a) * math.sin(fi), 0.30, 0.60) * (1 - halus(y + 0.05 * math.sin(a * 13), 0.66, 0.84))
            besar = 1.09 + 0.025 * math.sin(a * 23) + 0.02 * math.sin(a * 9 + y * 4) - 0.72 * max(depan, halus(-y, 0.15, 0.45))
            satu.append((px + 0.375 * besar * math.sin(fi) * math.cos(a), py + 0.605 * besar * y + 0.01, pz + 0.02 + 0.46 * besar * math.sin(fi) * math.sin(a)))
            warna.append(RAMBUT)
        cincin.append(satu)
    kit.loft("Tudung", cincin, warna, bahan)

    jumlah, langkah = 205, 13
    for k in range(jumlah):
        a = math.tau * (k + r.uniform(-0.6, 0.6)) / jumlah
        cosa, sina = math.cos(a), math.sin(a)
        depan = -sina
        tirai = depan > 0.62
        # Satu sisi muka terbuka, sisi lain (rongga kosong) mengintip dari sela rambut.
        if tirai and (-0.62 < cosa < 0.06 or r.random() < 0.40):
            continue
        liar = r.random() < 0.16
        panjang = r.uniform(1.5, 3.1) if not tirai else r.uniform(0.9, 2.4)
        gelombang, fasa = r.uniform(0.02, 0.06) * (1.6 if liar else 1), r.uniform(0, 6.28)
        lebar = r.uniform(0.009, 0.020) if tirai or liar else r.uniform(0.020, 0.048)
        jauh = 1.0 + (r.uniform(0.05, 0.28) if liar else r.uniform(-0.02, 0.05))
        cincin = []
        for s in range(langkah + 1):
            t = s / langkah
            if t < 0.25:
                fi = 0.10 + (t / 0.25) * 1.44
                x, y, z = 0.415 * math.sin(fi) * cosa, 0.668 * math.cos(fi), 0.515 * math.sin(fi) * sina
            else:
                q = (t - 0.25) / 0.75
                y = 0.09 - q * panjang
                luar = 1.0 + 0.60 * halus(-y, 0.55, 1.15) * abs(cosa) ** 1.5 + 0.10 * q
                # Punggungnya bungkuk: rambut belakang jatuh mengikuti punggung, yang depan menggantung lurus.
                belakang = halus(sina, 0.0, 0.6) * (0.62 * halus(-y, 0.25, 1.3))
                x, z = 0.415 * luar * cosa, 0.515 * (1 + 0.10 * q) * sina + belakang
            goyang = gelombang * (math.sin(t * 8 + fasa) + 0.3 * math.sin(t * 15 + fasa * 2)) * halus(t, 0.15, 0.5)
            x, z = x * (1 + (jauh - 1) * halus(t, 0.1, 0.6)) - goyang * sina, z * (1 + (jauh - 1) * halus(t, 0.1, 0.6)) + goyang * cosa
            tipis = 1 - 0.80 * halus(t, 0.5, 1.0)
            rl, rt = lebar * tipis, 0.022 * tipis + 0.003
            p = (px + x, py + y, pz + z)
            # Penampang segitiga, punggungnya keluar: berkilat seperti helai basah, bukan pita.
            cincin.append([(p[0] - sina * rl, p[1], p[2] + cosa * rl), (p[0] + cosa * rt, p[1], p[2] + sina * rt), (p[0] + sina * rl, p[1], p[2] - cosa * rl)])
        terang = r.uniform(0.6, 2.0)
        kit.loft("Helai", cincin, [basah(tuple(c * terang for c in RAMBUT), 0.15)] * (len(cincin) * 3), bahan)
