"""Dunia game di Blender: part dari generated/Map.model.json dan model dari generated/models, di tempat yang sama persis.

Semua hitungan dalam sumbu Roblox (stud, Y atas, depan -Z); `B` mengubahnya ke Blender di saat terakhir.
"""
import json
import math
import os
import struct

import bpy
import numpy as np
from mathutils import Matrix, Vector

AKAR = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
MODEL = os.path.join(AKAR, "generated", "models")
B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
Bi = B.inverted()


def ke_blender(cf):
    return B @ cf @ Bi


def titik(v):
    return Vector((v[0], -v[2], v[1]))


def T(x, y=None, z=None):
    return Matrix.Translation((x, y, z) if y is not None else x)


def R(x=0.0, y=0.0, z=0.0):
    """CFrame.Angles: X lalu Y lalu Z."""
    return Matrix.Rotation(x, 4, "X") @ Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(z, 4, "Z")


def linear(c):
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c[:3])


# ── Bahan ─────────────────────────────────────────────────────────────────────
_bahan = {}


def _simpul(m):
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    keluar = n.new("ShaderNodeOutputMaterial")

    def baru(jenis, masuk=None, **sifat):
        x = n.new(jenis)
        for k, v in sifat.items():
            setattr(x, k, v)
        for k, v in (masuk or {}).items():
            if isinstance(v, bpy.types.NodeSocket):
                l.new(v, x.inputs[k])
            else:
                x.inputs[k].default_value = v
        return x

    return baru, l, keluar


def bahan_part(jenis, warna):
    kunci = (jenis, tuple(round(c, 3) for c in warna))
    if kunci in _bahan:
        return _bahan[kunci]
    m = bpy.data.materials.new(f"{jenis}_{len(_bahan)}")
    baru, sambung, keluar = _simpul(m)
    c = (*linear(warna), 1)
    letak = baru("ShaderNodeNewGeometry").outputs["Position"]

    def derau(skala, detail=5.0, ulur=None):
        v = letak
        if ulur:
            v = baru("ShaderNodeVectorMath", {0: letak, 1: ulur}, operation="MULTIPLY").outputs[0]
        return baru("ShaderNodeTexNoise", {"Vector": v, "Scale": skala, "Detail": detail, "Roughness": 0.62}).outputs[0]

    def tangga(x, a, b):
        return baru("ShaderNodeMapRange", {0: x, 1: a, 2: b, 3: 0.0, 4: 1.0}).outputs[0]

    def campur(f, a, b, cara="MIX"):
        x = baru("ShaderNodeMix", data_type="RGBA", blend_type=cara)
        for k, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket):
                sambung.new(v, x.inputs[k])
            else:
                x.inputs[k].default_value = v
        return x.outputs[2]

    gelap = (c[0] * 0.28, c[1] * 0.26, c[2] * 0.22, 1)
    kasar, logam, tinggi, kuat = 0.8, 0.0, derau(9.0), 0.25
    warnai = campur(tangga(derau(0.55, 7), 0.42, 0.72), c, gelap)
    if jenis in ("Wood", "WoodPlanks"):
        serat = derau(2.2, 8, (1.0, 1.0, 7.0))
        warnai = campur(tangga(serat, 0.38, 0.66), c, gelap)
        tinggi, kuat, kasar = serat, 0.5, 0.62
    elif jenis in ("CeramicTiles", "Marble"):
        ubin = baru("ShaderNodeTexBrick", {"Vector": letak, "Color1": (1, 1, 1, 1), "Color2": (0.82, 0.82, 0.82, 1), "Mortar": (0.05, 0.05, 0.045, 1), "Scale": 1.0, "Mortar Size": 0.018, "Brick Width": 1.25, "Row Height": 1.25}, offset=0.0)
        warnai = campur(1.0, warnai, ubin.outputs[0], "MULTIPLY")
        kotor = tangga(derau(0.8, 8), 0.45, 0.7)
        kasar = baru("ShaderNodeMapRange", {0: kotor, 3: 0.16, 4: 0.75}).outputs[0]
        tinggi, kuat = ubin.outputs[0], 0.25
    elif jenis in ("Metal", "DiamondPlate"):
        logam, kasar = 0.8, 0.42
    elif jenis == "CorrodedMetal":
        logam, kasar = 0.35, 0.85
        warnai = campur(tangga(derau(3, 8), 0.4, 0.62), c, (0.09, 0.028, 0.009, 1))
        kuat = 0.8
    elif jenis in ("Plaster", "Concrete", "Slate"):
        # Rembesan air turun dari atas, dan plester yang menggelembung.
        rembes = tangga(derau(1.1, 7, (1.0, 1.0, 0.13)), 0.5, 0.74)
        warnai = campur(rembes, warnai, (c[0] * 0.42, c[1] * 0.40, c[2] * 0.33, 1))
        tinggi, kuat, kasar = derau(4.5, 9), 0.55, 0.9
    elif jenis == "Brick":
        bata = baru("ShaderNodeTexBrick", {"Vector": letak, "Color1": c, "Color2": gelap, "Mortar": (0.06, 0.06, 0.055, 1), "Scale": 1.0, "Mortar Size": 0.03, "Brick Width": 1.4, "Row Height": 0.5})
        warnai, tinggi, kuat = bata.outputs[0], bata.outputs[0], 0.6
    elif jenis in ("Grass", "LeafyGrass", "Ground", "Cobblestone", "Asphalt"):
        warnai = campur(tangga(derau(2.4, 9), 0.35, 0.7), gelap, c)
        tinggi, kuat, kasar = derau(3.2, 10), 1.0, 0.95
    if jenis == "Glass":
        kaca = baru("ShaderNodeBsdfPrincipled", {"Base Color": (0.05, 0.06, 0.06, 1), "Roughness": 0.18, "Alpha": 0.18})
        sambung.new(kaca.outputs[0], keluar.inputs[0])
        m.surface_render_method = "BLENDED"
    elif jenis == "Neon":
        sambung.new(baru("ShaderNodeEmission", {"Color": c, "Strength": 5.0}).outputs[0], keluar.inputs[0])
    else:
        timbul = baru("ShaderNodeBump", {"Height": tinggi, "Strength": kuat, "Distance": 0.03}).outputs[0]
        p = baru("ShaderNodeBsdfPrincipled", {"Base Color": warnai, "Metallic": logam, "Normal": timbul})
        if isinstance(kasar, bpy.types.NodeSocket):
            sambung.new(kasar, p.inputs["Roughness"])
        else:
            p.inputs["Roughness"].default_value = kasar
        sambung.new(p.outputs[0], keluar.inputs[0])
    _bahan[kunci] = m
    return m


