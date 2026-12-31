"""Tokoh bertulang: hantu (pose dari pose-hantu.json, hasil modul Gerak game), penjaga, dan murid."""
import json
import math
import os

import bpy
from mathutils import Matrix, Vector, noise

import dunia as d
from dunia import B, Bi, R, T, ke_blender

SINI = os.path.dirname(os.path.abspath(__file__))


def lihat(dari, ke, atas=(0, 1, 0)):
    """CFrame.lookAt di ruang Roblox."""
    dari, ke = Vector(dari), Vector(ke)
    z = (dari - ke).normalized()
    x = Vector(atas).cross(z).normalized()
    y = z.cross(x)
    return Matrix(((x.x, y.x, z.x, dari.x), (x.y, y.y, z.y, dari.y), (x.z, y.z, z.z, dari.z), (0, 0, 0, 1)))


def halus(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def derau(x, y=0.0):
    return noise.noise(Vector((x, y, 0.37))) * 1.1


class Rangka:
    """Satu mesh bertulang. Sudut tiap tulang di sumbu model, seperti Bone.Transform."""

    def __init__(self, nama):
        _, a, _, tulang, bobot = d.baca(nama)
        self.nama = nama
        self.o = bpy.data.objects.new(nama, d.mesh(nama).copy())
        bpy.context.scene.collection.objects.link(self.o)
        self.urut = [t["name"] for t in tulang]
        self.arm = None
        if not tulang:
            return
        data = bpy.data.armatures.new(nama)
        self.arm = bpy.data.objects.new("Rangka_" + nama, data)
        bpy.context.scene.collection.objects.link(self.arm)
        bpy.context.view_layer.objects.active = self.arm
        bpy.ops.object.mode_set(mode="EDIT")
        for t in tulang:
            b = data.edit_bones.new(t["name"])
            b.head = d.titik(t["at"])
            b.tail = b.head + Vector((0, 0, 0.12))
            if t["parent"]:
                b.parent = data.edit_bones[t["parent"]]
        bpy.ops.object.mode_set(mode="OBJECT")
        for t in tulang:
            self.o.vertex_groups.new(name=t["name"])
        for i, w in enumerate(bobot):
            for k in range(4):
                if w[4 + k]:
                    self.o.vertex_groups[int(w[k])].add([i], w[4 + k] / 255, "ADD")
        m = self.o.modifiers.new("Rangka", "ARMATURE")
        m.object = self.arm
        self.o.parent = self.arm
        self.diam = {b.name: b.matrix_local.copy() for b in data.bones}
        self.kepala = {t["name"]: Vector(t["at"]) for t in tulang}
        self.induk = {t["name"]: t["parent"] for t in tulang}
        self.sudut = {}
        self.cf = Matrix.Identity(4)
        for p in self.arm.pose.bones:
            p.rotation_mode = "QUATERNION"

    def pasang(self, cf, sudut, bingkai):
        benda = self.arm or self.o
        benda.rotation_mode = "QUATERNION"
        self.cf, self.sudut = cf, sudut
        benda.matrix_world = ke_blender(cf)
        benda.keyframe_insert("location", frame=bingkai)
        benda.keyframe_insert("rotation_quaternion", frame=bingkai)
        for nama, s in sudut.items():
            p = self.arm.pose.bones[nama]
            putar = B @ R(*s) @ Bi
            p.rotation_quaternion = (self.diam[nama].inverted() @ putar @ self.diam[nama]).to_quaternion()
            p.keyframe_insert("rotation_quaternion", frame=bingkai)

    def tulang(self, nama):
        """CFrame dunia (ruang Roblox) sebuah tulang sesudah semua induknya berputar."""
        rantai = []
        while nama:
            rantai.append(nama)
            nama = self.induk[nama]
        m, lalu = self.cf.copy(), Vector()
        for n in reversed(rantai):
            m = m @ T(self.kepala[n] - lalu) @ R(*self.sudut.get(n, (0, 0, 0)))
            lalu = self.kepala[n]
        return m

    def tampak(self, ya, bingkai):
        self.o.hide_render = not ya
        self.o.keyframe_insert("hide_render", frame=bingkai)


def di(titik, putar):
    return T(titik) @ putar @ T(-Vector(titik))


class Hantu:
    PINGGUL, DADA, LEHER = (0, 3.2, 0.17), (0, 3.9, 0.19), (0, 5.2, -0.28)
    BAHU_N, BAHU_K = (0.42, 4.5, 0.05), (-0.42, 4.5, 0.05)
    PETA = {
        "hantu_tubuh": {k: k for k in ("pinggul", "dada", "leher", "rokD", "rokD2", "rokB", "rokB2", "rokN", "rokN2", "rokK", "rokK2")},
        "hantu_kanan": {"bawah": "sikuN", "tangan": "tanganN", "jari": "jariN", "jariUjung": "jariUjungN"},
        "hantu_kiri": {"bawah": "sikuK", "tangan": "tanganK", "jari": "jariK", "jariUjung": "jariUjungK"},
        "hantu_rambut": {k: k for k in ("rambutB", "rambutB2", "rambutN", "rambutN2", "rambutK", "rambutK2")},
        "hantu_muka": {"rahang": "rahang"},
    }
    POSE = None

    def __init__(self, terkam=False):
        Hantu.POSE = Hantu.POSE or json.load(open(os.path.join(SINI, "pose-hantu.json")))
        # Rahang yang copot hanya untuk terkaman, seperti di game.
        self.peta = {("hantu_terkam" if terkam and n == "hantu_muka" else n): ({} if terkam and n == "hantu_muka" else v) for n, v in self.PETA.items()}
        self.b = {n: Rangka(n) for n in self.peta}

    def pasang(self, bingkai, gaya, detik, posisi, hadap, miring=0.0, kepala=(0, 0, 0), ubah=None):
        """`hadap`: sudut Y; `kepala`: tambahan sudut leher."""
        daftar = self.POSE[gaya]
        p = daftar[int(detik * 24) % len(daftar)]
        s = {k: list(v) for k, v in p["pose"].items()}
        for k, v in (ubah or {}).items():
            s[k] = [a + b for a, b in zip(s[k], v)]
        s["kepala"] = [a + b for a, b in zip(s["kepala"], kepala)]
        putar = R(0, hadap, 0)
        maju = putar @ Vector((0, 0, -1))
        samping = putar @ Vector((1, 0, 0))
        dasar = Vector(posisi) + Vector((0, p["naik"] - p["turun"], 0)) + maju * (p["maju"] - 0.9 * min(p["rebah"], 1)) + samping * p["samping"]
        lantai = T(dasar) @ putar @ R(0, 0, miring) @ di(self.PINGGUL, R(-p["rebah"], 0, p["oleng"]))
        dada = lantai @ di(self.PINGGUL, R(*s["pinggul"])) @ di(self.DADA, R(*s["dada"]))
        k = s["kepala"]
        muka = dada @ di(self.LEHER, R(k[0], k[1], 0) @ R(0, 0, k[2]))
        letak = {"hantu_tubuh": lantai, "hantu_muka": muka, "hantu_terkam": muka, "hantu_rambut": muka, "hantu_kanan": dada @ di(self.BAHU_N, R(*s["bahuN"])), "hantu_kiri": dada @ di(self.BAHU_K, R(*s["bahuK"]))}
        for n, r in self.b.items():
            r.pasang(letak[n], {t: s[g] for t, g in self.peta[n].items()}, bingkai)
        return muka @ Vector((0, 5.5, -0.85))

    def tampak(self, ya, bingkai):
        for r in self.b.values():
            r.tampak(ya, bingkai)


def campur(a, b, t):
    return a + (b - a) * t


class Penjaga:
    LANGKAH, LARI = 4.6, 8.2

    def __init__(self):
        self.r = Rangka("penjaga")
        self.senter = d.pasang("senter", Matrix.Identity(4))
        l = bpy.data.lights.new("Senter", "SPOT")
        l.energy, l.spot_size, l.spot_blend, l.color = 5200, math.radians(44), 0.55, (1.0, 0.83, 0.6)
        l.shadow_soft_size = 0.06
        self.cahaya = bpy.data.objects.new("Senter", l)
        bpy.context.scene.collection.objects.link(self.cahaya)
        self.di, self.hadap, self.fase, self.t = Vector((0, 0, 0)), 0.0, 0.0, 0.0
        self.jalan = self.lari = self.angkat = self.angkatT = self.duduk = self.takut = 0.0
        self.kepala = [0.0, 0.0]
        self.senterKe = self.senterDi = None
        self.nyala = True

    def arah(self, s=0.0):
        return R(0, self.hadap + s, 0) @ Vector((0, 0, -1))

    def maju(self, jarak):
        self.di = self.di + self.arah() * jarak
        self.fase += jarak / campur(self.LANGKAH, self.LARI, self.lari) * math.tau

    def menuju(self, tujuan, laju, dt):
        a = Vector((tujuan[0] - self.di.x, 0, tujuan[2] - self.di.z))
        if a.length < 0.15:
            return True
        self.belok(math.atan2(-a.x, -a.z), 7, dt)
        self.maju(min(laju * dt, a.length))
        return False

    def belok(self, ingin, kuat, dt):
        beda = (ingin - self.hadap + math.pi) % math.tau - math.pi
        self.hadap += beda * (1 - math.exp(-dt * kuat))

    def hadapkan(self, ke, dt):
        self.belok(math.atan2(-(ke[0] - self.di.x), -(ke[2] - self.di.z)), 6, dt)

    def langkah(self, dt, bingkai):
        self.t += dt
        t, f = self.t, self.fase
        gerak = max(self.jalan, self.lari)
        ayun, tekuk = campur(0.42, 0.95, self.lari) * gerak, campur(0.72, 1.55, self.lari) * gerak
        napas = math.sin(t * (1.6 + 3 * self.takut)) * (0.012 + 0.02 * self.takut)
        gemetar = derau(t * 17, 3) * 0.05 * self.takut
        a, k = self.angkat, self.angkatT
        bungkuk = campur(-0.62, -0.05, k) * a - 0.12 * math.sin(k * math.pi) * a
        s = {
            "pinggul": (-0.06 * self.jalan - 0.26 * self.lari + bungkuk * 0.35, math.sin(f) * 0.07 * gerak, math.cos(f) * 0.025 * gerak),
            "dada": (napas - 0.06 * self.lari + bungkuk * 0.65 - 0.1 * self.takut + gemetar, -math.sin(f) * 0.13 * gerak, 0),
            "leher": (0.1 * self.lari - bungkuk * 0.25, self.kepala[0] * 0.35, 0),
            "kepala": (self.kepala[1] - bungkuk * 0.2 + gemetar, self.kepala[0] * 0.65, derau(t * 0.7) * 0.05 * (1 - gerak)),
        }
        for sisi, n in (("N", 1), ("K", -1)):
            p = f + (0 if n == 1 else math.pi)
            jongkok = 0.75 * a * (1 - k)
            paha = math.sin(p) * ayun + jongkok + 1.5 * self.duduk
            lutut = -tekuk * max(0.0, math.cos(p)) ** 1.3 - 0.08 * gerak - jongkok * 1.7 - 1.5 * self.duduk
            s["paha" + sisi], s["lutut" + sisi] = (paha, 0, 0.03 * n), (lutut, 0, 0)
            s["kaki" + sisi] = (-(paha + lutut) * 0.55 * (1 - self.duduk), 0, 0)
            pegang = 1 if n == 1 and self.senterDi is None else 0
            bahu = campur(-math.sin(p) * ayun * 0.75, 0.42 + 0.06 * math.sin(f * 2) * gerak, pegang)
            siku = campur(0.18 + 0.25 * self.jalan + 1.35 * self.lari, 1.12, pegang)
            bahu, siku = campur(bahu, campur(1.05, 1.62, k), a), campur(siku, campur(0.35, 0.5, k), a)
            bahu, siku = campur(bahu, 0.75, self.duduk), campur(siku, 0.85, self.duduk)
            s["bahu" + sisi] = (bahu, 0, (0.05 + 0.05 * self.lari - 0.1 * a) * n)
            s["siku" + sisi] = (siku, 0, -0.12 * a * n)
            s["tangan" + sisi] = (-0.1 * a, 0, 0)
        turun = -0.05 * gerak * abs(math.cos(f)) - 0.42 * a * (1 - k) - 1.02 * self.duduk
        self.r.pasang(T(self.di + Vector((0, turun, 0))) @ R(0, self.hadap, 0), s, bingkai)
        letak = self.senterDi
        if letak is None:
            pegang = (self.r.tulang("tanganN") @ T(0, -0.32, 0)).translation
            ke = Vector(self.senterKe) if self.senterKe is not None else pegang + self.arah() * 10 - Vector((0, 1.6, 0))
            goyang = Vector((derau(t * 1.3, 1), derau(t * 1.3, 7), derau(t * 1.3, 13))) * (0.6 + 1.6 * gerak)
            letak = lihat(pegang, ke + goyang)
        taruh_senter(self.senter, self.cahaya, letak, self.nyala, bingkai)

    def mata(self):
        return self.r.tulang("kepala").translation + Vector((0, 0.4, 0))

    def tampak(self, ya, bingkai):
        self.r.tampak(ya, bingkai)
        self.senter.hide_render = not ya
        self.senter.keyframe_insert("hide_render", frame=bingkai)


def taruh_senter(benda, cahaya, letak, nyala, bingkai):
    benda.rotation_mode = cahaya.rotation_mode = "QUATERNION"
    benda.matrix_world = ke_blender(letak)
    cahaya.matrix_world = B @ letak @ T(0, 0, -0.72)
    for o in (benda, cahaya):
        o.keyframe_insert("location", frame=bingkai)
        o.keyframe_insert("rotation_quaternion", frame=bingkai)
    cahaya.hide_render = not nyala
    cahaya.keyframe_insert("hide_render", frame=bingkai)


def murid(letak, tatap=None):
    """Murid duduk; `letak` = lantai di tengah kursinya, menghadap meja."""
    a = d.pasang("murid_duduk", letak)
    k = letak @ T(0, 2.82, 0.12)
    if tatap is not None:
        k = lihat(k.translation, tatap)
    b = d.pasang("murid_kepala", k)
    return [a, b]
