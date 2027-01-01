"""blender -b --factory-startup --offline-mode --python foto.py -- permintaan.json
Memotret map setinggi mata pemain, dengan lampu dan tulisan yang ada di berkasnya. Bukan cahaya Roblox persis,
tetapi cukup untuk melihat ruangan gelap, kosong, tertutup lemari, atau papan yang tidak terbaca.
permintaan: { "maps": [berkas .model.json], "views": [{ name, from, to, fov, file }], "width", "height", "outdoor" }
"""
import glob
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

minta = json.load(open(sys.argv[sys.argv.index("--") + 1], encoding="utf8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene


def titik(v):
    """Sumbu Roblox (Y atas, depan -Z) ke Blender."""
    return Vector((v[0], -v[2], v[1]))


def linear(c):
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c[:3])


# ── Bahan ─────────────────────────────────────────────────────────────────────
def bahan(jenis, warna, bening=0.0, kilap=0.0):
    m = bpy.data.materials.new(jenis)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    keluar = n.new("ShaderNodeOutputMaterial")

    def baru(tipe, masuk=None, **sifat):
        x = n.new(tipe)
        for k, v in sifat.items():
            setattr(x, k, v)
        for k, v in (masuk or {}).items():
            if isinstance(v, bpy.types.NodeSocket):
                l.new(v, x.inputs[k])
            else:
                x.inputs[k].default_value = v
        return x

    c = (*linear(warna), 1)
    if jenis == "Neon":
        nyala = baru("ShaderNodeEmission", {"Color": c, "Strength": 5.0}).outputs[0]
        if bening:
            nyala = baru("ShaderNodeMixShader", {0: bening, 1: nyala, 2: baru("ShaderNodeBsdfTransparent").outputs[0]}).outputs[0]
            m.surface_render_method = "BLENDED"
        l.new(nyala, keluar.inputs[0])
        return m
    if jenis == "Glass" and kilap > 0.5:
        # Cermin: di Roblox hanya memantulkan langit; di sini cukup terlihat dingin dan mengilap.
        l.new(baru("ShaderNodeBsdfPrincipled", {"Base Color": c, "Roughness": 0.06, "Metallic": 1.0}).outputs[0], keluar.inputs[0])
        return m
    if jenis == "Glass":
        kaca = baru("ShaderNodeBsdfPrincipled", {"Base Color": c, "Roughness": 0.18, "Alpha": 0.3})
        l.new(kaca.outputs[0], keluar.inputs[0])
        if kilap > 0.2 and not bening:
            # Genangan dan layar mati: gelap dan mengilap, bukan kaca jendela.
            kaca.inputs["Alpha"].default_value, kaca.inputs["Roughness"].default_value = 0.85, 0.12
            kaca.inputs["Specular IOR Level"].default_value = 0.25
        m.surface_render_method = "BLENDED"
        return m
    letak = baru("ShaderNodeNewGeometry").outputs["Position"]

    def derau(skala, detail=5.0, ulur=None):
        v = letak
        if ulur:
            v = baru("ShaderNodeVectorMath", {0: letak, 1: ulur}, operation="MULTIPLY").outputs[0]
        return baru("ShaderNodeTexNoise", {"Vector": v, "Scale": skala, "Detail": detail, "Roughness": 0.62}).outputs[0]

    def tangga(x, a, b):
        return baru("ShaderNodeMapRange", {0: x, 1: a, 2: b, 3: 0.0, 4: 1.0}).outputs[0]

    def campur(f, a, b, cara="MIX"):
        x = baru("ShaderNodeMix", {0: f, 6: a, 7: b}, data_type="RGBA", blend_type=cara)
        return x.outputs[2]

    gelap = (c[0] * 0.4, c[1] * 0.38, c[2] * 0.34, 1)
    warnai = campur(tangga(derau(0.55, 7), 0.45, 0.8), c, gelap)
    tinggi, kuat, kasar, logam = derau(9.0), 0.25, 0.8, 0.0
    if jenis in ("Wood", "WoodPlanks"):
        tinggi, kuat, kasar = derau(2.2, 8, (1.0, 1.0, 7.0)), 0.5, 0.62
        warnai = campur(tangga(tinggi, 0.38, 0.66), c, gelap)
    elif jenis in ("CeramicTiles", "Marble", "Brick"):
        lebar, baris = (1.4, 0.5) if jenis == "Brick" else (1.25, 1.25)
        ubin = baru("ShaderNodeTexBrick", {"Vector": letak, "Color1": (1, 1, 1, 1), "Color2": (0.8, 0.8, 0.8, 1), "Mortar": (0.2, 0.2, 0.18, 1), "Scale": 1.0, "Mortar Size": 0.02, "Brick Width": lebar, "Row Height": baris}, offset=0.5 if jenis == "Brick" else 0.0)
        warnai = campur(1.0, warnai, ubin.outputs[0], "MULTIPLY")
        tinggi, kasar = ubin.outputs[0], 0.35 if jenis != "Brick" else 0.85
    elif jenis in ("Metal", "DiamondPlate"):
        logam, kasar = 0.7, 0.45
    elif jenis == "CorrodedMetal":
        logam, kasar, kuat = 0.3, 0.85, 0.8
        warnai = campur(tangga(derau(3, 8), 0.4, 0.62), c, (0.09, 0.028, 0.009, 1))
    elif jenis in ("Grass", "LeafyGrass", "Ground", "Cobblestone", "Asphalt", "Mud"):
        tinggi, kuat, kasar = derau(3.2, 10), 1.0, 0.95
        warnai = campur(tangga(derau(2.4, 9), 0.35, 0.7), gelap, c)
    timbul = baru("ShaderNodeBump", {"Height": tinggi, "Strength": kuat, "Distance": 0.03}).outputs[0]
    p = baru("ShaderNodeBsdfPrincipled", {"Base Color": warnai, "Metallic": logam, "Normal": timbul, "Roughness": kasar, "Alpha": 1 - bening})
    if bening:
        m.surface_render_method = "BLENDED"
    l.new(p.outputs[0], keluar.inputs[0])
    return m


# ── Bentuk ────────────────────────────────────────────────────────────────────
KOTAK = ([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, .5, -.5), (-.5, .5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (.5, .5, .5), (-.5, .5, .5)],
         [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 4, 7, 3)])