def bahan_model(nama):
    kunci = ("model", nama)
    if kunci in _bahan:
        return _bahan[kunci]
    m = bpy.data.materials.new(nama)
    baru, sambung, keluar = _simpul(m)

    def gambar(peta, warna):
        jalur = os.path.join(MODEL, nama, peta + ".png")
        if not os.path.exists(jalur):
            return None
        i = bpy.data.images.load(jalur, check_existing=True)
        i.colorspace_settings.name = "sRGB" if warna else "Non-Color"
        return baru("ShaderNodeTexImage", image=i).outputs[0]

    p = baru("ShaderNodeBsdfPrincipled")
    if not os.path.exists(os.path.join(MODEL, nama, "color.png")):
        for peta, jalur in lepas(nama).items():
            baru_i = baru("ShaderNodeTexImage", image=jalur).outputs[0]
            _pasang_peta(baru, sambung, p, peta, baru_i)
    else:
        for peta, warna in (("color", True), ("roughness", False), ("metalness", False), ("normal", False)):
            g = gambar(peta, warna)
            if g:
                _pasang_peta(baru, sambung, p, peta, g)
    sambung.new(p.outputs[0], keluar.inputs[0])
    _bahan[kunci] = m
    return m


def _pasang_peta(baru, sambung, p, peta, g):
    if peta == "color":
        sambung.new(g, p.inputs["Base Color"])
    elif peta == "roughness":
        sambung.new(g, p.inputs["Roughness"])
    elif peta == "metalness":
        sambung.new(g, p.inputs["Metallic"])
    else:
        sambung.new(baru("ShaderNodeNormalMap", {"Color": g, "Strength": 1.0}).outputs[0], p.inputs["Normal"])


def lepas(nama):
    """textures.bin.zst dibuka lebih dulu oleh siapkan.py menjadi PNG; kalau tidak ada, warna polos."""
    return {}


# ── Model ─────────────────────────────────────────────────────────────────────
_mesh = {}


def baca(nama):
    """mesh.bin: titik, normal, uv, segitiga, dan bobot tulang kalau ada."""
    lapor = json.load(open(os.path.join(MODEL, nama, "report.json")))
    d = open(os.path.join(MODEL, nama, "mesh.bin"), "rb").read()
    n, s = struct.unpack_from("<II", d, 0)
    a = np.frombuffer(d, "<f4", n * 8, 8).reshape(n, 8)
    f = np.frombuffer(d, "<u4", s * 3, 8 + n * 32).reshape(s, 3)
    tulang = lapor.get("bones") or []
    bobot = None
    if tulang:
        bobot = np.frombuffer(d, "u1", n * 8, 8 + n * 32 + s * 12).reshape(n, 8)
    return lapor, a, f, tulang, bobot


