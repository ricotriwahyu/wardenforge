"""Memasang sekolah untuk difilmkan: part dan model di daerah yang terlihat, bangku yang bisa dipindah, lampu, dan kabut."""
import math
import random

import bpy
from mathutils import Matrix, Vector

import dunia as d
from dunia import R, T, linear
from tokoh import lihat

PENGGANTI = {"Ember": ("ember", 0.95), "Drum": ("drum", 3.2), "TongSampah": ("tong_sampah", 2.6), "Kentongan": ("kentongan", 3.2)}
LEWATI = {"darah", "seretan", "darah_kursi", "tetes_darah"}


class Panggung:
    def __init__(self, daerah, kabut=0.03, bulan=0.35, loker=True):
        """`daerah`: (x0, z0, x1, z1) yang dibangun."""
        self.daerah, self.loker = daerah, loker
        self.bangku, self.lampu, self.pintu = {}, [], []
        self.kelompok = {}
        akar = d.peta()
        self.sembunyi = set()
        for s in akar.semua():
            self._ganti(s)
        for s in akar.semua():
            if s.part and id(s) not in self.sembunyi and s.part.tembus < 1 and self._dalam(s.part):
                self._part(s.part)
        self._satukan()
        self._langit(kabut, bulan)

    def _dalam(self, p, tambah=0.0):
        x0, z0, x1, z1 = self.daerah
        r = 0.5 * max(p.ukuran)
        x, z = p.posisi.x, p.posisi.z
        return x0 - r - tambah < x < x1 + r + tambah and z0 - r - tambah < z < z1 + r + tambah

    def _titik(self, v):
        x0, z0, x1, z1 = self.daerah
        return x0 < v.x < x1 and z0 < v.z < z1

    def _tutup(self, s):
        for a in s.semua():
            self.sembunyi.add(id(a))

    def _ganti(self, s):
        p, tag = s.part, s.tag
        if id(s) in self.sembunyi:
            return
        if "Bangku" in tag:
            daun = s.cari("DaunMeja").part
            self._tutup(s)
            if self._titik(daun.posisi):
                lantai = daun.cf @ T(0, -2.525, 0)
                d.pasang("meja", lantai)
                k = d.pasang("kursi", lantai)
                a = s.atribut
                self.bangku[f'{a["Kelas"]}-{a["Baris"]}-{a["Kolom"]}'] = (k, lantai)
        elif "TempatSembunyi" in tag and not p:
            b = s.cari("BadanLemari")
            self._tutup(s)
            if b and self.loker and self._titik(b.part.posisi):
                d.pasang("lemari", b.part.cf @ T(0, -3.5, 0.8))
        elif "PapanDenah" in tag:
            b = s.cari("Papan")
            self._tutup(s)
            if self._titik(b.part.posisi):
                d.pasang("papan_tulis", b.part.cf @ T(0, -5.1, 0.1))
        elif p and "Pintu" in tag:
            self._tutup(s)
            if self._titik(p.posisi):
                sepanjang = p.ukuran[0] > p.ukuran[2]
                skala = ((p.ukuran[0] if sepanjang else p.ukuran[2]) / 4, p.ukuran[1] / 7.5, 1)
                engsel = -1 if float(s.atribut.get("Engsel", 1)) < 0 else 1
                putar = (0 if sepanjang else -math.pi / 2) + (math.pi if engsel < 0 else 0)
                geser = T(0, -p.ukuran[1] / 2, 0) @ R(0, putar, 0) @ Matrix.Diagonal((*skala, 1))
                # Terbuka lebar ke dalam kelas; engselnya di tepi daun.
                tepi = T(engsel * p.ukuran[0] / 2, 0, 0) if sepanjang else T(0, 0, engsel * p.ukuran[2] / 2)
                buka = p.cf @ tepi @ R(0, engsel * math.radians(100), 0) @ tepi.inverted()
                o = d.pasang("pintu", Matrix.Identity(4))
                o.matrix_world = d.ke_blender(buka @ geser)
                self.pintu.append((o, p.cf @ geser, buka @ geser))
        elif p and "Model3D" in tag:
            a = s.atribut
            nama = a.get("Nama3D") or a.get("Nama")
            self.sembunyi.add(id(s))
            import os
            if nama in LEWATI or not os.path.exists(os.path.join(d.MODEL, str(nama), "mesh.bin")):
                return
            if self._titik(p.posisi):
                cf = T(p.posisi.x, float(a.get("Dasar", 0)), p.posisi.z) @ R(0, math.radians(float(a.get("Putar", 0))), 0) @ R(math.radians(float(a.get("Rebah", 0))), 0, math.radians(float(a.get("Miring", 0))))
                d.pasang(nama, cf, float(a.get("Skala", 1)))
        elif p and s.nama in PENGGANTI and p.bentuk == "Cylinder":
            nama, tinggi = PENGGANTI[s.nama]
            self.sembunyi.add(id(s))
            if self._titik(p.posisi):
                d.pasang(nama, p.cf @ R(0, 0, -math.pi / 2) @ T(0, -p.ukuran[0] / 2, 0), p.ukuran[0] / tinggi)
        elif p and "LoncengSekolah" in tag and s.nama == "Lonceng":
            self.sembunyi.add(id(s))
            if self._titik(p.posisi) and not getattr(self, "lonceng", None):
                self.lonceng = d.pasang("lonceng", T(p.posisi.x, 6.72, p.posisi.z))
        elif p and s.nama == "RoomLight" and self._titik(p.posisi):
            self.lampu.append(p)

    def _part(self, p):
        # Yang tertulis di kertas dan papan hidup di skrip game; di sini cukup bendanya.
        w = p.warna if isinstance(p.warna, list) else [0.6] * 3
        kunci = (p.bahan, tuple(round(c, 2) for c in w))
        t, f = self.kelompok.setdefault(kunci, ([], []))
        bt, bf = d.BENTUK[p.bentuk]
        n = len(t)
        m = d.B @ p.cf @ Matrix.Diagonal((*p.ukuran, 1))
        t.extend((m @ Vector(v))[:] for v in bt)
        f.extend(tuple(n + i for i in s) for s in bf)

    def _satukan(self):
        for (bahan, warna), (t, f) in self.kelompok.items():
            m = bpy.data.meshes.new(bahan)
            m.from_pydata(t, [], f)
            m.materials.append(d.bahan_part(bahan, warna))
            m.update()
            o = bpy.data.objects.new("Part_" + bahan, m)
            bpy.context.scene.collection.objects.link(o)
            if bahan == "Glass":
                o.visible_shadow = False

    def _langit(self, kabut, bulan):
        dunia = bpy.data.worlds.new("Malam")
        dunia.use_nodes = True
        dunia.node_tree.nodes["Background"].inputs[0].default_value = (0.03, 0.045, 0.06, 1)
        dunia.node_tree.nodes["Background"].inputs[1].default_value = 0.22
        bpy.context.scene.world = dunia
        l = bpy.data.lights.new("Bulan", "SUN")
        l.energy, l.color, l.angle = bulan, (0.55, 0.72, 1.0), 0.02
        o = bpy.data.objects.new("Bulan", l)
        o.matrix_world = d.B @ lihat((30, 60, -70), (0, 0, 0))
        bpy.context.scene.collection.objects.link(o)
        x0, z0, x1, z1 = self.daerah
        bpy.ops.mesh.primitive_cube_add(size=1)
        k = bpy.context.object
        k.name = "Kabut"
        k.location, k.scale = d.titik(((x0 + x1) / 2, 6, (z0 + z1) / 2)), (x1 - x0 + 8, z1 - z0 + 8, 15)
        m = bpy.data.materials.new("Kabut")
        baru, sambung, keluar = d._simpul(m)
        letak = baru("ShaderNodeNewGeometry").outputs["Position"]
        self.angin = baru("ShaderNodeVectorMath", {0: letak, 1: (0, 0, 0)}, operation="ADD")
        gumpal = baru("ShaderNodeTexNoise", {"Vector": self.angin.outputs[0], "Scale": 0.32, "Detail": 3.0, "Roughness": 0.55}).outputs[0]
        # Merayap di lantai: di bawah pinggang jauh lebih tebal.
        tinggi = baru("ShaderNodeSeparateXYZ", {0: letak}).outputs[2]
        rendah = baru("ShaderNodeMapRange", {0: tinggi, 1: 0.2, 2: 4.2, 3: 3.4, 4: 0.75}).outputs[0]
        rapat = baru("ShaderNodeMapRange", {0: gumpal, 1: 0.32, 2: 0.72, 3: 0.12, 4: 2.1}).outputs[0]
        kali = baru("ShaderNodeMath", {0: rendah, 1: rapat}, operation="MULTIPLY").outputs[0]
        kali = baru("ShaderNodeMath", {0: kali, 1: kabut}, operation="MULTIPLY").outputs[0]
        v = baru("ShaderNodeVolumePrincipled", {"Color": (0.72, 0.8, 0.84, 1), "Density": kali, "Anisotropy": 0.35})
        sambung.new(v.outputs[0], keluar.inputs[1])
        k.data.materials.append(m)

    def hembus(self, detik, bingkai):
        s = self.angin.inputs[1]
        s.default_value = (detik * 0.35, detik * 0.12, -detik * 0.05)
        s.keyframe_insert("default_value", frame=bingkai)

    # ── Bangku ──
    def dekat(self, x, z):
        return min(self.bangku, key=lambda i: (self.duduk(i).translation - Vector((x, 0.3, z))).length)

    def duduk(self, i):
        """Lantai di tengah kursinya, menghadap meja."""
        lantai = self.bangku[i][1]
        p = (lantai @ Vector((0, 0, 1.6)))
        return T(p.x, 0.3, p.z) @ lantai.to_3x3().to_4x4()

    def kursi(self, i, u, bingkai=None, gambar=None):
        """0 di lantai, 1 terbalik di atas meja."""
        o, lantai = self.bangku[i]
        naik = lantai @ T(0, 4.17, -1.3) @ R(0, 0, math.pi)
        # Titik putarnya di dudukan, supaya kursinya berayun di tangan, bukan mengorbit lantai.
        poros = Vector((0, 1.75, 1.45))
        h = max(0.0, min(1.0, (u - 0.2) / 0.62))
        h = h * h * (3 - 2 * h)
        awal, akhir = lantai @ poros, naik @ poros
        pusat = awal.lerp(akhir, h) + Vector((0, math.sin(max(0, min(1, u)) * math.pi) * 0.95, 0))
        cf = T(pusat) @ lantai.to_3x3().to_4x4() @ R(0, 0, math.pi * h) @ T(-poros)
        o.rotation_mode = "QUATERNION"
        lama = o.rotation_quaternion.copy()
        o.matrix_world = d.ke_blender(cf)
        if o.rotation_quaternion.dot(lama) < 0:
            o.rotation_quaternion.negate()
        if bingkai is not None:
            o.keyframe_insert("location", frame=bingkai)
            o.keyframe_insert("rotation_quaternion", frame=bingkai)
        return pusat

    def semua_naik(self, kelas, kecuali=()):
        for i in self.bangku:
            if i[0] == kelas:
                self.kursi(i, 0 if i in kecuali else 1)

    # ── Lampu ──
    def cahaya(self, di, warna, kuat, jari=0.4, jenis="POINT"):
        l = bpy.data.lights.new("Lampu", jenis)
        l.energy, l.color = kuat, warna
        if jenis == "POINT":
            l.shadow_soft_size = jari
        o = bpy.data.objects.new("Lampu", l)
        o.location = d.titik(di)
        bpy.context.scene.collection.objects.link(o)
        return o

    def lampu_ruang(self, kuat, warna=(0.72, 0.92, 0.78), saring=lambda p: True):
        """Tabung TL yang masih hidup, sama letaknya dengan di game."""
        return [self.cahaya((p.posisi.x, p.posisi.y - 0.35, p.posisi.z), warna, kuat, 0.8) for p in self.lampu if saring(p)]


def kedip(o, bingkai, ya):
    o.hide_render = not ya
    o.keyframe_insert("hide_render", frame=bingkai)
