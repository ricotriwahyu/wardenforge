"""Bagian tubuh yang dipahat: kepala, tangan, dan batang meruncing. Dipanggil lewat kit.head, kit.hand, kit.limb."""
import math
from mathutils import Matrix, Vector, noise

def _g(x, y, cx, cy, rx, ry):
    return math.exp(-(((x - cx) / rx) ** 2) - ((y - cy) / ry) ** 2)
def _s(x, a, b):
    t = max(0.0, min(1.0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
def _mix(a, b, t):
    t = max(0.0, min(1.0, t)); return tuple(p + (q - p) * t for p, q in zip(a, b))

def head(kit, at, size, turn, skin, bruise, gaunt, jaw, grin, lids, gaze, eye, iris, age, seed, teeth, ears):
    R = Matrix.Rotation(math.radians(turn[1]), 3, "Y") @ Matrix.Rotation(math.radians(turn[0]), 3, "X") @ Matrix.Rotation(math.radians(turn[2]), 3, "Z")
    O = Vector(at); off = Vector((seed * 3.7, seed * 1.3, seed * 2.1)); dark = (.008, .006, .007)
    put = lambda x, y, z: tuple(O + R @ (Vector((x, y, z)) * size))
    n = lambda x, y, z, k, o=3: noise.fractal(Vector((x, y, z)) * k + off, 1.0, 2.0, o)
    EX, EY = .128, .02; buka = [.006 + .030 * l if l > .02 else 0 for l in lids]; turun = .17 * jaw
    jatah, kit.detail, kit.face = kit.detail, kit.detail * 2.2, tuple(at)
    bahan = kit.painted("KulitMuka", rough=.5, spots=.3, scale=8, streak=.3, bump=.35, veins=.7)

    def face(u, v):
        t = u - .5; a = -math.pi / 2 + math.tau * (.42 * t + .58 * 4 * t ** 3); w = v - .47
        f = math.pi * (.012 + .976 * max(0, min(1, .47 + .62 * w + .38 * (w ** 3 / (.53 ** 2 if w > 0 else .47 ** 2)))))
        cx, cy, cz = math.sin(f) * math.cos(a), -math.cos(f), math.sin(f) * math.sin(a)
        lonjong = lambda q, p: math.copysign(abs(q) ** p, q); x, y = .325 * lonjong(cx, .9), .465 * lonjong(cy, .94); z = .41 * cz + .05; front = _s(-cz, .05, .45); ax = abs(x); s = 0 if x < 0 else 1
        # Rahang dan pelipis
        x *= 1 - .10 * _s(-y, .02, .22) - .36 * _s(-y, .24, .47) + .05 * _g(0, y, 0, -.27, 1, .07) - .07 * gaunt * _g(0, y, 0, .1, 1, .1) * _s(ax, .2, .3)
        if cz > 0: z *= 1 - .45 * _s(-y, .02, .4)            # tengkuk masuk
        ax = abs(x); m = y + turun * _s(-y, .2, .3)          # koordinat muka sebelum rahang turun
        up = lambda *q: _g(ax, y, *q)
        d = .05 * up(.12, .115, .11, .04) - (.055 + .05 * gaunt) * up(EX, EY, .085, .068)
        d += .05 * up(0, .05, .032, .09) + .085 * up(0, -.055, .034, .06) + .075 * up(0, -.095, .045, .032) + .03 * up(.045, -.105, .022, .022)
        d += .045 * up(.205, -.045, .07, .038) - .085 * gaunt * up(.185, -.19, .06, .085) - .03 * gaunt * up(.27, .1, .05, .09)
        d += .04 * up(0, -.215, .12, .08) + .055 * up(0, -.375, .085, .05)
        d -= .014 * (.4 + age) * math.exp(-((ax - (.062 + .35 * (-.09 - y))) / .012) ** 2) * _s(-y, .09, .13) * _s(y, -.27, -.2)  # garis senyum
        d += age * .006 * math.sin(y * 95 + 5 * n(x, y, 0, 3)) * _s(y, .15, .22) * _s(.27, ax, ax + .08) + .008 * n(x, y, z, 6)
        lub = .018 * up(.024, -.118, .011, .009) * 3
        col = _mix(skin, bruise, .55 * _s(n(x, y, z, 3.5), 0, .5) + .75 * up(EX, EY - .01, .10, .075) + .45 * gaunt * up(.185, -.19, .07, .09)); wet = 0.0
        # Mata: kelopak menutup bola, celahnya berbentuk daun; kerut di bawahnya
        e = buka[s]; dx = (ax - EX) / .062; lengkung = max(0, 1 - dx * dx); atas, bawah = EY + .006 + e * lengkung, EY - .004 - .62 * e * lengkung
        bola = .030 * math.exp(-(((ax - EX) / .066) ** 2 + ((y - EY) / .05) ** 2) ** 2); d += bola * 1.25
        d -= .010 * math.exp(-((y - (EY - .052 + .015 * dx * dx)) / .007) ** 2) * (abs(dx) < 1.3) + .012 * math.exp(-((y - (EY + .05 - .012 * dx * dx)) / .007) ** 2) * (abs(dx) < 1.3)
        masuk = 0.0
        if e and abs(dx) < 1:
            masuk = _s(min(atas - y, y - bawah), -.002, .006); tepi = math.exp(-(min(abs(y - atas), abs(y - bawah)) / .006) ** 2)
            col = _mix(col, (.20, .07, .06), .6 * tepi); d += .008 * tepi; wet = .5 * tepi
        # Mulut: celah yang terbuka mengikuti rahang, sudutnya ditarik `grin`
        lebar = .085 + .075 * grin; my = -.215 + .05 * grin * (ax / .12) ** 2; r = max(0, 1 - (ax / lebar) ** 2) ** .5; t1, t2 = my + .006 * r, my - (.006 + turun * .95) * r
        bibir = (math.exp(-((y - t1 - .014) / .014) ** 2) + math.exp(-((y - t2 + .016) / .016) ** 2)) * _s(lebar * 1.05 - ax, 0, .03); d += .020 * bibir
        col = _mix(col, (.15, .085, .085), .7 * bibir); mulut = _s(min(t1 - y, y - t2), -.003, .007) if ax < lebar else 0
        col = _mix(_mix(_mix(col, dark, mulut), dark, min(1, lub * 24)), dark, masuk); wet = max(wet, .8 * mulut)
        z -= front * (d - lub * .5) ; z += front * (.11 * masuk + .15 * mulut)
        y -= turun * _s(-y, .2, .32) * front * (0 if mulut > .5 else 1) * .55
        return put(x, y, z), (*col, wet)
    kit.sculpt("Muka", face, (58, 48), (420, 360), bahan)

    licin = kit.painted("BolaMata", rough=.18, spots=0, bump=0)
    for s, sisi in enumerate((-1, 1)):
        if not buka[s]: continue
        g1, g2 = math.radians(gaze[0]), math.radians(gaze[1]); arah = Vector((-math.sin(g1) * math.cos(g2), math.sin(g2), -math.cos(g1) * math.cos(g2)))
        c = Vector((sisi * EX, EY, -.236)); sumbu = arah.to_track_quat("Z", "Y").to_matrix()
        def ball(u, v, c=c, sumbu=sumbu):
            f = math.pi * (.004 + .992 * v ** 1.6); p = sumbu @ Vector((math.sin(f) * math.cos(math.tau * u), math.sin(f) * math.sin(math.tau * u), math.cos(f))); q = f / math.pi
            w = _mix(eye, (.20, .07, .05), .55 * _s(q, .2, .5) + .35 * max(0, n(p.x, p.y, p.z, 9)))
            if q < .135: w = _mix(iris, (.05, .05, .05), .8 * _s(q, .10, .135))
            if q < .045: w = dark
            return put(*(c + p * .060)), (*w, 1.0)
        kit.sculpt("BolaMata", ball, (14, 8), (120, 90), licin)
    if teeth and jaw > .12:
        gigi = kit.painted("Gigi", rough=.35, spots=.5, scale=14, bump=.3)
        for baris, (y0, arah, j) in enumerate(((-.204, -1, 7), (-.226 - turun * .9, 1, 6))):
            for k in range(j):
                b = (k - (j - 1) / 2) / (j / 2); x = b * .066; h = (.034 - .010 * abs(b)) * (1 + .25 * n(k, baris, 0, 3)); z = -.325 + .06 * b * b
                if n(k * 1.7, baris * 5, 2, 2) > .42: continue                       # yang tanggal
                def peg(u, v, x=x, z=z, y0=y0, h=h, arah=arah): q = math.tau * u; w = (.0105 - .0015 * v) * (1 if v < .98 else .5); return put(x + w * math.cos(q), y0 + arah * h * v, z + .007 * math.sin(q)), (*_mix((.30, .25, .15), (.10, .07, .04), 1 - v), .6)
                kit.sculpt("Gigi", peg, (6, 3), (24, 16), gigi)
    if ears:
        for sisi in (-1, 1):
            def ear(u, v, sisi=sisi):
                q = math.tau * u; f = math.pi * (.03 + .94 * v); ex, ey, ez = .020 * math.sin(f) * math.cos(q), -.10 * math.cos(f), .058 * math.sin(f) * math.sin(q)
                cek = _g(ey, ez, .01, 0, .055, .03) * (1 if math.cos(q) > 0 else 0); return put(sisi * (.318 + ex + .045 * _s(ez, -.03, .06) - .028 * cek), -.03 + ey * (1 - .2 * (ey < 0)), .06 + ez), (*_mix(skin, bruise, .3 + .7 * cek), 0)
            kit.sculpt("Telinga", ear, (10, 8), (70, 60), bahan)

    kit.detail = jatah


def limb(kit, name, points, radii, material, color, low=(12, 20), high=(80, 150), flat=1.0, rough=.06, seed=1):
    P = [Vector(p) for p in points]; m = len(P) - 1; off = Vector((seed * 2.3, seed, seed * 1.9)); ujung = color if isinstance(color[0], (tuple, list)) else (color, color)
    def di(t):
        t = max(0.0, min(m - 1e-6, t)); i = int(t); f = t - i; a, b = P[i], P[i + 1]; p0, p3 = P[i - 1] if i else a * 2 - b, P[i + 2] if i + 2 <= m else b * 2 - a
        p = .5 * ((2 * a) + (b - p0) * f + (2 * p0 - 5 * a + 4 * b - p3) * f * f + (3 * a - p0 - 3 * b + p3) * f ** 3); return p, radii[i] + (radii[i + 1] - radii[i]) * _s(f, 0, 1)
    tg = lambda t: (di(t + .04)[0] - di(t - .04)[0]).normalized(); acuan = [(tg(0).orthogonal().normalized(), tg(0))]
    for k in range(1, 61): d = tg(m * k / 60); s0, d0 = acuan[-1]; acuan.append(((d0.rotation_difference(d) @ s0).normalized(), d))
    def bentuk(u, v):
        ek = .10; t = m * max(0, min(1, (v - ek) / (1 - 2 * ek))); p, r = di(t); s, d = acuan[round(t / m * 60)]; n = d.cross(s); q = math.tau * u; r0 = r
        if v < ek: k = v / ek * math.pi / 2; p = p - d * r0 * math.cos(k); r *= max(.03, math.sin(k))
        if v > 1 - ek: k = (1 - v) / ek * math.pi / 2; p = p + d * r0 * math.cos(k); r *= max(.03, math.sin(k))
        arah = s * math.cos(q) + n * flat * math.sin(q); x = p + arah * r; g = noise.fractal(x * 3.2 + off, 1.0, 2.0, 3)
        return tuple(x + arah * r * rough * 2 * g), (*_mix(ujung[0], ujung[1], t / m + .35 * g), 0)
    return kit.sculpt(name, bentuk, low, high, material)

def hand(kit, at, along, back, size=1.0, curl=.4, spread=.3, side=1, skin=(.34, .33, .28), tips=(.10, .07, .08), nails=.0, seed=1):
    y = Vector(along).normalized(); z = (Vector(back) - y * Vector(back).dot(y)).normalized(); x = y.cross(z) * side; O = Vector(at); kulit = kit.painted("KulitTangan", rough=.5, spots=.4, scale=7, streak=.3, bump=.4, veins=.9)
    jatah, kit.detail = kit.detail, kit.detail * 1.5
    w = lambda a, b, c: O + (x * a + y * b + z * c) * size
    def telapak(u, v):
        f = math.pi * (.02 + .96 * v); q = math.tau * u; b = -.02 + .20 * (1 - math.cos(f)); lb = (.060 + .055 * _s(b, 0, .26)) * math.sin(f) ** .45; tb = (.052 - .012 * _s(b, .1, .3)) * math.sin(f) ** .5; a, c = lb * math.cos(q), tb * math.sin(q); b += _s(b, .24, .36) * (.022 * math.cos((a + .083) / .0285 * math.pi / 2 * 1.02 + math.pi * 0) - .9 * a * a * 3)
        urat = sum(math.exp(-((a - (-.085 + .057 * k) * (.55 + b * 1.2)) / .010) ** 2) for k in range(4)) * (c > 0) * _s(b, .04, .14); c += .011 * urat - .014 * (c < 0) * math.exp(-(a / .05) ** 2 - ((b - .18) / .08) ** 2)
        g = noise.fractal(Vector((a, b, c)) * 9 + Vector((seed, 0, 0)), 1.0, 2.0, 3); return tuple(w(a, b, c)), (*_mix(skin, tips, .25 + .5 * g + .35 * _s(b, .1, .36)), 0)
    kit.sculpt("Telapak", telapak, (14, 10), (110, 110), kulit)
    for k, (a, panjang, tebal) in enumerate(((.083, .34, .027), (.028, .39, .028), (-.029, .36, .026), (-.080, .28, .023))):
        p = Vector((a, .335 - .02 * abs(k - 1), .0)); titik, jari, sudut = [p - Vector((0, .05, 0))], [tebal * 1.05], 0.0; buka = (1.5 - k) * .16 * spread; c = curl * (1 + .22 * noise.noise(Vector((k * 1.7, seed, .5))))
        for ruas, lengkung in zip((.44, .31, .25), (.55, 1.15, .8)):
            sudut += lengkung * c * 1.35; arah = Vector((math.sin(buka), math.cos(buka) * math.cos(sudut), -math.sin(sudut)))
            titik += [p + arah * panjang * ruas * .5]; jari += [tebal * .80]; p = p + arah * panjang * ruas; titik += [p]; jari += [tebal * (1.08 if ruas > .3 else .62)]
        kit_limb = limb(kit, "Jari", [w(*q) for q in titik], [r * size for r in jari], kulit, (_mix(skin, tips, .35), tips), (7, 11), (48, 110), rough=.05, seed=seed + k)
        if nails: limb(kit, "Kuku", [w(*(p - arah * .03 + Vector((0, 0, .012)))), w(*(p + arah * (.02 + .05 * nails)))], [.017 * size, .006 * size], kulit, (.11, .09, .06), (6, 5), (30, 40), flat=.45, rough=.02)
    jempol = [(.045, .05, -.012), (.110, .13, -.03), (.150 + .03 * spread, .215, -.045), (.150 + .03 * spread - .05 * curl, .31, -.07)]
    limb(kit, "Jempol", [w(*q) for q in jempol], [r * size for r in (.040, .036, .032, .021)], kulit, (_mix(skin, tips, .3), tips), (8, 10), (48, 90), rough=.05, seed=seed + 9)
    kit.detail = jatah