def mesh(nama):
    if nama in _mesh:
        return _mesh[nama]
    _, a, f, _, _ = baca(nama)
    m = bpy.data.meshes.new(nama)
    v = np.stack([a[:, 0], -a[:, 2], a[:, 1]], 1)
    m.from_pydata(v.tolist(), [], f.tolist())
    uv = m.uv_layers.new(name="UV")
    sudut = f.reshape(-1)
    data = np.stack([a[sudut, 6], 1 - a[sudut, 7]], 1)
    uv.data.foreach_set("uv", data.reshape(-1).astype("f4"))
    # Titik di tepi keras sudah terpisah sejak ekspor, jadi perata biasa memberi normal yang sama.
    m.update()
    m.shade_smooth()
    m.materials.append(bahan_model(nama))
    m.update()
    _mesh[nama] = m
    return m


def pasang(nama, cf, skala=1.0, koleksi=None):
    """`cf`: lantai model di ruang Roblox."""
    o = bpy.data.objects.new(nama, mesh(nama))
    s = skala if isinstance(skala, tuple) else (skala,) * 3
    o.matrix_world = ke_blender(cf @ Matrix.Diagonal((*s, 1)))
    (koleksi or bpy.context.scene.collection).objects.link(o)
    return o


# ── Part ──────────────────────────────────────────────────────────────────────
KOTAK = ([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, .5, -.5), (-.5, .5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)],
         [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)])
BAJI = ([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)],
        [(0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)])


def _tabung(sisi=20):
    t, f = [], []
    for x in (-.5, .5):
        t += [(x, .5 * math.cos(math.tau * i / sisi), .5 * math.sin(math.tau * i / sisi)) for i in range(sisi)]
    f += [(i, (i + 1) % sisi, sisi + (i + 1) % sisi, sisi + i) for i in range(sisi)]
    return t, f + [tuple(range(sisi))[::-1], tuple(range(sisi, 2 * sisi))]


def _bola(n=14):
    t, f = [], []
    for i in range(n + 1):
        for j in range(n * 2):
            a, b = math.pi * i / n, math.tau * j / (n * 2)
            t.append((.5 * math.sin(a) * math.cos(b), .5 * math.cos(a), .5 * math.sin(a) * math.sin(b)))
    for i in range(n):
        for j in range(n * 2):
            k = (j + 1) % (n * 2)
            f.append((i * n * 2 + j, i * n * 2 + k, (i + 1) * n * 2 + k, (i + 1) * n * 2 + j))
    return t, f


BENTUK = {"Block": KOTAK, "Wedge": BAJI, "Cylinder": _tabung(), "Ball": _bola()}


class Part:
    def __init__(self, n, induk):
        p = n["properties"]
        q = p["CFrame"]["CFrame"]
        o, x = q["orientation"], q["position"]
        self.nama, self.induk = n.get("name"), induk
        self.cf = Matrix(((*o[0], x[0]), (*o[1], x[1]), (*o[2], x[2]), (0, 0, 0, 1)))
        self.ukuran = p["Size"]
        self.posisi = Vector(x)
        self.warna, self.bahan = p.get("Color", [0.6, 0.6, 0.6]), p.get("Material", "SmoothPlastic")
        self.tembus = p.get("Transparency", 0)
        self.atribut = n.get("attributes", {}) or p.get("Attributes", {}).get("Attributes", {}) if isinstance(p.get("Attributes", {}), dict) else n.get("attributes", {})
        self.tag = n.get("tags") or (p.get("Tags", {}) if isinstance(p.get("Tags"), list) else p.get("Tags", {}).get("Tags", [])) or []
        self.bentuk = "Wedge" if n["className"] == "WedgePart" else {"Cylinder": "Cylinder", "Ball": "Ball"}.get(p.get("Shape"), "Block")


class Simpul:
    def __init__(self, n, induk=None):
        self.nama, self.kelas, self.induk = n.get("name"), n.get("className"), induk
        self.atribut = n.get("attributes") or {}
        p = n.get("properties") or {}
        t = p.get("Tags") or n.get("tags") or []
        self.tag = t if isinstance(t, list) else t.get("Tags", [])
        self.part = Part(n, self) if self.kelas in ("Part", "WedgePart", "SpawnLocation") else None
        if self.part:
            self.part.tag, self.part.atribut = self.tag, self.atribut
        self.anak = [Simpul(c, self) for c in n.get("children", [])]

    def semua(self):
        yield self
        for a in self.anak:
            yield from a.semua()

    def cari(self, nama):
        return next((a for a in self.anak if a.nama == nama), None)


def peta():
    """Map hasil audit, dan part yang disimpan terpisah (lampu dan benda bercahaya) di maps/imported."""
    akar = json.load(open(os.path.join(AKAR, "generated", "Map.model.json")))
    impor = os.path.join(AKAR, "maps", "imported")
    for f in sorted(os.listdir(impor)):
        if f.endswith(".model.json"):
            akar["children"].append(json.load(open(os.path.join(impor, f))))
    return Simpul(akar)