BAJI = ([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)],
        [(0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)])
BAJI_SUDUT = ([(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (-.5, .5, .5)],
              [(0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)])


def tabung(sisi=16):
    t = [(x, .5 * math.cos(math.tau * i / sisi), .5 * math.sin(math.tau * i / sisi)) for x in (-.5, .5) for i in range(sisi)]
    f = [(i, (i + 1) % sisi, sisi + (i + 1) % sisi, sisi + i) for i in range(sisi)]
    return t, f + [tuple(range(sisi))[::-1], tuple(range(sisi, 2 * sisi))]


def bola(n=10):
    t = [(.5 * math.sin(math.pi * i / n) * math.cos(math.pi * j / n), .5 * math.cos(math.pi * i / n), .5 * math.sin(math.pi * i / n) * math.sin(math.pi * j / n)) for i in range(n + 1) for j in range(n * 2)]
    w = n * 2
    return t, [(i * w + j, i * w + (j + 1) % w, (i + 1) * w + (j + 1) % w, (i + 1) * w + j) for i in range(n) for j in range(w)]


BENTUK = {"Cylinder": tabung(), "Ball": bola()}
MUKA = {"Front": (0, 0, -1), "Back": (0, 0, 1), "Right": (1, 0, 0), "Left": (-1, 0, 0), "Top": (0, 1, 0), "Bottom": (0, -1, 0)}

kelompok, lampu, tulisan, tempelan, berkas_cahaya = {}, [], [], [], []
model = []


def cf(p):
    q = p["CFrame"]["CFrame"]
    o, x = q["orientation"], q["position"]
    return Matrix(((*o[0], x[0]), (*o[1], x[1]), (*o[2], x[2]), (0, 0, 0, 1)))


def telusuri(n, induk=None, gui=None, saudara=()):
    k, p = n.get("className"), n.get("properties") or {}
    if "CFrame" in p and "Size" in p:
        induk = (cf(p), p["Size"])
        nama = ((p.get("Attributes") or {}).get("Model") or {}).get("String") or (n.get("attributes") or {}).get("Model")
        if n.get("name") == "ModelBlender" and nama:
            model.append((nama, *induk))
        tembus = p.get("Transparency", 0)
        if tembus < 0.95 or (tembus < 1 and p.get("Material") == "Neon"):
            b = BAJI if k == "WedgePart" else BAJI_SUDUT if k == "CornerWedgePart" else BENTUK.get(p.get("Shape"), KOTAK)
            jenis = p.get("Material", "SmoothPlastic")
            kunci = (jenis, tuple(p.get("Color", (.6, .6, .6))), p.get("CastShadow", True) is not False, round(tembus, 3), p.get("Reflectance", 0))
            kelompok.setdefault(kunci, []).append((induk[0] @ Matrix.Diagonal((*p["Size"], 1)), b))
    elif k in ("PointLight", "SpotLight", "SurfaceLight") and induk and p.get("Enabled", True):
        lampu.append((k, induk, p))
    elif k == "SurfaceGui":
        gui = p
    elif k == "Decal" and induk and p.get("Texture"):
        tempelan.append((induk, p))
    elif k == "Beam" and induk:
        berkas_cahaya.append((induk, saudara, n))
    elif k in ("TextLabel", "TextButton") and induk and gui is not None and p.get("Text"):
        tulisan.append((induk, gui, p))
    for c in n.get("children") or []:
        telusuri(c, induk, gui, n.get("children") or [])


for berkas in minta["maps"]:
    telusuri(json.load(open(berkas, encoding="utf8")))

for (jenis, warna, bayang, bening, kilap), isi in kelompok.items():
    t, f = [], []
    for m, (v, s) in isi:
        g = len(t)
        t += [titik(m @ Vector(x)) for x in v]
        f += [tuple(g + i for i in x) for x in s]
    me = bpy.data.meshes.new(jenis)
    me.from_pydata(t, [], f)
    me.materials.append(bahan(jenis, warna, bening, kilap))
    me.update()
    o = bpy.data.objects.new(jenis, me)
    o.visible_shadow = bayang and jenis not in ("Neon", "Glass")
    S.collection.objects.link(o)


# Model Blender: kotak tak terlihat di map diganti bentuk aslinya, diputar dan diskalakan mengikuti kotaknya.
SUMBU = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
bentuk_model = {}
for nama, c, u in model:
    berkas = minta.get("models", {}).get(nama)
    if not berkas:
        continue
    if nama not in bentuk_model:
        lama = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=berkas)
        baru = [o for o in bpy.data.objects if o not in lama]
        bpy.context.view_layer.update()
        isi = [(o.data, o.matrix_world.copy()) for o in baru if o.type == "MESH" and o.data.polygons]
        sudut = [m @ Vector(p.co) for d, m in isi for p in d.vertices]
        for o in baru:
            bpy.data.objects.remove(o)
        low, high = (Vector([f(p[i] for p in sudut) for i in range(3)]) for f in (min, max))
        bentuk_model[nama] = (isi, low, high)
    isi, low, high = bentuk_model[nama]
    besar = u[1] / max(.01, high.z - low.z)
    tempat = SUMBU @ c @ SUMBU.inverted() @ Matrix.Scale(besar, 4) @ Matrix.Translation(-(low + high) / 2)
    for d, m in isi:
        o = bpy.data.objects.new(nama, d)
        o.matrix_world = tempat @ m
        S.collection.objects.link(o)


