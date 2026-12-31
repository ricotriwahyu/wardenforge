"""Trailer tanpa tulisan. blender -b --python film/adegan.py -- <gambar> <folder> [skala] [bingkai,bingkai]

Penjaga menaikkan kursi, ada yang mengintip, lalu ia datang. Dunia, model, dan gerak hantunya milik game; ini film,
bukan rekaman permainan.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dunia as d  # noqa: E402
from dunia import B, R, T  # noqa: E402
from panggung import Panggung, kedip  # noqa: E402
from tokoh import Hantu, Penjaga, derau, halus, lihat, murid, taruh_senter  # noqa: E402

FPS, L = 24, 0.3
PUCAT, DINGIN, HANGAT = (0.66, 0.84, 0.86), (0.5, 0.68, 1.0), (1.0, 0.72, 0.42)
KORIDOR, KELAS4, KELAS6 = (-50, -14, 40, 30), (-40, -27, -11, 6), (10, -27, 40, 6)


def tangan(cf, t, kuat):
    return cf @ T(derau(t * 0.9, 1) * 0.1 * kuat, derau(t * 0.9, 5) * 0.1 * kuat, 0) @ R(derau(t * 1.1, 9) * 0.022 * kuat, derau(t * 1.1, 13) * 0.022 * kuat, derau(t * 0.8, 17) * 0.018 * kuat)


def antara(a, b, u):
    return Vector(a).lerp(Vector(b), u)


# Layar tegak 9:16. Gambar -> (pengali sudut pandang tegak, putar kiri(+)/kanan(-) derajat, putar atas(+) derajat).
TEGAK = {
    "a1": (1.3, 0, 0), "a2": (1.35, 4, 0), "a3": (1.3, -3, 2), "a4": (1.55, -3, 2), "a5": (1.55, 3, 2), "b1": (1.4, 2, 0),
    "b2": (1.35, -3, 0), "b3": (1.35, -2, 0), "b4": (1.35, -3, 0), "c1": (1.4, 2, 0), "c3": (1.35, 0, 0), "c4": (1.5, -8, 0), "d1": (1.8, 0, -3),
    "semua": (1.4, 0, 0), "subuh": (1.35, 0, 0), "kabur": (1.7, 0, 0), "duduk": (1.35, 0, 0), "genset": (1.4, 0, 0),
    "terbakar": (1.3, 0, 0), "joget": (1.5, 0, 0), "denah": (1.9, 0, 0), "dijemput": (1.4, 0, 0), "bel": (1.5, 0, 0),
}
bidik = (1.35, 0.0, 0.0)


class Kamera:
    def __init__(self):
        c = bpy.data.cameras.new("Kamera")
        c.sensor_fit, c.clip_start = "VERTICAL", 0.05
        self.o = bpy.data.objects.new("Kamera", c)
        self.o.rotation_mode = "QUATERNION"
        bpy.context.scene.collection.objects.link(self.o)
        bpy.context.scene.camera = self.o
        self.lalu = None

    def pasang(self, cf, sudut, f):
        lebar, kiri, atas = bidik
        sudut *= lebar
        self.o.matrix_world = B @ cf @ R(math.radians(atas), math.radians(kiri), 0)
        if self.lalu and self.o.rotation_quaternion.dot(self.lalu) < 0:
            self.o.rotation_quaternion.negate()
        self.lalu = self.o.rotation_quaternion.copy()
        self.o.data.angle = math.radians(sudut)
        self.o.keyframe_insert("location", frame=f)
        self.o.keyframe_insert("rotation_quaternion", frame=f)
        self.o.data.keyframe_insert("lens", frame=f)


class Mata:
    """Pandangan penjaga: senternya di kanan bawah, cahayanya tertinggal sedikit."""

    def __init__(self):
        self.senter = d.pasang("senter", Matrix.Identity(4))
        l = bpy.data.lights.new("SenterMata", "SPOT")
        l.energy, l.spot_size, l.spot_blend, l.color = 5200, math.radians(46), 0.5, (1.0, 0.86, 0.64)
        l.shadow_soft_size = 0.05
        self.c = bpy.data.objects.new("SenterMata", l)
        bpy.context.scene.collection.objects.link(self.c)
        self.q, self.naik = None, 0.05

    def pasang(self, cf, dt, f, nyala):
        q = cf.to_quaternion()
        self.q = q if self.q is None else self.q.slerp(q, 1 - math.exp(-dt * 9))
        putar = self.q.to_matrix().to_4x4()
        p = (cf @ Vector((0.5, -0.66, -1.25)))
        taruh_senter(self.senter, self.c, T(p) @ putar @ R(self.naik, 0.06, 0), nyala, f)


def rekam(lama, tiap):
    """tiap(t, dt, f) untuk semua bingkai; animasinya lurus antarbingkai."""
    n = round(lama * FPS)
    s = bpy.context.scene
    s.frame_start, s.frame_end, s.render.fps = 1, n, FPS
    for i in range(n):
        tiap(i / FPS, 1 / FPS, i + 1)


# ── Gambar ────────────────────────────────────────────────────────────────────
def a1():  # menyusuri lorong berkabut
    s = Panggung(KORIDOR, 0.032)
    p, k = Penjaga(), Kamera()
    l = s.lampu_ruang(420, saring=lambda q: abs(q.posisi.z) < 4)
    p.di, p.hadap, p.jalan = Vector((0, L, 0.3)), math.pi / 2, 1.0

    def tiap(t, dt, f):
        p.menuju((-60, L, 0.2), 4.4, dt)
        p.senterKe = p.di + Vector((-11, 1.2 + math.sin(t * 0.9), math.sin(t * 1.3) * 3))
        p.langkah(dt, f)
        mati = 2.6 < t < 2.72 or 2.95 < t < 3.5
        for i, x in enumerate(l):
            kedip(x, f, not (mati or (i == 1 and math.sin(t * 31) > 0.6)))
        cf = lihat(p.di + Vector((6.8 - 0.3 * t, 4.7 - 0.2 * t, 1.75)), p.di + Vector((-7, 3.2, -0.3)))
        k.pasang(tangan(cf, t, 1), 46, f)
        s.hembus(t, f)

    print("lampu", len(l))
    rekam(5.2, tiap)


def a2():  # sorot senter melewati lensa
    s = Panggung(KORIDOR, 0.04)
    p, k = Penjaga(), Kamera()
    s.lampu_ruang(300, saring=lambda q: abs(q.posisi.z) < 4 and q.posisi.x > -20)
    p.di, p.hadap, p.jalan = Vector((-23, L, 0.2)), math.pi / 2, 1.0
    p.cahaya.data.energy = 900

    def tiap(t, dt, f):
        p.menuju((-33.2, L, 0.0), 4.2, dt)
        p.senterKe = antara((-36.5, 0.4, -1.8), (-33.5, 2.4, -9), halus((t - 1.5) / 0.7))
        p.kepala[0] = -0.8 * halus((t - 1.4) / 0.6)
        p.langkah(dt, f)
        k.pasang(tangan(lihat((-35.8, 1.05, 1.6), p.di + Vector((0, 3 + 0.25 * t, 0))), t, 0.7), 44, f)
        s.hembus(t + 5, f)

    rekam(3.2, tiap)


def a3():  # masuk kelas; semua kursi sudah di atas, kecuali dua
    s = Panggung(KELAS4, 0.03, 0.5, loker=False)
    p, k = Penjaga(), Kamera()
    satu, dua = s.dekat(-26.4, -12.7), s.dekat(-20.9, -12.7)
    s.semua_naik("4", (satu, dua))
    s.cahaya((-33.8, 7.4, 0), PUCAT, 260)
    p.di, p.hadap, p.jalan = Vector((-33.5, L, -1.2)), 0.0, 1.0
    jalur = [(-33.2, L, -10.2), (-27.4, L, -10.35)]

    def tiap(t, dt, f):
        if jalur and p.menuju(jalur[0], 4.5, dt):
            jalur.pop(0)
        p.jalan = 1.0 if jalur else max(0.0, p.jalan - dt * 4)
        p.senterKe = p.di + p.arah(math.sin(t * 1.5) * 0.65) * 9 + Vector((0, 1.0, 0))
        p.langkah(dt, f)
        k.pasang(tangan(lihat((-13.6, 5.9 - 0.2 * t, -23.6), (-29 + 0.8 * t, 2.7, -9.5)), t, 0.8), 42, f)
        s.hembus(t + 9, f)

    rekam(4.8, tiap)


def a4():  # mengangkat kursi pertama
    s = Panggung(KELAS4, 0.03, 0.5, loker=False)
    p, k = Penjaga(), Kamera()
    satu, dua = s.dekat(-26.4, -12.7), s.dekat(-20.9, -12.7)
    s.semua_naik("4", (satu, dua))
    s.cahaya((-33.8, 7.4, 0), PUCAT, 160)
    c = s.duduk(satu).translation
    p.di, p.hadap = c + Vector((0, 0, 2.15)), 0.0
    p.senterDi = lihat((-23.2, 2.78, -12.0), (-27.4, 2.9, -11.4))
    p.cahaya.data.energy = 1500

    def tiap(t, dt, f):
        u = max(0.0, min(1.0, (t - 0.8) / 1.7))
        p.angkat = halus(t / 0.6) if t < 2.8 else 1 - halus((t - 2.8) / 0.7)
        p.angkatT = halus(u)
        s.kursi(satu, u, f)
        p.langkah(dt, f)
        k.pasang(tangan(lihat((-24.6 + 0.12 * t, 2.7, -15.9 + 0.1 * t), (-26.7, 2.7 + 0.16 * t, -11.4)), t, 0.6), 40, f)
        s.hembus(t + 14, f)

    rekam(3.8, tiap)


def a5():  # kursi kedua. Di pintu, sesuatu memiringkan kepala
    s = Panggung(KELAS4, 0.034, 0.5, loker=False)
    p, k, h = Penjaga(), Kamera(), Hantu()
    satu, dua = s.dekat(-26.4, -12.7), s.dekat(-20.9, -12.7)
    s.semua_naik("4", (dua,))
    s.cahaya((-37.5, 7.2, 1.5), PUCAT, 420)
    s.cahaya((-33.4, 6.4, -2.0), PUCAT, 45)
    c = s.duduk(dua).translation
    p.di, p.hadap = c + Vector((0, 0, 2.15)), 0.0
    p.senterDi = lihat((-17.7, 2.78, -12.0), (-22, 2.9, -11.2))
    p.cahaya.data.energy = 1300

    def tiap(t, dt, f):
        u = max(0.0, min(1.0, (t - 0.8) / 4.4))
        p.angkat, p.angkatT = halus(t / 0.7), halus(u)
        s.kursi(dua, u, f)
        p.langkah(dt, f)
        m = halus((t - 1.7) / 2.9)
        ke = c - Vector((-33, 0, -3.4))
        h.pasang(f, "diam", t, (-30.7 - 2.5 * m, L, -3.3), math.atan2(-ke.x, -ke.z), 0.30 * m, (0, 0, 0.35 * m))
        fokus = halus((t - 2.2) / 2.6)
        cf = lihat((-18.9, 4.75 - 0.05 * t, -20.6), antara((-23.6, 3.6, -9.5), (-28.2, 4.2, -6.5), fokus))
        k.pasang(tangan(cf, t, 0.45), 44 - 9 * fokus, f)
        s.hembus(t + 18, f)

    rekam(6.4, tiap)


def b1():  # ia merasa
    s = Panggung(KELAS4, 0.034, 0.5, loker=False)
    p, k = Penjaga(), Kamera()
    satu, dua = s.dekat(-26.4, -12.7), s.dekat(-20.9, -12.7)
    s.semua_naik("4")
    s.cahaya((-33.8, 7.4, 0), PUCAT, 260)
    c = s.duduk(dua).translation
    p.di, p.hadap = c + Vector((0, 0, 2.15)), 0.0
    p.senterDi = lihat((-22.4, 2.78, -13.0), (-20.9, 5.0, -10.6))
    p.cahaya.data.energy = 240

    def tiap(t, dt, f):
        p.takut = halus((t - 0.6) / 0.9)
        p.kepala = [1.25 * halus((t - 1.0) / 0.4), 0.04]
        p.langkah(dt, f)
        k.pasang(tangan(lihat((-22.75, 4.85, -12.75 + 0.12 * t), (-20.95, 5.0, -10.45)), t, 0.5), 33, f)
        s.hembus(t + 24, f)

    rekam(2.6, tiap)


def b2():  # pintunya kosong
    s = Panggung(KELAS4, 0.04, 0.5, loker=False)
    k, m = Kamera(), Mata()
    dua = s.dekat(-20.9, -12.7)
    s.semua_naik("4")
    l = s.cahaya((-33.8, 7.4, 0), PUCAT, 300)
    mata = Vector((-20.9, 5.15, -10.55))
    kursi, pintu = lihat(mata, (-21.6, 3.2, -13)), lihat(mata, (-33.4, 4.0, -4.6))

    def tiap(t, dt, f):
        u = halus((t - 0.3) / 0.55)
        q = kursi.to_quaternion().slerp(pintu.to_quaternion(), u).to_matrix().to_4x4()
        cf = tangan(T(mata) @ q @ R(math.sin(t * 1.5) * 0.05, math.sin(t * 1.9) * 0.14 * u, 0), t, 1.5)
        k.pasang(cf, 52, f)
        m.pasang(cf, dt, f, True)
        kedip(l, f, not (1.7 < t < 1.82 or t > 2.6))
        s.hembus(t + 28, f)

    rekam(4.2, tiap)


def b3():  # kursinya sudah turun. Sekejap, ada yang duduk
    s = Panggung(KELAS4, 0.036, 0.5, loker=False)
    k, m = Kamera(), Mata()
    dua = s.dekat(-20.9, -12.7)
    s.semua_naik("4", (dua,))
    mata = Vector((-20.9, 5.15, -10.1))
    pintu, kursi = lihat(mata, (-33.4, 4.0, -4.6)), lihat(mata, (-21.2, 2.95, -12.9))
    anak = murid(s.duduk(dua), mata)

    def tiap(t, dt, f):
        u = halus((t - 0.1) / 0.4)
        q = pintu.to_quaternion().slerp(kursi.to_quaternion(), u).to_matrix().to_4x4()
        mundur = 0.55 * halus((t - 2.0) / 0.25)
        cf = tangan(T(mata) @ q @ T(0, 0, mundur), t, 1.7)
        k.pasang(cf, 50, f)
        gelap = 1.55 < t < 1.85 or 2.62 < t < 2.9 or t > 3.4
        m.pasang(cf, dt, f, not gelap)
        for a in anak:
            kedip(a, f, 1.7 < t < 2.75)
        s.hembus(t + 33, f)

    rekam(3.8, tiap)


def b4():  # tiap kali menyala, ia lebih dekat
    s = Panggung(KELAS4, 0.034, 0.12, loker=False)
    k, m, h = Kamera(), Mata(), Hantu()
    s.semua_naik("4")
    mata = Vector((-20.4, 5.1, -10.35))
    nyala = [(1.0, 1.5, 9.6), (2.3, 2.75, 6.0), (3.55, 4.5, 4.5)]

    def tiap(t, dt, f):
        cf = tangan(lihat(mata, mata + Vector((-8, -0.45, 0))) @ T(0, 0, 0.12 * t), t, 1.8)
        k.pasang(cf, 50, f)
        ke = next((i for i, x in enumerate(nyala) if t < x[1] + 0.35), 2)
        m.naik = (0.08, 0.16, 0.37)[ke]
        m.pasang(cf, dt, f, any(a <= t < b and not (a + 0.1 < t < a + 0.15) for a, b, _ in nyala))
        maju = 0.75 * halus((t - 4.05) / 0.45) if ke == 2 else 0
        h.pasang(f, "diam", t, (mata.x - nyala[ke][2] + maju, L + 0.05 * ke, mata.z + 0.15), -math.pi / 2, 0.05 * ke, (0.06 * ke, 0, 0.22 * ke), {"bahuN": (0.5 * maju, 0, 0), "bahuK": (0.45 * maju, 0, 0)})
        s.hembus(t + 38, f)

    rekam(5.0, tiap)


def c1():  # lari, dan yang merangkak lebih cepat dari orang berlari
    s = Panggung(KORIDOR, 0.03)
    p, k, h = Penjaga(), Kamera(), Hantu()
    l = s.lampu_ruang(520, saring=lambda q: abs(q.posisi.z) < 4)
    belakang = s.cahaya((-36, 6.5, 0.6), PUCAT, 120)
    muka = s.cahaya((-30, 3, -1.5), PUCAT, 85, 0.2)
    muka.data.volume_factor, belakang.data.volume_factor = 0.0, 0.35
    p.di, p.hadap, p.lari, p.takut = Vector((-28, L, 1.3)), -math.pi / 2, 1.0, 1.0
    p.cahaya.data.energy = 700

    def tiap(t, dt, f):
        p.menuju((90, L, 1.3), 11.5, dt)
        p.kepala[0] = 1.3 * halus((t - 1.3) / 0.2) * (1 - halus((t - 2.0) / 0.2))
        p.senterKe = p.di + Vector((5, 0.2, -2.6 + math.sin(t * 9) * 1.2))
        p.langkah(dt, f)
        x = p.di.x - (8.2 - 1.3 * t)
        h.pasang(f, "rangkak", t, (x, L, -2.0 + math.sin(t * 5) * 0.3), -math.pi / 2)
        belakang.location = d.titik((x + 3.2, 5.2, -1.2))
        belakang.keyframe_insert("location", frame=f)
        muka.location = d.titik((x + 3.6, 4.2, -0.2))
        muka.keyframe_insert("location", frame=f)
        for i, q in enumerate(l):
            # Lampu padam satu per satu di belakangnya.
            kedip(q, f, not (q.location.x < x - 1 or 1.45 < t < 1.6))
        k.pasang(tangan(lihat(p.di + Vector((7.4 - 0.3 * t, 3.4, -0.5)), p.di + Vector((-4, 2.3, -1.6))), t, 3), 46, f)
        s.hembus(t + 44, f)

    rekam(3.9, tiap)


def c3():  # dari dalam lemari
    s = Panggung(KELAS6, 0.034)
    k, h = Kamera(), Hantu()
    s.semua_naik("6")
    lampu = s.cahaya((16, 8.2, -13.5), PUCAT, 420, 0.8)
    mata = Vector((20.6, 4.95, -6.98))
    hitam = bpy.data.materials.new("Kisi")
    hitam.use_nodes = True
    hitam.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.012, 0.016, 0.015, 1)
    hitam.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.55
    for i in range(-3, 4):
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object
        o.data.materials.append(hitam)
        besar = abs(i) == 3
        o.matrix_world = d.ke_blender(T(20.6, 4.95 + i * 0.105 + (0.17 if i == 3 else -0.17 if i == -3 else 0), -7.42) @ Matrix.Diagonal((1.3, 0.4 if besar else 0.03, 0.02, 1)))
    for x in (-0.62, 0.62):
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object
        o.data.materials.append(hitam)
        o.matrix_world = d.ke_blender(T(20.6 + x, 4.9, -7.42) @ Matrix.Diagonal((0.5, 2, 0.04, 1)))
    # Lemari yang sebenarnya menghalangi kamera di dalamnya.
    for o in bpy.data.objects:
        if o.name.startswith("lemari"):
            o.hide_render = True
    s.cahaya((19.6, 7.6, -7.9), PUCAT, 42, 0.3)
    s.cahaya((21.3, 5.7, -7.75), (0.8, 0.95, 0.92), 9, 0.15)
    posisi = [Vector((16.6, L, -6.5))]
    hadap = [math.pi]

    def tiap(t, dt, f):
        tuju, laju = (Vector((20.0, L, -13.2)), 2.1) if t < 4.0 else (posisi[0], 0) if t < 5.8 else (Vector((20.5, L, -9.35)), 1.7)
        a = tuju - posisi[0]
        if a.length > 0.05:
            posisi[0] = posisi[0] + a.normalized() * min(a.length, laju * dt)
        ke = Vector((26, 0, -17)) if t < 4.4 else mata
        ingin = math.atan2(-(ke.x - posisi[0].x), -(ke.z - posisi[0].z))
        beda = (ingin - hadap[0] + math.pi) % math.tau - math.pi
        hadap[0] += beda * (1 - math.exp(-dt * 2.4))
        dekat = halus((t - 7.0) / 1.4)
        h.pasang(f, "cari" if a.length > 0.06 else "diam", t, posisi[0] - Vector((0, 0.62 * dekat, 0)), hadap[0], 0.0, (0.1 * dekat, 0, 0.42 * dekat))
        kedip(lampu, f, not (3.0 < t < 3.12 or 8.6 < t < 8.8 or t > 9.1))
        k.pasang(tangan(lihat(mata, mata + Vector((-0.25 + 0.75 * dekat, -0.12, -6))) @ T(0, 0, 0.06 * halus((t - 7.2) / 0.4)), t, 0.5 + 0.5 * halus((t - 5) / 2)), 46, f)
        s.hembus(t + 50, f)

    rekam(9.6, tiap)


def c4():  # terkaman
    s = Panggung(KELAS6, 0.02, 0.05)
    k, h = Kamera(), Hantu(True)
    di = Vector((16.5, 5.4, -14))
    l = s.cahaya((16.9, 4.4, -14.2), (0.95, 0.97, 1.0), 75, 0.1)
    l2 = s.cahaya((14.6, 7.0, -15.0), (1.0, 0.12, 0.09), 110, 0.2)

    def tiap(t, dt, f):
        u = 1 - (1 - min(1, t / 0.24)) ** 3
        maju = 6.4 - 3.5 * u - 0.75 * halus((t - 0.75) / 0.14)
        g = 1 - halus((t - 0.3) / 0.25)
        geleng = (0.05, 0.5 * math.sin(t * 46) * g * u, 0.35 * math.sin(t * 38) * g * u + 0.4 * halus((t - 0.5) / 0.15))
        h.pasang(f, "diam", 1 + t, (di.x, di.y - 5.5, di.z - maju), math.pi, 0, geleng, {"bahuN": (1.55 * u, 0.35, 0), "bahuK": (1.45 * u, -0.35, 0)})
        k.pasang(tangan(lihat(di, di + Vector((0, 0, -5))), t * 5, 2.2 * u), 52, f)
        kedip(l, f, not (0.42 < t < 0.47 or t > 1.1))
        kedip(l2, f, t < 1.1)
        s.hembus(t, f)

    rekam(1.25, tiap)


def d1():  # satu bangku lagi terisi
    s = Panggung(KELAS6, 0.036, 0.3)
    p, k = Penjaga(), Kamera()
    tengah = s.dekat(29.1, -12.7)
    kursi = [i for i in s.bangku if i[0] == "6"]
    s.semua_naik("6", kursi)
    for i in kursi:
        q = s.duduk(i).translation
        if i != tengah and not (q.x < 25 and abs(q.z - s.duduk(tengah).translation.z) < 1):
            murid(s.duduk(i))
    c = s.duduk(tengah)
    p.di, p.hadap, p.duduk = c.translation, math.pi / 2, 1.0
    p.senterDi, p.nyala = T(0, -60, 0), False
    s.cahaya((17.5, 8.8, -15), PUCAT, 760, 1.0)
    s.cahaya((36, 8.4, -20), HANGAT, 120, 0.5)

    def tiap(t, dt, f):
        p.kepala = [0.0, -0.6 + 0.66 * halus((t - 3.7) / 0.3)]
        p.langkah(dt, f)
        k.pasang(tangan(lihat((15.2 + 0.95 * t, 5.3 - 0.14 * t, -12.9), c.translation + Vector((0, 3.35, 0))), t, 0.4), 38, f)
        s.hembus(t + 60, f)

    rekam(5.0, tiap)


GAMBAR = {n: f for n, f in list(globals().items()) if n[:1] in "abcd" and n[1:].isdigit()}


def mutu(skala):
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    r = s.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = 1080, 1920, int(100 * skala)
    e = s.eevee
    e.taa_render_samples = 28
    for k, v in (("use_volumetric_shadows", True), ("volumetric_tile_size", "4"), ("volumetric_samples", 72), ("volumetric_end", 70), ("volumetric_start", 0.2), ("use_shadows", True), ("use_raytracing", True), ("volumetric_shadow_samples", 16), ("shadow_pool_size", "1024")):
        if hasattr(e, k):
            setattr(e, k, v)
    r.use_motion_blur, r.motion_blur_shutter = True, 0.45
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - Medium High Contrast"
    s.view_settings.exposure = 1.75
    r.image_settings.file_format = "JPEG"
    r.image_settings.quality = 95


def jalankan(daftar, a):
    nama, folder = a[0], a[1]
    skala = float(a[2]) if len(a) > 2 else 1.0
    global bidik
    bidik = TEGAK.get(nama, bidik)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    daftar[nama]()
    # Antarbingkai lurus: tiap bingkai sudah dihitung.
    for x in bpy.data.actions:
        for lapis in getattr(x, "layers", []):
            for strip in lapis.strips:
                for wadah in strip.channelbags:
                    for c in wadah.fcurves:
                        for q in c.keyframe_points:
                            q.interpolation = "CONSTANT" if c.data_path in ("hide_render",) else "LINEAR"
    mutu(skala)
    s = bpy.context.scene
    os.makedirs(folder, exist_ok=True)
    if len(a) > 3:
        for f in a[3].split(","):
            f = max(1, min(s.frame_end, int(float(f) * FPS) + 1))
            s.frame_set(f)
            s.render.filepath = os.path.join(folder, f"{nama}_{f:04d}.jpg")
            bpy.ops.render.render(write_still=True)
    else:
        for f in range(s.frame_start, s.frame_end + 1):
            jalur = os.path.join(folder, f"{nama}_{f:04d}.jpg")
            if os.path.exists(jalur):
                continue  # melanjutkan yang terputus
            s.frame_set(f)
            s.render.filepath = jalur
            bpy.ops.render.render(write_still=True)
    print("SELESAI", nama)


if __name__ == "__main__":
    jalankan(GAMBAR, sys.argv[sys.argv.index("--") + 1:])
