"""Sepuluh ending, satu gambar masing-masing. blender -b --python film/ending.py -- <id> <folder> [skala] [detik,detik]

Tulisannya ditempel sesudahnya oleh judul.py, jadi ganti bahasa tidak perlu render ulang.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import adegan as a  # noqa: E402
import dunia as d  # noqa: E402
from adegan import DINGIN, FPS, HANGAT, KELAS4, KELAS6, KORIDOR, PUCAT, Kamera, L, Mata, antara, rekam, tangan  # noqa: E402
from dunia import B, R, T  # noqa: E402
from panggung import Panggung, kedip  # noqa: E402
from tokoh import Hantu, Penjaga, derau, halus, lihat, murid  # noqa: E402

LAMA = 4.2
FONT = r"C:\Users\<nama>\AppData\Local\Roblox\Versions\<versi>\content\fonts"  # ganti: folder huruf Roblox Studio di komputermu


def geser(dari, ke, lihat_ke, sudut, kuat=0.5, s=None, k=None, tiap=None, mulai=0.0):
    k = k or Kamera()

    def langkah(t, dt, f):
        u = t / LAMA
        k.pasang(tangan(lihat(antara(dari, ke, u), lihat_ke(t) if callable(lihat_ke) else lihat_ke), t, kuat), sudut, f)
        s.hembus(t + mulai, f)
        if tiap:
            tiap(t, dt, f)

    rekam(LAMA, langkah)


def berdiri(cf):
    return [d.pasang("murid_badan", cf), d.pasang("murid_kepala", cf @ T(0, 3.05, 0))]


def langit(warna, kuat):
    n = bpy.context.scene.world.node_tree.nodes["Background"]
    n.inputs[0].default_value, n.inputs[1].default_value = (*warna, 1), kuat


def matahari(arah, warna, kuat):
    o = bpy.data.objects["Bulan"]
    o.data.color, o.data.energy, o.data.angle = warna, kuat, 0.03
    o.matrix_world = B @ lihat(arah, (0, 0, 0))


def semua():  # kursi terakhir naik tanpa ada yang mengangkat
    s = Panggung(KELAS6, 0.016, 0.4)
    i = s.dekat(29.1, -12.7)
    s.semua_naik("6", (i,))
    langit((0.5, 0.36, 0.2), 0.07)
    matahari((40, 26, -70), (1.0, 0.68, 0.36), 5.5)
    c = s.duduk(i).translation
    s.cahaya((c.x + 1, 6.8, c.z - 2), HANGAT, 160, 0.8)
    geser((21.5, 3.1, -9.9), (22.3, 3.5, -10.1), lambda t: c + Vector((-0.6, 2.2 + 1.4 * halus((t - 0.9) / 2.4), 0)), 42, 0.4, s, tiap=lambda t, dt, f: s.kursi(i, max(0, min(1, (t - 0.8) / 2.6)), f))


def subuh():  # dari luar: masih ada yang menunggu di jendela
    s = Panggung((12, -50, 42, 6), 0.02, 0.45)
    h = Hantu()
    langit((0.10, 0.15, 0.25), 0.16)
    s.cahaya((29.8, 7.6, -20.5), HANGAT, 420, 0.5)
    s.cahaya((30.4, 7.2, -24.3), HANGAT, 26, 0.2)
    geser((34.5, 5.2, -44), (31.6, 5.7, -34.5), (30.3, 5.6, -25), 34, 0.5, s, tiap=lambda t, dt, f: h.pasang(f, "diam", t, (30.75, L, -23.3), 0.0, 0, (0, 0, 0.14 * halus((t - 2) / 1.5))))


def kabur():  # mereka berdiri di gerbang sampai kamu hilang
    s = Panggung((-34, 18, 24, 82), 0.014, 0.35)
    h = Hantu()
    langit((0.05, 0.08, 0.13), 0.22)
    for i in range(9):
        berdiri(T(-9.2 + 1.05 * i, 0.1, 48.6 + 0.35 * math.sin(i * 2.1)) @ R(0, math.pi + 0.05 * math.sin(i * 5), 0))
    s.cahaya((-5, 9.5, 43), PUCAT, 900, 0.8)
    s.cahaya((-5, 6.5, 55), DINGIN, 330, 1.5)
    geser((-5, 4.6, 57), (-5, 5.4, 70), (-5, 4.4, 47), 40, 1.2, s, tiap=lambda t, dt, f: h.pasang(f, "diam", t, (-5, 0.1, 46.0), math.pi))


def duduk():  # dari bangkumu sendiri
    s = Panggung(KELAS6, 0.034, 0.4)
    h, k = Hantu(), Kamera()
    i = s.dekat(29.1, -12.7)
    s.semua_naik("6", [j for j in s.bangku if j[0] == "6"])
    c = s.duduk(i).translation
    mata = c + Vector((0.1, 3.7, 0))
    s.cahaya((18, 8.2, -15.5), PUCAT, 420, 0.8)
    s.cahaya((26.4, 5.6, -11.6), PUCAT, 34, 0.25)
    s.cahaya((27.6, 3.4, -13.9), PUCAT, 12, 0.25)

    def tiap(t, dt, f):
        x = 18.2 + 6.0 * halus(t / 3.0)
        u = halus((t - 2.6) / 1.1)
        h.pasang(f, "cari" if t < 2.9 else "diam", t, (x, L - 0.75 * u, c.z), -math.pi / 2, 0, (0.12 * u, 0, 0.32 * u), {"dada": (-0.22 * u, 0, 0)})
        k.pasang(tangan(lihat(mata, (x, 4.9 - 0.3 * u, c.z)), t, 0.8), 48, f)
        s.hembus(t, f)

    rekam(LAMA, tiap)


def genset():  # terang, hangat, lalu mengantuk
    s = Panggung((10, -82, 40, -50), 0.034, 0.1)
    d.pasang("genset", T(31, 0.8, -71.5) @ R(0, math.pi, 0), 0.92)
    a1 = s.cahaya((29, 8.6, -66), (1.0, 0.8, 0.5), 1200, 0.6)
    s.cahaya((33.5, 3.0, -68.6), (1.0, 0.45, 0.16), 160, 0.4)

    def tiap(t, dt, f):
        a1.data.energy = 1200 * (0.75 + 0.25 * derau(t * 9)) * (1 - 0.85 * halus((t - 2.6) / 1.4))
        a1.data.keyframe_insert("energy", frame=f)

    geser((25.2, 5.4, -61.5), (27.4, 4.2, -64.2), (31, 2.6, -71), 44, 0.7, s, tiap=tiap)


def terbakar():  # abu
    s = Panggung((-34, 0, 24, 46), 0.012, 0.3)
    h = Hantu()
    di = Vector((-6, 0.0, 26))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1)
    o = bpy.context.object
    o.scale = (2.1, 2.1, 5.0)
    o.location = d.titik((di.x, 4.0, di.z))
    m = bpy.data.materials.new("Api")
    baru, sambung, keluar = d._simpul(m)
    letak = baru("ShaderNodeTexCoord").outputs["Object"]
    naik = baru("ShaderNodeVectorMath", {0: letak, 1: (0, 0, 0)}, operation="ADD")
    ulur = baru("ShaderNodeVectorMath", {0: naik.outputs[0], 1: (2.4, 2.4, 1.5)}, operation="MULTIPLY")
    lidah = baru("ShaderNodeTexNoise", {"Vector": ulur.outputs[0], "Scale": 1.5, "Detail": 6.0, "Roughness": 0.62, "Distortion": 0.8}).outputs[0]
    jauh = baru("ShaderNodeVectorMath", {0: letak}, operation="LENGTH").outputs["Value"]
    tepi = baru("ShaderNodeMapRange", {0: jauh, 1: 1.0, 2: 0.35, 3: -0.32, 4: 0.16}).outputs[0]
    isi = baru("ShaderNodeMath", {0: lidah, 1: tepi}, operation="ADD").outputs[0]
    rapat = baru("ShaderNodeMapRange", {0: isi, 1: 0.5, 2: 0.74, 3: 0.0, 4: 1.0}).outputs[0]
    warna = baru("ShaderNodeValToRGB", {0: rapat})
    warna.color_ramp.elements[0].color = (0.9, 0.09, 0.01, 1)
    warna.color_ramp.elements[1].color = (1.0, 0.55, 0.14, 1)
    kuat = baru("ShaderNodeMath", {0: rapat, 1: 2.6}, operation="MULTIPLY").outputs[0]
    v = baru("ShaderNodeVolumePrincipled", {"Color": (0.02, 0.015, 0.01, 1), "Density": 0.03, "Emission Color": warna.outputs[0], "Emission Strength": kuat})
    sambung.new(v.outputs[0], keluar.inputs[1])
    o.data.materials.append(m)
    api = [s.cahaya((di.x + 1.5 * x, 2.6 + y, di.z + 2.2), (1.0, 0.42, 0.1), 700, 0.6) for x, y in ((-1, 0), (1, 1.4))]
    bara = bpy.data.materials.new("Bara")
    b2, s2, k2 = d._simpul(bara)
    s2.new(b2("ShaderNodeEmission", {"Color": (1, 0.35, 0.06, 1), "Strength": 40.0}).outputs[0], k2.inputs[0])
    bpy.ops.mesh.primitive_ico_sphere_add(radius=0.028, subdivisions=1)
    titik = bpy.context.object
    titik.data.materials.append(bara)
    butir = [titik] + [bpy.data.objects.new("Bara", titik.data) for _ in range(90)]
    for x in butir[1:]:
        bpy.context.scene.collection.objects.link(x)

    def tiap(t, dt, f):
        naik.inputs[1].default_value = (0, 0, -t * 0.75)
        naik.inputs[1].keyframe_insert("default_value", frame=f)
        for i, x in enumerate(api):
            x.data.energy = 700 * (0.8 + 0.5 * derau(t * 7 + i * 9))
            x.data.keyframe_insert("energy", frame=f)
        for i, x in enumerate(butir):
            u = (t * (0.35 + 0.3 * ((i * 37) % 10) / 10) + i * 0.619) % 1
            q = i * 2.4 + u * 3
            j = 0.6 + 1.6 * ((i * 53) % 17) / 17 + u
            x.location = d.titik((di.x + j * math.cos(q), 0.6 + u * 9.5, di.z + j * math.sin(q)))
            x.keyframe_insert("location", frame=f)
        g = {"bahuN": (1.6 + 0.3 * math.sin(t * 7), 0.4, 0), "bahuK": (1.4 + 0.3 * math.cos(t * 6), -0.4, 0)}
        h.pasang(f, "diam", t, di, math.pi, 0.08 * math.sin(t * 5), (0.3, 0.3 * math.sin(t * 4), 0.2 * math.sin(t * 9)), g)

    geser((-7.2, 3.0, 39.5), (-6.4, 3.7, 36.5), di + Vector((0, 3.9, 0)), 42, 1.0, s, tiap=tiap)


def joget():  # ia yang ditinggal
    s = Panggung(KORIDOR, 0.03, 0.2)
    h, k = Hantu(), Kamera()
    di = Vector((-20, L, 0))
    pocong = d.pasang("pocong", Matrix.Identity(4))
    pocong.rotation_mode = "QUATERNION"
    tuyul = []
    for x in (-1, 1):
        t = [d.pasang("tuyul_badan", Matrix.Identity(4))]
        for y in (-1, 1):
            t += [d.pasang("tuyul_kaki", Matrix.Identity(4)), d.pasang("tuyul_tangan", Matrix.Identity(4))]
        tuyul.append((x, t))
    lampu = [s.cahaya((di.x + 3.5, 7.2, 2.6 * x), w, 420, 0.4) for x, w in ((-1, (1, 0.12, 0.35)), (1, (0.1, 0.55, 1)))]
    s.cahaya((di.x + 6, 5.5, 0), HANGAT, 90, 0.6)
    warna = [(1, 0.1, 0.35), (0.1, 0.55, 1), (1, 0.62, 0.1)]

    def tiap(t, dt, f):
        q = t * 2
        for i, l in enumerate(lampu):
            l.data.color = warna[(int(q) + i) % 3]
            l.data.keyframe_insert("color", frame=f)
        dasar = T(di) @ R(0, -math.pi / 2, 0)
        h.pasang(f, "joget", t, di, -math.pi / 2)
        o = dasar @ T(0, 0.9 * abs(math.sin(q * math.pi / 2)), 3.4) @ R(0, 0, 0.12 * math.sin(q * math.pi))
        pocong.matrix_world = d.ke_blender(o)
        pocong.keyframe_insert("location", frame=f)
        pocong.keyframe_insert("rotation_quaternion", frame=f)
        for x, bagian in tuyul:
            naik = 0.8 * abs(math.sin((q + (0.5 if x > 0 else 0)) * math.pi / 1.0))
            akar = dasar @ T(2.3 * x, naik, 1.2) @ R(0, 0.5 * math.sin(q * math.pi) * x, 0)
            letak = [akar]
            for y in (-1, 1):
                letak += [akar @ T(0.21 * y, 0.93, 0) @ R(0.5 * math.sin(q * math.pi) * y, 0, 0), akar @ T(0.4 * y, 1.6, 0) @ R(0, 0, (2.6 + 0.3 * math.sin(q * 6)) * y)]
            for b, m in zip(bagian, letak):
                b.rotation_mode = "QUATERNION"
                b.matrix_world = d.ke_blender(m)
                b.keyframe_insert("location", frame=f)
                b.keyframe_insert("rotation_quaternion", frame=f)
        k.pasang(tangan(lihat((di.x + 10.2 - 0.25 * t, 4.4, 0.4), (di.x, 4.1, 0)), t, 0.6), 44, f)
        s.hembus(t, f)

    rekam(LAMA, tiap)


def denah():  # tulisan baru di papan
    s = Panggung(KELAS6, 0.024, 0.2)
    s.semua_naik("6")
    x = 13.42

    def teks(isi, y, z, besar, warna, huruf, kuat=0.0):
        c = bpy.data.curves.new("Tulisan", "FONT")
        c.body, c.size, c.align_x, c.align_y = isi, besar, "CENTER", "CENTER"
        c.font = bpy.data.fonts.load(os.path.join(FONT, huruf), check_existing=True)
        m = bpy.data.materials.new("Kapur")
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value, p.inputs["Roughness"].default_value = (*warna, 1), 1.0
        p.inputs["Emission Color"].default_value, p.inputs["Emission Strength"].default_value = (*warna, 1), kuat
        c.materials.append(m)
        o = bpy.data.objects.new("Tulisan", c)
        # Papan menghadap +X; tulisannya ikut.
        o.matrix_world = Matrix.Translation(d.titik((x, y, z))) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X")
        bpy.context.scene.collection.objects.link(o)
        return o

    teks("DENAH DUDUK KELAS 6", 7.0, -15, 0.52, (0.62, 0.62, 0.55), "PatrickHand-Regular.ttf")
    huruf = [teks(h, 5.3 + 0.05 * math.sin(i * 3), -15 + 0.95 * (1.5 - i) * -1 * -1, 1.75, (0.42, 0.02, 0.015), "PatrickHand-Regular.ttf", 0.12) for i, h in enumerate("KAMU")]
    s.cahaya((18.5, 8.4, -15), PUCAT, 210, 0.6)
    merah = s.cahaya((17, 3.2, -12.5), (1, 0.1, 0.07), 60, 0.5)

    def tiap(t, dt, f):
        for i, o in enumerate(huruf):
            kedip(o, f, t > 1.0 + 0.42 * i)
        merah.data.energy = 150 * halus((t - 1) / 1.6)
        merah.data.keyframe_insert("energy", frame=f)

    geser((22.5, 5.0, -14.2), (18.9, 5.5, -14.8), (13.4, 5.6, -15), 40, 0.7, s, tiap=tiap)


def dijemput():  # menuntunmu kembali ke kelas
    s = Panggung(KORIDOR, 0.034, 0.3)
    h, p, k = Hantu(), Penjaga(), Kamera()
    l = s.lampu_ruang(420, saring=lambda q: abs(q.posisi.z) < 4)
    p.di, p.hadap, p.jalan = Vector((-6, L, 1.0)), math.pi / 2, 0.8
    p.nyala, p.senterDi = False, T(0, -50, 0)

    def tiap(t, dt, f):
        p.maju(2.3 * dt)
        p.kepala = [0, -0.45]
        p.langkah(dt, f)
        h.pasang(f, "cari", t, (p.di.x - 0.2, L, -0.75), math.pi / 2, 0, (0, -0.25, 0.1), {"bahuK": (0.25, 0, -0.35)})
        for i, x in enumerate(l):
            kedip(x, f, not (math.sin(t * 27 + i * 4) > 0.86 or (t > 3.3 and x.location.x > -20)))
        k.pasang(tangan(lihat((p.di.x + 7.5 + 0.5 * t, 3.4, 0.3), (p.di.x - 3, 3.3, 0.1)), t, 0.6), 40, f)
        s.hembus(t, f)

    rekam(LAMA, tiap)


def bel():  # tidak ada bel lagi
    s = Panggung(KORIDOR, 0.036, 0.4)
    x, z = -4.45, -2.85
    if getattr(s, "lonceng", None):
        s.lonceng.hide_render = True
    b = d.pasang("lonceng", Matrix.Identity(4))
    b.rotation_mode = "QUATERNION"
    for i in range(12):
        berdiri(T(-14 - 1.9 * (i // 3), L, -1.7 + 1.6 * (i % 3) + 0.2 * math.sin(i * 7)) @ R(0, -math.pi / 2, 0))
    l = s.lampu_ruang(420, saring=lambda q: abs(q.posisi.z) < 4)
    s.cahaya((-9.5, 6.5, 0), PUCAT, 120, 0.8)

    def tiap(t, dt, f):
        ayun = 0.55 * math.sin(t * 9) * math.exp(-t * 0.7)
        b.matrix_world = d.ke_blender(T(x, 9.0, z) @ R(0, 0, ayun) @ T(0, -2.25, 0))
        b.keyframe_insert("location", frame=f)
        b.keyframe_insert("rotation_quaternion", frame=f)
        for q in l:
            kedip(q, f, t < 2.6 and not 1.7 < t < 1.85)

    geser((-0.8, 6.4, 1.6), (-1.6, 5.9, 1.3), (-9.5, 5.2, -1.6), 46, 0.6, s, tiap=tiap)


def halo(f):
    """Lampu yang masuk bingkai jangan jadi bola terang di dalam kabut."""

    def jalan():
        f()
        for l in bpy.data.lights:
            if l.type == "POINT":
                l.volume_factor = 0.3

    return jalan


GAMBAR = {f.__name__: halo(f) for f in (semua, subuh, kabur, duduk, genset, terbakar, joget, denah, dijemput, bel)}

if __name__ == "__main__":
    a.jalankan(GAMBAR, sys.argv[sys.argv.index("--") + 1:])