# ── Decal dan Beam: tekstur bawaan Roblox dibaca dari pemasangannya ───────────
def berkas_tekstur(alamat):
    if not alamat.startswith("rbxasset://"):
        return None
    akar = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Roblox", "Versions", "*", "content", alamat[11:])
    return next(iter(sorted(glob.glob(akar))), None)


gambar_tekstur = {}


def tekstur(alamat):
    if alamat not in gambar_tekstur:
        berkas = berkas_tekstur(alamat)
        if berkas:
            g = bpy.data.images.load(berkas)
        else:
            # Roblox tidak terpasang di sini: titik lembut sebagai pengganti.
            g = bpy.data.images.new("lembut", 64, 64, alpha=True)
            y, x = np.mgrid[-1:1:64j, -1:1:64j]
            a = np.clip(1 - np.hypot(x, y), 0, 1) ** 1.5
            g.pixels.foreach_set(np.dstack((np.ones((64, 64, 3)), a)).astype("f4").ravel())
        g.alpha_mode = "CHANNEL_PACKED"
        gambar_tekstur[alamat] = g
    return gambar_tekstur[alamat]


bahan_tempel = {}


def bahan_tekstur(alamat, warna, bening, menyala):
    kunci = (alamat, tuple(warna), round(bening, 2), menyala)
    if kunci in bahan_tempel:
        return bahan_tempel[kunci]
    m = bpy.data.materials.new("Tempel")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    keluar, g = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeTexImage")
    g.image, g.extension = tekstur(alamat), "CLIP"
    kali, tembus = n.new("ShaderNodeMix"), n.new("ShaderNodeMath")
    kali.data_type, kali.blend_type = "RGBA", "MULTIPLY"
    kali.inputs[0].default_value, kali.inputs[7].default_value = 1, (*linear(warna), 1)
    tembus.operation = "MULTIPLY"
    tembus.inputs[1].default_value = 1 - bening
    l.new(g.outputs[0], kali.inputs[6])
    l.new(g.outputs[1], tembus.inputs[0])
    if menyala:
        pancar, jumlah = n.new("ShaderNodeEmission"), n.new("ShaderNodeAddShader")
        l.new(kali.outputs[2], pancar.inputs[0])
        l.new(tembus.outputs[0], pancar.inputs[1])
        l.new(pancar.outputs[0], jumlah.inputs[0])
        l.new(n.new("ShaderNodeBsdfTransparent").outputs[0], jumlah.inputs[1])
        l.new(jumlah.outputs[0], keluar.inputs[0])
    else:
        p = n.new("ShaderNodeBsdfPrincipled")
        p.inputs["Roughness"].default_value = 0.9
        l.new(kali.outputs[2], p.inputs["Base Color"])
        l.new(tembus.outputs[0], p.inputs["Alpha"])
        l.new(p.outputs[0], keluar.inputs[0])
    m.surface_render_method = "BLENDED"
    bahan_tempel[kunci] = m
    return m


