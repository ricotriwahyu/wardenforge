"""Alat bantu model untuk Blender tanpa jendela.

Koordinat ditulis dalam sumbu Roblox (stud): X kanan, Y atas, depan = -Z, lantai di Y=0.
Satu berkas model = satu fungsi build(kit). Hasil akhirnya satu mesh dengan satu set tekstur.
"""
import math

import bmesh
import bpy
import tubuh
from mathutils import Euler, Matrix, Vector


def _to_blender(x, y, z):
    return Vector((x, -z, y))


def _linear(hex_color):
    raw = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in raw] + [1.0]


class _Nodes:
    """Penulisan node yang ringkas."""

    def __init__(self, tree):
        self.tree = tree

    def add(self, kind, inputs=None, **props):
        node = self.tree.nodes.new(kind)
        for key, value in props.items():
            setattr(node, key, value)
        for key, value in (inputs or {}).items():
            if hasattr(value, "links"):
                self.tree.links.new(value, node.inputs[key])
            else:
                node.inputs[key].default_value = value
        return node

    def math(self, op, a, b=0.0, clamp=True):
        return self.add("ShaderNodeMath", {0: a, 1: b}, operation=op, use_clamp=clamp).outputs[0]

    def ramp(self, value, low, high):
        return self.add("ShaderNodeMapRange", {0: value, 1: low, 2: high, 3: 0.0, 4: 1.0}, clamp=True).outputs[0]

    def mix(self, factor, a, b, blend="MIX"):
        node = self.add("ShaderNodeMix", data_type="RGBA", blend_type=blend)
        for index, value in ((0, factor), (6, a), (7, b)):
            if hasattr(value, "links"):
                self.tree.links.new(value, node.inputs[index])
            else:
                node.inputs[index].default_value = value
        return node.outputs[2]

    def noise(self, vector, scale, detail=4.0, rough=0.6):
        return self.add("ShaderNodeTexNoise", {"Vector": vector, "Scale": scale, "Detail": detail, "Roughness": rough}).outputs[0]


class Kit:
    def __init__(self):
        self.dust = 0.45  # 0 bersih, 1 lama ditinggalkan; atur sebelum membuat material
        self.objects = []
        self.materials = []
        self.high = {}  # benda -> pahatan rapatnya; detailnya dipindah ke tekstur saat bake
        self._seed = 0
        self.floating = False  # True untuk bagian tubuh yang memang tidak berdiri di lantai
        self.bones = []  # lihat rig()
        self.skin = None
        self.detail = 1.0  # jatah tekstur bagian yang dibuat sesudahnya; 2 untuk yang dilihat dari dekat
        self.face = None  # tengah muka, diisi head(): ke sinilah foto dekat diarahkan

    def rig(self, bones, skin):
        """Rangka supaya mesh bisa melengkung di Roblox.

        `bones` = [(nama, induk atau None, (x, y, z))], induk lebih dulu. `skin(x, y, z)` -> {nama: bobot};
        paling banyak empat yang dipakai, dan bobotnya dijumlahkan jadi satu di sini.
        """
        seen = set()
        for name, parent, _ in bones:
            assert name not in seen, f"tulang {name} ditulis dua kali"
            assert parent is None or parent in seen, f"induk {parent} harus ditulis sebelum {name}"
            seen.add(name)
        self.bones, self.skin = list(bones), skin

    # ── Material ──────────────────────────────────────────────────────────────
    def _material(self, name, body):
        self._seed += 1
        material = bpy.data.materials.new(f"{name}_{self._seed}")
        material.use_nodes = True
        material.node_tree.nodes.clear()
        n = _Nodes(material.node_tree)
        where = n.add("ShaderNodeTexCoord").outputs["Object"]
        # Tiap bagian memakai potongan kayu/karat yang berbeda.
        where = n.add("ShaderNodeVectorMath", {0: where, 1: (self._seed * 7.31, self._seed * 3.17, self._seed * 5.53)}).outputs[0]
        geometry = n.add("ShaderNodeNewGeometry")
        rounded = n.add("ShaderNodeBevel", {"Radius": 0.07}, samples=6).outputs[0]
        dot = n.add("ShaderNodeVectorMath", {0: rounded, 1: geometry.outputs["Normal"]}, operation="DOT_PRODUCT").outputs["Value"]
        edge = n.ramp(dot, 0.997, 0.93)
        occlusion = n.add("ShaderNodeAmbientOcclusion", {"Distance": 0.45}, samples=8).outputs["AO"]
        color, rough, metal, height = body(n, where, edge, occlusion)
        # Kotoran mengumpul di celah.
        grime = n.math("MULTIPLY", n.ramp(occlusion, 0.85, 0.25), n.ramp(n.noise(where, 2.2), 0.3, 0.65))
        color = n.mix(n.math("MULTIPLY", grime, 0.75), color, (0.012, 0.010, 0.008, 1))
        color = n.mix(0.55, color, occlusion, "MULTIPLY")
        # Debu tipis di permukaan yang menghadap ke atas.
        up = n.add("ShaderNodeSeparateXYZ", {0: geometry.outputs["Normal"]}).outputs[2]
        dust = n.math("MULTIPLY", n.ramp(up, 0.6, 0.95), n.ramp(n.noise(where, 1.7, 6), 0.35, 0.75))
        dust = n.math("MULTIPLY", dust, self.dust)
        color = n.mix(dust, color, (0.17, 0.155, 0.13, 1))
        rough = n.math("ADD", rough, n.math("MULTIPLY", dust, 0.35))
        rough = n.math("ADD", rough, n.math("MULTIPLY", grime, 0.25))
        bump = n.add("ShaderNodeBump", {"Strength": 0.55, "Distance": 0.03, "Height": height}).outputs[0]
        shader = n.add("ShaderNodeBsdfPrincipled", {"Base Color": color, "Roughness": rough, "Metallic": metal, "Normal": bump})
        output = n.add("ShaderNodeOutputMaterial", {"Surface": shader.outputs[0]})
        emission = n.add("ShaderNodeEmission")
        self.materials.append((material, {"color": color, "roughness": rough, "metalness": metal}, shader, emission, output))
        return material

    def wood(self, color, grain="x", worn=0.5, bare="#7d6549"):
        """Kayu berserat memanjang di sumbu `grain`; tepinya aus sampai kayu mentah."""
        stretch = {"x": (0.18, 1, 1), "y": (1, 1, 0.18), "z": (1, 0.18, 1)}[grain]

        def body(n, where, edge, _occlusion):
            along = n.add("ShaderNodeVectorMath", {0: where, 1: stretch}, operation="MULTIPLY").outputs[0]
            bent = n.noise(along, 1.6, 2)
            along = n.add("ShaderNodeVectorMath", {0: along, 1: n.add("ShaderNodeCombineXYZ", {0: bent, 1: bent, 2: bent}).outputs[0]}).outputs[0]
            fibre = n.noise(along, 26, 6, 0.7)
            band = n.noise(along, 5.5, 3)
            base = _linear(color)
            dark = [c * 0.42 for c in base[:3]] + [1]
            light = [min(1, c * 1.35) for c in base[:3]] + [1]
            tone = n.mix(n.ramp(band, 0.32, 0.68), dark, light)
            tone = n.mix(n.math("MULTIPLY", n.ramp(fibre, 0.52, 0.38), 0.6), tone, dark)
            chips = n.math("MULTIPLY", edge, n.ramp(n.noise(where, 5, 5), 0.62 - worn * 0.3, 0.68 - worn * 0.2))
            scratch = n.math("MULTIPLY", n.ramp(n.noise(along, 60, 2), 0.72, 0.78), worn)
            wear = n.math("MAXIMUM", chips, n.math("MULTIPLY", scratch, 0.5))
            tone = n.mix(wear, tone, _linear(bare))
            rough = n.math("ADD", 0.52, n.math("MULTIPLY", fibre, 0.3))
            height = n.math("SUBTRACT", fibre, n.math("MULTIPLY", chips, 0.8), clamp=False)
            return tone, rough, n.math("ADD", 0.0), height

        return self._material("Kayu", body)

    def painted_metal(self, color, worn=0.5, rust="#5a2c16"):
        """Besi bercat: catnya lepas di tepi, karat keluar dari situ."""

        def body(n, where, edge, occlusion):
            base = _linear(color)
            tone = n.mix(n.ramp(n.noise(where, 1.3, 5), 0.3, 0.7), [c * 0.7 for c in base[:3]] + [1], [min(1, c * 1.18) for c in base[:3]] + [1])
            patch = n.noise(where, 7, 6, 0.65)
            chips = n.math("MULTIPLY", edge, n.ramp(patch, 0.6 - worn * 0.25, 0.64 - worn * 0.2))
            spots = n.ramp(patch, 0.76 - worn * 0.1, 0.8 - worn * 0.1)
            bare = n.math("MAXIMUM", chips, spots)
            halo = n.math("MULTIPLY", n.ramp(patch, 0.56 - worn * 0.1, 0.78 - worn * 0.1), n.math("ADD", edge, n.ramp(occlusion, 0.8, 0.4)))
            rusty = n.mix(n.ramp(n.noise(where, 22, 4), 0.35, 0.65), _linear(rust), [c * 0.35 for c in _linear(rust)[:3]] + [1])
            tone = n.mix(n.math("MULTIPLY", halo, 0.55), tone, rusty)
            tone = n.mix(bare, tone, rusty)
            rough = n.math("ADD", 0.42, n.math("MULTIPLY", n.math("MAXIMUM", bare, halo), 0.45))
            height = n.math("SUBTRACT", n.math("MULTIPLY", n.noise(where, 30, 3), 0.12), n.math("MULTIPLY", bare, 0.9), clamp=False)
            return tone, rough, n.math("ADD", 0.0), height

        return self._material("Besi", body)

    def steel(self, color="#6d6f70", rust="#4a2817"):
        """Logam telanjang untuk engsel, baut, gagang."""

        def body(n, where, edge, _occlusion):
            spots = n.ramp(n.noise(where, 9, 6), 0.55, 0.7)
            tone = n.mix(spots, n.mix(edge, _linear(color), _linear("#a9abab")), _linear(rust))
            rough = n.math("ADD", 0.34, n.math("MULTIPLY", spots, 0.5))
            return tone, rough, n.math("SUBTRACT", 1.0, spots), n.noise(where, 24, 3)

        return self._material("Logam", body)

    def painted(self, name, rough=0.7, spots=0.35, scale=6.0, streak=1.0, bump=0.5, veins=0.0):
        """Warna diambil dari titik mesh (lihat `mesh`), lalu diberi noda dan serat. Untuk kulit, kain, dan rambut.

        `spots` kuatnya noda, `streak` di bawah 1 memanjangkan pola ke bawah (tetesan, serat rambut),
        `veins` urat gelap di bawah kulit. Warna titik boleh punya angka keempat: 0 kering .. 1 basah mengilap.
        """

        def body(n, where, _edge, _occlusion):
            paint = n.add("ShaderNodeAttribute", attribute_name="Cat")
            base, wet = paint.outputs["Color"], n.math("SUBTRACT", 1.0, paint.outputs["Alpha"])
            along = n.add("ShaderNodeVectorMath", {0: where, 1: (1, 1, streak)}, operation="MULTIPLY").outputs[0]
            blotch = n.noise(along, scale, 6, 0.65)
            fine = n.noise(along, scale * 7, 4, 0.7)
            dark = n.mix(1.0, base, (0.42, 0.38, 0.33, 1), "MULTIPLY")
            tone = n.mix(n.math("MULTIPLY", n.ramp(blotch, 0.42, 0.72), spots * 2), base, dark)
            tone = n.mix(n.math("MULTIPLY", n.ramp(fine, 0.5, 0.75), spots), tone, dark)
            if veins:
                bent = n.noise(where, 3.0, 3)
                bent = n.add("ShaderNodeVectorMath", {0: where, 1: n.add("ShaderNodeCombineXYZ", {0: bent, 1: bent, 2: bent}).outputs[0]}).outputs[0]
                ridge = n.math("ABSOLUTE", n.math("SUBTRACT", n.noise(bent, 4.2, 2, 0.5), 0.5, clamp=False))
                line = n.math("MULTIPLY", n.ramp(ridge, 0.022, 0.004), n.ramp(n.noise(where, 2.4, 2), 0.42, 0.6))
                tone = n.mix(n.math("MULTIPLY", n.math("MULTIPLY", line, veins), n.math("SUBTRACT", 1.0, wet)), tone, (0.045, 0.03, 0.06, 1))
            height = n.math("ADD", n.math("MULTIPLY", blotch, bump * 0.6), n.math("MULTIPLY", fine, bump), clamp=False)
            dry = n.math("ADD", rough, n.math("MULTIPLY", fine, 0.12))
            return tone, n.math("SUBTRACT", dry, n.math("MULTIPLY", wet, max(0.0, rough - 0.12))), n.math("ADD", 0.0), height

        return self._material(name, body)

    def leaf(self, name, green="#3c5a24", dry="#a08a4c", brown="#4a3520", veins=26.0, slant=0.0, rib=0.07, rough=0.6):
        """Daun: tulang tengah, urat, tepi yang mengering, dan bercak, dihitung di shader.

        Warna titiknya bukan warna, melainkan letaknya di helai: (melintang 0..1, membujur 0..1, kering 0..1).
        Jadi mesh yang sangat ringan pun punya urat yang tajam. `slant` 0 = urat sejajar tulang (jagung,
        rumput, bambu); di atas 0 = urat menyamping (pisang), nilainya banyak urat sepanjang daun.
        """

        def body(n, where, _edge, _occlusion):
            at = n.add("ShaderNodeSeparateColor", {0: n.add("ShaderNodeAttribute", attribute_name="Cat").outputs["Color"]}).outputs
            side = n.math("MULTIPLY", n.math("ABSOLUTE", n.math("SUBTRACT", at[0], 0.5, clamp=False)), 2.0)
            blotch, fine = n.noise(where, 3.5, 5, 0.65), n.noise(where, 22.0, 4, 0.7)
            wave = n.math("ADD", n.math("MULTIPLY", at[1], slant, clamp=False), n.math("MULTIPLY", side, -0.12 * slant, clamp=False), clamp=False) if slant else side
            wave = n.math("MULTIPLY", wave, 6.283 if slant else veins, clamp=False)
            wave = n.math("ADD", wave, n.math("MULTIPLY", fine, 0.9), clamp=False)
            line = n.math("ADD", n.math("MULTIPLY", n.math("SINE", wave, clamp=False), 0.5, clamp=False), 0.5)
            old = n.math("ADD", n.math("MULTIPLY", side, 0.34), n.math("MULTIPLY", at[1], 0.3), clamp=False)
            old = n.math("ADD", old, n.math("MULTIPLY", blotch, 0.55), clamp=False)
            old = n.math("ADD", old, n.math("MULTIPLY", at[2], 0.9), clamp=False)
            tone = n.mix(n.math("MULTIPLY", line, 0.45), _linear(green), n.mix(0.5, _linear(green), (0.2, 0.24, 0.07, 1)))
            tone = n.mix(n.ramp(old, 0.68, 0.98), tone, _linear(dry))
            tone = n.mix(n.math("MULTIPLY", n.ramp(old, 1.0, 1.35), 0.85), tone, _linear(brown))
            tone = n.mix(n.math("MULTIPLY", n.ramp(fine, 0.6, 0.72), 0.55), tone, n.mix(1.0, tone, (0.3, 0.24, 0.16, 1), "MULTIPLY"))
            tone = n.mix(n.math("MULTIPLY", n.ramp(line, 0.35, 0.0), 0.35), tone, n.mix(1.0, tone, (0.45, 0.45, 0.4, 1), "MULTIPLY"))
            tone = n.mix(n.math("MULTIPLY", n.ramp(side, rib, rib * 0.45), 0.75), tone, n.mix(0.45, _linear(dry), tone))
            height = n.math("ADD", n.math("MULTIPLY", line, 0.5), n.math("MULTIPLY", n.ramp(side, rib * 1.6, 0.0), 0.8), clamp=False)
            return tone, n.math("ADD", rough, n.math("MULTIPLY", n.ramp(old, 0.6, 1.0), 0.3)), n.math("ADD", 0.0), height

        return self._material(name, body)

    def blade(self, name, centre, width, thick, segments, material, dry=0.0, fold=0.35, color=None):
        """Satu helai dari garis tengah: centre(t) -> (x, y, z), width(t) setengah lebar. Dua sisi, 4 titik per ruas."""
        rings, colors = [], []
        up = (0.0, 1.0, 0.0)
        for i in range(segments + 1):
            t = i / segments
            p, a, b = centre(t), centre(max(0.0, t - 0.02)), centre(min(1.0, t + 0.02))
            d = [b[k] - a[k] for k in range(3)]
            side = (d[1] * up[2] - d[2] * up[1], d[2] * up[0] - d[0] * up[2], d[0] * up[1] - d[1] * up[0])
            l = math.sqrt(sum(c * c for c in side)) or 1.0
            side = [c / l for c in side]
            n = (side[1] * d[2] - side[2] * d[1], side[2] * d[0] - side[0] * d[2], side[0] * d[1] - side[1] * d[0])
            l = math.sqrt(sum(c * c for c in n)) or 1.0
            n = [c / l for c in n]
            w = max(width(t), 0.004)
            edge = lambda s: tuple(p[k] + side[k] * w * s + n[k] * w * fold for k in range(3))
            face = lambda s: tuple(p[k] + n[k] * thick * s for k in range(3))
            rings.append([edge(1), face(1), edge(-1), face(-1)])
            colors += [(1.0, t, dry), (0.5, t, dry), (0.0, t, dry), (0.5, t, dry)]
        if color:
            colors = [color] * len(colors)
        return self.loft(name, rings, colors, material)

    # ── Bentuk ────────────────────────────────────────────────────────────────
    def _finish(self, mesh_object, material, bevel, segments=2):
        mesh_object.data.materials.append(material)
        if bevel > 0:
            modifier = mesh_object.modifiers.new("Bevel", "BEVEL")
            modifier.width, modifier.segments = bevel, segments
            modifier.limit_method, modifier.angle_limit = "ANGLE", math.radians(40)
            modifier.harden_normals = True
        for polygon in mesh_object.data.polygons:
            polygon.use_smooth = True
        self.objects.append(mesh_object)
        return mesh_object

    @staticmethod
    def _paint(mesh, color=None):
        """Tanpa lapisan "Cat", painted() membaca nol: hitam dan basah mengilap seperti krom."""
        value = _linear(color) if isinstance(color, str) else (*(color or (0.1, 0.085, 0.065))[:3], 1.0)
        layer = mesh.color_attributes.new("Cat", "FLOAT_COLOR", "POINT")
        for point in layer.data:
            point.color = value

    def _object(self, name, bm):
        mesh = bpy.data.meshes.new(name)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        self._paint(mesh)
        item = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(item)
        return item

    def mesh(self, name, points, faces, colors, material):
        """Bentuk bebas: titik dalam sumbu Roblox, muka berisi indeks, satu warna "#rrggbb" atau (r, g, b) 0..1 per titik."""
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([_to_blender(*p) for p in points], [], faces)
        layer = mesh.color_attributes.new("Cat", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(colors):
            layer.data[i].color = _linear(c) if isinstance(c, str) else (*c[:3], 1 - (c[3] if len(c) > 3 else 0))
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        # Kain tipis yang tertutup bisa dianggap terbalik, lalu teksturnya jadi hitam. Isinya harus positif.
        if all(e.is_manifold for e in bm.edges) and bm.calc_volume(signed=True) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        item = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(item)
        return self._finish(item, material, 0)

    def loft(self, name, rings, colors, material, cloth=False):
        """Kulit tertutup di antara cincin-cincin titik yang sama banyak (lengan, gaun, helai rambut). `colors`: satu warna, satu per cincin, atau satu per titik.

        `cloth=True`: kain tipis, separuh cincin muka depan dan separuhnya lagi kembali lewat belakang. Tepinya dijahit depan ke
        belakang; kipas dari titik tengah akan memotong lewat udara kalau kainnya melengkung.
        """
        count = len(rings[0])
        if any(len(ring) != count for ring in rings):
            raise ValueError(f"{name}: every ring needs the same number of points, got {[len(ring) for ring in rings]}")
        points = [p for ring in rings for p in ring]
        if isinstance(colors, str) or isinstance(colors[0], (int, float)):
            colors = [colors] * len(points)
        elif len(colors) == len(rings):
            colors = [c for c in colors for _ in range(count)]
        elif len(colors) != len(points):
            raise ValueError(f"{name}: loft got {len(colors)} colors; give 1, one per ring ({len(rings)}) or one per point ({len(points)})")
        faces = []
        for r in range(len(rings) - 1):
            for i in range(count):
                j = (i + 1) % count
                faces.append((r * count + i, r * count + j, (r + 1) * count + j, (r + 1) * count + i))
        if cloth and count % 2:
            raise ValueError(f"{name}: cloth needs an even number of points around, got {count}")
        if cloth:
            for r in (0, len(rings) - 1):
                for i in range(count // 2):
                    ring = dict.fromkeys((i, i + 1, count - i - 1, (count - i) % count))
                    faces.append(tuple(r * count + k for k in ring))
        for r, ring in () if cloth else ((0, rings[0]), (len(rings) - 1, rings[-1])):
            points.append(tuple(sum(p[k] for p in ring) / count for k in range(3)))
            colors = [*colors, colors[r * count]]
            faces += [(r * count + i, r * count + (i + 1) % count, len(points) - 1) for i in range(count)]
        item = self.mesh(name, points, faces, colors, material)
        self._spread(item, rings)
        return item

    def _spread(self, item, rings):
        """Satu lembar tekstur utuh untuk satu loft. Dipotong otomatis, helai rambut menjadi ribuan keping dan memakan 90% tekstur."""
        count, last = len(rings[0]), len(rings) - 1
        points = [[Vector(p) for p in ring] for ring in rings]
        wide = sum((ring[i] - ring[i - 1]).length for ring in points for i in range(count)) / len(rings) * self.detail
        steps = [sum((b - a).length for a, b in zip(points[r], points[r + 1])) / count * self.detail for r in range(last)]
        down = [0.0]
        for step in steps:
            down.append(down[-1] + step)
        lip = min(wide / count, 0.05)
        layer = item.data.uv_layers.new(name="UVMap")
        for polygon in item.data.polygons:
            corners = list(polygon.vertices)
            if all(v // count == corners[0] // count < len(rings) for v in corners):  # tepi kain
                for loop, v in zip(polygon.loop_indices, corners):
                    i, r = v % count, v // count
                    layer.data[loop].uv = (min(i, count - i) * wide / count, down[r] + (0 if i <= count // 2 else lip if r else -lip))
                continue
            around = [v % count for v in corners if v < len(rings) * count]
            seam = max(around) - min(around) > count // 2  # muka yang menyeberang jahitan
            middle = sum(i + (count if seam and i < count // 2 else 0) for i in around) / len(around)
            for loop, v in zip(polygon.loop_indices, corners):
                if v >= len(rings) * count:  # titik tengah tutup ujung
                    u, y = middle, -lip if v == len(rings) * count else down[-1] + lip
                else:
                    u, y = v % count, down[v // count]
                    u += count if seam and u < count // 2 else 0
                layer.data[loop].uv = (u / count * wide, y)
        item["spread"] = True

    def sculpt(self, name, shape, low, high, material, cloth=False):
        """Permukaan dari rumus: shape(u, v) -> (titik, warna), u keliling 0..1, v ujung ke ujung 0..1.

        Mesh yang dikirim ke Roblox serapat `low` = (keliling, panjang); `high` hanya dipahat untuk
        dibake, jadi kerutan dan retak tetap terlihat tanpa menambah segitiga.
        """
        made = []
        for around, along in (low, high):
            rings, colors = [], []
            for v in range(along + 1):
                row = [shape(u / around, v / along) for u in range(around)]
                rings.append([p for p, _ in row])
                colors += [c for _, c in row]
            made.append(self.loft(name, rings, colors, material, cloth))
        self.objects.remove(made[1])
        self.high[made[0]] = made[1]
        return made[0]

    def head(self, at=(0, 5, 0), size=1.0, turn=(0, 0, 0), skin=(0.30, 0.30, 0.25), bruise=(0.12, 0.09, 0.11), gaunt=0.7, jaw=0.0, grin=0.0, lids=(0.5, 0.5), gaze=(0, 0), eye=(0.27, 0.245, 0.18), iris=(0.20, 0.22, 0.20), age=0.5, seed=1, teeth=True, ears=True):
        """Kepala manusia utuh yang sudah dipahat (tengkorak, kelopak, bola mata, hidung, bibir, gigi, telinga), sekitar 6.500 segitiga, tinggi 0.95 x size, muka ke -Z, `at` tengah kepala.

        turn derajat (+mendongak, +menoleh ke kirinya, +rebah ke kirinya); gaunt 0..1 cekung; jaw 0..1 rahang terbuka; grin 0..1 sudut mulut ditarik;
        lids (mata di -X, mata di +X) 0 terpejam, 0.3 berat, 0.6 biasa, 1 melotot; gaze derajat (menoleh ke kirinya, ke atas); age 0..1 kerut. Ubun-ubun di y + 0.47, pelipis x 0.32, muka z - 0.36.
        """
        tubuh.head(self, at, size, turn, skin, bruise, gaunt, jaw, grin, lids, gaze, eye, iris, age, seed, teeth, ears)

    def hand(self, at, along, back, size=1.0, curl=0.4, spread=0.3, side=1, skin=(0.30, 0.30, 0.25), tips=(0.10, 0.07, 0.08), nails=0.0, seed=1):
        """Tangan berbuku, sekitar 1.600 segitiga, panjang 0.72 x size. `at` pergelangan, `along` arah jari, `back` arah punggung tangan; curl 0 lurus..1 mengepal; spread 0 rapat..1 mekar; side 1 tangan kanan (+X), -1 kiri; nails 0..1 panjang kuku."""
        tubuh.hand(self, at, along, back, size, curl, spread, side, skin, tips, nails, seed)

    def limb(self, name, points, radii, material, color, low=(12, 20), high=(80, 150), flat=1.0, rough=0.06, seed=1):
        """Batang membulat yang meruncing lewat titik-titik (lengan, kaki, leher); tiap titik punya jari-jari, kedua ujungnya kubah. `color` satu warna atau (awal, akhir); `flat` di bawah 1 memipihkan."""
        return tubuh.limb(self, name, points, radii, material, color, low, high, flat, rough, seed)

    def box(self, name, x0, y0, z0, x1, y1, z1, material, bevel=0.03, rotate=(0, 0, 0), taper=1.0):
        """Balok dari sudut ke sudut. `rotate` derajat (X, Y, Z Roblox) di pusatnya; `taper` mengecilkan sisi bawah."""
        assert x1 > x0 and y1 > y0 and z1 > z0, f"{name}: sudut kedua harus lebih besar"
        size = Vector((x1 - x0, z1 - z0, y1 - y0))
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            shrink = taper if v.co.z < 0 else 1.0
            v.co = Vector((v.co.x * size.x * shrink, v.co.y * size.y * shrink, v.co.z * size.z))
        item = self._object(name, bm)
        turn = Euler((math.radians(rotate[0]), -math.radians(rotate[2]), math.radians(rotate[1])), "XYZ").to_matrix().to_4x4()
        item.data.transform(Matrix.Translation(_to_blender((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ turn)
        return self._finish(item, material, min(bevel, min(size) * 0.45))

    def plate(self, name, outline, z0, z1, material, bevel=0.03, holes=()):
        """Lempeng dari garis luar [(x, y)], tebal z0..z1 (z0 muka depan). `holes` = [(x0, y0, x1, y1)] tembus."""
        loops = [(outline, -1), *(([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], 1) for x0, y0, x1, y1 in holes)]
        bm = bmesh.new()

        def ring(loop, side, inset, z):
            """Garis yang digeser `inset` ke arah bahan, titik demi titik."""
            area = sum(loop[k - 1][0] * loop[k][1] - loop[k][0] * loop[k - 1][1] for k in range(len(loop)))
            turn = side * (1 if area > 0 else -1)
            verts = []
            for k in range(len(loop)):
                (ax, ay), (bx, by), (cx, cy) = loop[k - 1], loop[k], loop[(k + 1) % len(loop)]
                n1, n2 = Vector((by - ay, ax - bx)).normalized(), Vector((cy - by, bx - cx)).normalized()
                n = (n1 + n2) / max(1 + n1.dot(n2), 0.2) * turn
                verts.append(bm.verts.new(_to_blender(bx + n.x * inset, by + n.y * inset, z)))
            return verts

        # Sisi samping tegak, lalu dua langkah lengkung ke muka datarnya.
        steps = [(1.0, 0.0), (0.293, 0.293), (0.0, 1.0)] if bevel > 0 else [(0.0, 0.0)]
        caps = {z0: [], z1: []}
        for loop, side in loops:
            path = [ring(loop, side, a * bevel, z0 + b * bevel) for a, b in steps]
            path += [ring(loop, side, a * bevel, z1 - b * bevel) for a, b in reversed(steps)]
            for one, two in zip(path, path[1:]):
                for k in range(len(one)):
                    j = (k + 1) % len(one)
                    bm.faces.new((one[k], two[k], two[j], one[j]))
            caps[z0].append(path[0])
            caps[z1].append(path[-1])
        for rims in caps.values():
            # Diisi di bmesh terpisah: triangle_fill tersesat kalau tepinya sudah punya muka lain.
            cap, origin, edges = bmesh.new(), {}, []
            for rim in rims:
                copies = [cap.verts.new(v.co) for v in rim]
                origin.update(zip(copies, rim))
                edges += [cap.edges.new((copies[k - 1], copies[k])) for k in range(len(copies))]
            bmesh.ops.triangle_fill(cap, use_beauty=True, use_dissolve=False, edges=edges)
            for face in cap.faces:
                bm.faces.new([origin[v] for v in face.verts])
            cap.free()
        item = self._finish(self._object(name, bm), material, 0)
        # Muka datar menentukan arah cahaya di pinggirnya, jadi tidak ada bayangan segitiga di atasnya.
        modifier = item.modifiers.new("Normal", "WEIGHTED_NORMAL")
        modifier.keep_sharp, modifier.weight = True, 100
        return item

    def text(self, name, content, x, y, z, height, material, depth=0.02, spin=0.0, resolution=2, bold=0.0):
        """Huruf timbul yang terbaca dari depan (-Z), berpusat di (x, y), menonjol `depth` dari z.

        `bold` menebalkan garisnya, dalam pecahan tinggi huruf. `spin` derajat memutar hasilnya di sumbu X dunia: angka di keliling roda.
        """
        curve = bpy.data.curves.new(name, "FONT")
        curve.body, curve.size, curve.extrude, curve.bevel_depth = content, height * 1.4, depth / 2, bold * height
        curve.bevel_resolution = 0
        curve.align_x, curve.align_y, curve.resolution_u = "CENTER", "CENTER", resolution
        temp = bpy.data.objects.new(name, curve)
        bpy.context.collection.objects.link(temp)
        mesh = bpy.data.meshes.new_from_object(temp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(temp)
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=height * 0.003)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=height * 0.002)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
        # Dipusatkan pada kotak hurufnya, bukan pada garis dasar fontnya.
        low = [min(v.co[k] for v in bm.verts) for k in (0, 1)]
        high = [max(v.co[k] for v in bm.verts) for k in (0, 1)]
        for v in bm.verts:
            v.co.x -= (low[0] + high[0]) / 2
            v.co.y -= (low[1] + high[1]) / 2
        item = self._object(name, bm)
        face = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        turn = Matrix.Rotation(math.radians(spin), 4, "X")
        item.data.transform(turn @ Matrix.Translation(_to_blender(x, y, z - depth / 2)) @ face)
        return self._finish(item, material, 0)

    def tube(self, name, points, radius, material, sides=8, bend=0.25, color=None):
        """Pipa mengikuti titik-titik, sudutnya melengkung (rangka kursi, pegangan). `color` untuk material painted()."""
        curve = bpy.data.curves.new(name, "CURVE")
        curve.dimensions, curve.bevel_depth, curve.bevel_resolution = "3D", radius, max(0, sides // 4 - 1)
        curve.use_fill_caps, curve.resolution_u = True, 3
        path = [_to_blender(*p) for p in points]
        soft = [path[0]]
        for before, corner, after in zip(path, path[1:], path[2:]):
            into, out = (before - corner), (after - corner)
            cut = min(bend, into.length * 0.45, out.length * 0.45)
            a, b = corner + into.normalized() * cut, corner + out.normalized() * cut
            for t in (0, 0.33, 0.67, 1):
                soft.append(a.lerp(corner, t).lerp(corner.lerp(b, t), t))
        soft.append(path[-1])
        spline = curve.splines.new("POLY")
        spline.points.add(len(soft) - 1)
        for point, co in zip(spline.points, soft):
            point.co = (*co, 1)
        temp = bpy.data.objects.new(name, curve)
        bpy.context.collection.objects.link(temp)
        mesh = bpy.data.meshes.new_from_object(temp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(temp)
        # Tutup pipa bawaan tidak menyatu dengan badannya; Roblox butuh bentuk yang tertutup.
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=radius * 0.02)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        item = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(item)
        self._paint(mesh, color)
        return self._finish(item, material, 0)

    def bolt(self, x, y, z, axis, material, radius=0.045, depth=0.03):
        """Kepala baut di muka benda; `axis` arah tonjolannya: "x", "-x", "y", "-y", "z", "-z"."""
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=radius, radius2=radius * 0.75, depth=depth)
        item = self._object("Baut", bm)
        way = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis[-1]]
        way = _to_blender(*(c * (-1 if axis[0] == "-" else 1) for c in way))
        item.data.transform(Matrix.Translation(_to_blender(x, y, z) + way * depth * 0.4) @ Vector((0, 0, 1)).rotation_difference(way).to_matrix().to_4x4())
        return self._finish(item, material, 0)