def lembar(nama, sudut, uv, m):
    me = bpy.data.meshes.new(nama)
    me.from_pydata(sudut, [], [tuple(range(i, i + 4)) for i in range(0, len(sudut), 4)])
    lapis = me.uv_layers.new()
    for i, x in enumerate(uv):
        lapis.data[i].uv = x
    me.materials.append(m)
    o = bpy.data.objects.new(nama, me)
    o.visible_shadow = False
    S.collection.objects.link(o)
    return o


for (c, u), p in tempelan:
    n = Vector(MUKA[p.get("Face", "Front")])
    # Kanan dan atas gambar, dilihat dari luar muka itu.
    atas = Vector((0, 1, 0)) if not abs(n.y) else Vector((0, 0, -1))
    kanan = atas.cross(n)
    pusat = Vector([n[i] * u[i] / 2 for i in range(3)])
    lebar, tinggi = (sum(abs(s[i]) * u[i] for i in range(3)) / 2 for s in (kanan, atas))
    sudut = [pusat + kanan * lebar * x + atas * tinggi * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    dunia = [titik(c @ x) for x in sudut]
    tengah = sum(dunia, Vector()) / 4
    o = lembar("Tempel", [x - tengah for x in dunia], [(0, 0), (1, 0), (1, 1), (0, 1)], bahan_tekstur(p["Texture"], p.get("Color3", (1, 1, 1)), p.get("Transparency", 0), False))
    o.location = tengah

sorot = []
for (c, u), saudara, n in berkas_cahaya:
    p, ujung = n["properties"], []
    for k in ("Rojo_Target_Attachment0", "Rojo_Target_Attachment1"):
        tujuan = (n.get("attributes") or {}).get(k)
        a = next((x for x in saudara if (x.get("attributes") or {}).get("Rojo_Id") == tujuan), None)
        if a:
            ujung.append(titik(c @ Vector(a["properties"].get("Position", (0, 0, 0)))))
    if len(ujung) < 2 or not p.get("Texture"):
        continue
    bening = [k["value"] for k in p.get("Transparency", {}).get("NumberSequence", {}).get("keypoints", [])] or [0]
    warna = p.get("Color", {}).get("ColorSequence", {}).get("keypoints", [{"color": (1, 1, 1)}])[0]["color"]
    panjang, ruas = (ujung[1] - ujung[0]).length, 12
    sudut, uv = [], []
    for i in range(ruas):
        for f, s in ((i, -1), (i, 1), (i + 1, 1), (i + 1, -1)):
            f /= ruas
            w = (p.get("Width0", 1) * (1 - f) + p.get("Width1", 1) * f) / 2
            sudut.append((s * w, f * panjang, 0))
            uv.append((.5 + s / 2, f))
    o = lembar("Berkas", sudut, uv, bahan_tekstur(p["Texture"], warna, sum(bening) / len(bening), True))
    o.location = ujung[0]
    sorot.append((o, ujung[0], (ujung[1] - ujung[0]).normalized()))


def hadapkan(mata):
    """Beam dengan FaceCamera berputar di sumbunya sendiri ke arah kamera."""
    for o, pangkal, arah in sorot:
        samping = arah.cross(mata - pangkal).normalized()
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = Matrix((samping, arah, samping.cross(arah))).transposed().to_quaternion()


def hadap(o, n):
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = titik(n).to_track_quat("-Z", "Y")


for k, (c, u), p in lampu:
    kuat, jauh = p.get("Brightness", 1), p.get("Range", 8)
    l = bpy.data.lights.new(k, "POINT" if k == "PointLight" else "SPOT")
    l.color = linear(p.get("Color", (1, 1, 1)))
    l.energy = 26 * kuat * jauh
    l.shadow_soft_size, l.use_custom_distance, l.cutoff_distance = 0.4, True, jauh * 1.6
    o = bpy.data.objects.new(k, l)
    di = c.to_translation()
    if k == "PointLight":
        # Di Roblox part lampu tidak menutupi cahayanya sendiri: keluarkan dari part ke sisi yang lapang.
        turun = max(abs(c[1][i]) * u[i] for i in range(3)) / 2 + .15
        o.location = titik(di) - Vector((0, 0, turun if di.y > 6 else -turun))
    else:
        n = Vector(MUKA[p.get("Face", "Front")])
        l.spot_size, l.spot_blend = math.radians(min(170, p.get("Angle", 90))), 0.6
        l.energy *= 1.6
        o.location = titik(c @ Vector([n[i] * (u[i] / 2 + .1) for i in range(3)]))
        hadap(o, c.to_3x3() @ n)
    S.collection.objects.link(o)

HURUF = {"PatrickHand": "segoepr.ttf", "IndieFlower": "segoepr.ttf", "Merriweather": "georgiab.ttf", "SpecialElite": "cour.ttf", "Code": "consola.ttf"}
huruf = {}


def muat(nama):
    berkas = os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts", HURUF.get(nama, "segoeuib.ttf"))
    if berkas not in huruf:
        huruf[berkas] = bpy.data.fonts.load(berkas) if os.path.exists(berkas) else None
    return huruf[berkas]


for (c, u), gui, p in tulisan:
    n = Vector(MUKA[gui.get("Face", "Front")])
    lebar, tinggi = u[2] if abs(n[0]) else u[0], u[2] if abs(n[1]) else u[1]
    x = bpy.data.curves.new("Tulisan", "FONT")
    x.body, x.align_x, x.align_y = p["Text"], "CENTER", "CENTER"
    f = muat(p.get("Font", ""))
    if f:
        x.font = f
    penuh = p.get("TextScaled", False)
    x.size = 1 if penuh else p.get("TextSize", 14) / gui.get("PixelsPerStud", 50)
    o = bpy.data.objects.new("Tulisan", x)
    hadap(o, -(c.to_3x3() @ n))
    if abs(n[1]):
        # Tulisan rebah: atas huruf menghadap punggung benda.
        o.rotation_quaternion = titik(-(c.to_3x3() @ n)).to_track_quat("-Z", "Y")
        kanan, atas, luar = (titik(c.to_3x3() @ Vector(v)) for v in ((1, 0, 0), (0, 0, -1), tuple(n)))
        o.rotation_quaternion = Matrix((kanan, atas, luar)).transposed().to_quaternion()
    o.location = titik(c @ Vector([n[i] * (u[i] / 2 + .02) for i in range(3)]))
    S.collection.objects.link(o)
    bpy.context.view_layer.update()
    muatan = min(lebar * .9 / max(.01, o.dimensions.x), tinggi * .9 / max(.01, o.dimensions.y))
    o.scale = (muatan if penuh else min(1, muatan),) * 3
    m = bpy.data.materials.new("Tulisan")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (*linear(p.get("TextColor3", (0, 0, 0))), 1)
    x.materials.append(m)

# ── Langit malam dan kamera ───────────────────────────────────────────────────
w = bpy.data.worlds.new("Malam")
S.world = w
w.use_nodes = True
n, l = w.node_tree.nodes, w.node_tree.links
senja = minta.get("time") == "dusk"
n["Background"].inputs[0].default_value = (.10, .115, .13, 1) if senja else (.018, .028, .045, 1)
jalur, ubah = n.new("ShaderNodeLightPath"), n.new("ShaderNodeMapRange")
ubah.inputs[3].default_value, ubah.inputs[4].default_value = 1.0, .8 if senja else .22
l.new(jalur.outputs["Is Camera Ray"], ubah.inputs[0])
l.new(ubah.outputs[0], n["Background"].inputs[1])
b = bpy.data.lights.new("Bulan", "SUN")
b.energy, b.color, b.angle = (.35, (.8, .88, 1), .5) if senja else (.55, (.55, .7, 1), .02)
o = bpy.data.objects.new("Bulan", b)
o.rotation_euler = (math.radians(42), 0, math.radians(38))
S.collection.objects.link(o)

r = S.render
r.engine = "BLENDER_EEVEE"
r.resolution_x, r.resolution_y, r.resolution_percentage = minta.get("width", 960), minta.get("height", 540), 100
e = S.eevee
e.taa_render_samples = 24
for k, v in (("use_shadows", True), ("use_raytracing", True), ("shadow_pool_size", "1024")):
    if hasattr(e, k):
        setattr(e, k, v)
S.view_settings.view_transform = "AgX"
S.view_settings.look = "AgX - Medium High Contrast"
r.image_settings.file_format = "JPEG"
r.image_settings.quality = minta.get("quality", 88)
kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
S.collection.objects.link(kam)
S.camera = kam
kam.rotation_mode = "QUATERNION"
kam.data.clip_start, kam.data.sensor_fit = .05, "VERTICAL"

hasil = []
for v in minta["views"]:
    kam.location = titik(v["from"])
    hadapkan(kam.location)
    kam.rotation_quaternion = (titik(v["to"]) - titik(v["from"])).to_track_quat("-Z", "Y")
    kam.data.angle_y = math.radians(v.get("fov", 70))
    S.view_settings.exposure = 3.0 if v["name"] == "udara" else 2.6
    r.filepath = v["file"]
    bpy.ops.render.render(write_still=True)
    if not minta.get("measure", True):  # bingkai film: tidak perlu diukur
        continue
    gambar = bpy.data.images.load(v["file"])
    a = np.empty(len(gambar.pixels), "f4")
    gambar.pixels.foreach_get(a)
    a = a.reshape(-1, 4)[:, :3] @ np.array([.2126, .7152, .0722], "f4") * 255
    bpy.data.images.remove(gambar)
    hasil.append({"name": v["name"], "brightness": round(float(a.mean())), "black": round(float((a < 14).mean() * 100)), "burnt": round(float((a > 245).mean() * 100))})
print("FOTO " + json.dumps({"photos": hasil, "lights": len(lampu), "texts": len(tulisan)}))
