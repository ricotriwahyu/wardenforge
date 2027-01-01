"""Dijalankan Blender: bangun model, bake tekstur, audit, ekspor, foto.

blender -b --factory-startup --offline-mode --python run.py -- <model.py> <folder hasil> <ukuran tekstur>
"""
import json
import math
import runpy
import struct
import sys
import time
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).parent))
from kit import Kit  # noqa: E402

MAX_TRIANGLES = 20000  # batas Roblox per mesh


def use_gpu():
    """Kartu grafis kalau ada; hasilnya sama, hanya lebih cepat."""
    preferences = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
        try:
            preferences.compute_device_type = kind
            preferences.get_devices()
        except TypeError:
            continue
        found = [d for d in preferences.devices if d.type == kind]
        if found:
            for device in preferences.devices:
                device.use = device in found
            return "GPU"
    return "CPU"


def dense(kit):
    """Semua pahatan rapat jadi satu benda sumber bake; bagian tanpa pahatan ikut apa adanya."""
    if not kit.high:
        return None
    graph = bpy.context.evaluated_depsgraph_get()
    parts = []
    for item in kit.objects:
        source = kit.high.get(item)
        if source is None:
            mesh = bpy.data.meshes.new_from_object(item.evaluated_get(graph), preserve_all_data_layers=True, depsgraph=graph)
            source = bpy.data.objects.new(item.name, mesh)
            bpy.context.collection.objects.link(source)
        parts.append(source)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def flat_area(corners):
    return sum(a.x * b.y - b.x * a.y for a, b in zip(corners, corners[1:] + corners[:1])) / 2


def join(kit):
    graph = bpy.context.evaluated_depsgraph_get()
    for item in kit.objects:
        mesh = bpy.data.meshes.new_from_object(item.evaluated_get(graph), preserve_all_data_layers=True, depsgraph=graph)
        item.modifiers.clear()
        item.data = mesh
        if not mesh.uv_layers:
            mesh.uv_layers.new(name="UVMap")
        mesh.uv_layers[0].name = "UVMap"
        done = mesh.attributes.new("spread", "BOOLEAN", "FACE")
        done.data.foreach_set("value", [bool(item.get("spread"))] * len(mesh.polygons))
    bpy.ops.object.select_all(action="DESELECT")
    for item in kit.objects:
        item.select_set(True)
    bpy.context.view_layer.objects.active = kit.objects[0]
    if len(kit.objects) > 1:
        bpy.ops.object.join()
    item = bpy.context.view_layer.objects.active
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris(quad_method="BEAUTY", ngon_method="BEAUTY")
    bm = bmesh.from_edit_mesh(item.data)
    done, uv = bm.faces.layers.bool["spread"], bm.loops.layers.uv["UVMap"]
    rest = [f.index for f in bm.faces if not f[done]]
    if rest:
        for f in bm.faces:
            f.select_set(not f[done])
        bmesh.update_edit_mesh(item.data)
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004)
        bpy.ops.uv.average_islands_scale()
        # Samakan skalanya dengan lembar dari loft: satu satuan UV = satu stud.
        bm = bmesh.from_edit_mesh(item.data)
        bm.faces.ensure_lookup_table()
        uv = bm.loops.layers.uv["UVMap"]
        flat = sum(abs(flat_area([l[uv].uv for l in bm.faces[i].loops])) for i in rest)
        scale = math.sqrt(sum(bm.faces[i].calc_area() for i in rest) / max(flat, 1e-9))
        for i in rest:
            for loop in bm.faces[i].loops:
                loop[uv].uv *= scale
    for f in bm.faces:
        f.select_set(True)
    bmesh.update_edit_mesh(item.data)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=0.002, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    return item


def bake(kit, size, folder, item, source):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.seed = use_gpu(), 12, 1
    scene.render.bake.margin = 6
    maps = {}
    for name in ("color", "roughness", "metalness", "normal"):
        image = bpy.data.images.new(name, size, size, alpha=False)
        image.colorspace_settings.name = "sRGB" if name == "color" else "Non-Color"
        for material, channels, shader, emission, output in kit.materials:
            tree = material.node_tree
            target = tree.nodes.new("ShaderNodeTexImage")
            target.image = image
            tree.nodes.active = target
            if name == "normal":
                tree.links.new(shader.outputs[0], output.inputs[0])
            else:
                tree.links.new(channels[name], emission.inputs["Color"])
                tree.links.new(emission.outputs[0], output.inputs[0])
        kind = "NORMAL" if name == "normal" else "EMIT"
        if source:
            bpy.ops.object.select_all(action="DESELECT")
            source.select_set(True)
            item.select_set(True)
            bpy.context.view_layer.objects.active = item
            bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.03, max_ray_distance=0.12)
        else:
            bpy.ops.object.bake(type=kind)
        image.filepath_raw, image.file_format = str(folder / f"{name}.png"), "PNG"
        image.save()
        maps[name] = image
    # Salinan mentah untuk pratinjau di Studio: empat gambar RGBA berurutan, baris atas dulu.
    with open(folder / "textures.bin", "wb") as out:
        for image in maps.values():
            pixels = np.empty(size * size * 4, dtype=np.float32)
            image.pixels.foreach_get(pixels)
            rows = (pixels.reshape(size, size, 4)[::-1] * 255 + 0.5).clip(0, 255).astype(np.uint8)
            rows[..., 3] = 255
            out.write(rows.tobytes())
    return maps


def dress(item, maps):
    """Satu material akhir dari hasil bake, sama dengan yang akan tampil di Roblox."""
    material = bpy.data.materials.new(item.name)
    material.use_nodes = True
    tree = material.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")

    def sample(name):
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = maps[name]
        return node.outputs[0]

    tree.links.new(sample("color"), shader.inputs["Base Color"])
    tree.links.new(sample("roughness"), shader.inputs["Roughness"])
    tree.links.new(sample("metalness"), shader.inputs["Metallic"])
    normal = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(sample("normal"), normal.inputs["Color"])
    tree.links.new(normal.outputs[0], shader.inputs["Normal"])
    item.data.materials.clear()
    item.data.materials.append(material)


def audit(item, floating):
    mesh = item.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    open_edges = sum(1 for e in bm.edges if not e.is_manifold)
    thin = sum(1 for f in bm.faces if f.calc_area() < 1e-7)
    bm.free()
    points = [Vector((v.co.x, v.co.z, -v.co.y)) for v in mesh.vertices]
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    layer = mesh.uv_layers.active.data
    outside = sum(1 for d in layer if not (-1e-4 <= d.uv.x <= 1.0001 and -1e-4 <= d.uv.y <= 1.0001))
    used = 0.0
    for p in mesh.polygons:
        a, b, c = (layer[i].uv for i in p.loop_indices)
        used += abs((b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)) / 2
    problems = []
    if len(mesh.polygons) > MAX_TRIANGLES:
        problems.append(f"{len(mesh.polygons)} triangles, the Roblox limit is {MAX_TRIANGLES}: fewer bevel segments or split the model")
    if open_edges:
        problems.append(f"{open_edges} open or non-manifold edges: close the shape, Roblox needs watertight meshes")
    if outside:
        problems.append(f"{outside} UV corners outside 0..1")
    if not floating and (low[1] < -0.01 or low[1] > 0.05):
        problems.append(f"the lowest point is at Y={low[1]:.2f}; build it standing on Y=0")
    return {
        "triangles": len(mesh.polygons), "vertices": len(mesh.vertices), "low": [round(v, 4) for v in low],
        "high": [round(v, 4) for v in high], "uvUsed": round(used, 2), "degenerate": thin, "problems": problems,
    }


def weights(kit, x, y, z):
    """Empat tulang terkuat sebagai (indeks, bobot 0..255); jumlah bobotnya tepat 255."""
    names = [b[0] for b in kit.bones]
    found = sorted(((w, names.index(n)) for n, w in kit.skin(x, y, z).items() if w > 1e-4), reverse=True)[:4]
    assert found, f"titik ({x:.2f}, {y:.2f}, {z:.2f}) tidak ikut tulang mana pun"
    total = sum(w for w, _ in found)
    parts = [(i, round(w / total * 255)) for w, i in found]
    parts[0] = (parts[0][0], parts[0][1] + 255 - sum(w for _, w in parts))
    return parts + [(0, 0)] * (4 - len(parts))


def armature(item, kit):
    """Rangka yang sama untuk berkas .glb, supaya hasil unggahannya juga bertulang."""
    data = bpy.data.armatures.new("Rangka")
    rig = bpy.data.objects.new("Rangka", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, (x, y, z) in kit.bones:
        bone = data.edit_bones.new(name)
        bone.head = (x, -z, y)
        bone.tail = (x, -z, y + 0.2)
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = [item.vertex_groups.new(name=b[0]) for b in kit.bones]
    for v in item.data.vertices:
        for i, w in weights(kit, v.co.x, v.co.z, -v.co.y):
            if w:
                groups[i].add([v.index], w / 255, "REPLACE")
    item.parent = rig
    item.modifiers.new("Rangka", "ARMATURE").object = rig
    return rig


def export(item, folder, kit):
    """mesh.bin: jumlah titik, jumlah segitiga, lalu (posisi, normal, uv) dan indeks. Sumbu Roblox, V ke bawah.

    Yang bertulang ditambah delapan byte tiap titik di ujungnya: empat indeks tulang, empat bobot.
    """
    mesh = item.data
    uv = mesh.uv_layers.active.data
    corners, order, triangles = {}, [], []
    for polygon in mesh.polygons:
        for i in polygon.loop_indices:
            p, n, t = mesh.vertices[mesh.loops[i].vertex_index].co, mesh.corner_normals[i].vector, uv[i].uv
            key = tuple(round(v, 4) for v in (p.x, p.z, -p.y, n.x, n.z, -n.y, t.x, 1 - t.y))
            if key not in corners:
                corners[key] = len(order)
                order.append(key)
            triangles.append(corners[key])
    with open(folder / "mesh.bin", "wb") as out:
        out.write(struct.pack("<II", len(order), len(triangles) // 3))
        for key in order:
            out.write(struct.pack("<8f", *key))
        out.write(struct.pack(f"<{len(triangles)}I", *triangles))
        if kit.bones:
            for key in order:
                found = weights(kit, *key[:3])
                out.write(struct.pack("<8B", *(i for i, _ in found), *(w for _, w in found)))
    rig = armature(item, kit) if kit.bones else None
    bpy.ops.object.select_all(action="DESELECT")
    item.select_set(True)
    if rig:
        rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(folder / f"{item.name}.glb"), use_selection=True, export_format="GLB", export_tangents=True)


def photo(item, report, folder, face):
    """Empat sudut dalam satu gambar: serong, depan, dekat, belakang. Yang jelek dari satu sudut sering tidak tampak dari sudut lain.

    Makhluk dan benda tinggi mendapat kolom ketiga dalam gelap: disorot senter dari dekat, dan dari ujung lorong.
    """
    scene = bpy.context.scene
    low, high = Vector(report["low"]), Vector(report["high"])
    middle = (low + high) / 2
    middle = Vector((middle.x, -middle.z, middle.y))
    radius = (high - low).length
    camera = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    camera.data.lens = 60
    studio = []
    bright = scene.world.node_tree.nodes["Background"].inputs[1].default_value if scene.world and scene.world.use_nodes else 1.0
    for name, way, power, size in (("Utama", (1.2, 0.9, 1.4), 60, 1.2), ("Isi", (-1.4, 0.6, 0.6), 14, 3), ("Tepi", (-0.5, -1.4, 1.2), 45, 1)):
        light = bpy.data.objects.new(name, bpy.data.lights.new(name, "AREA"))
        light.data.energy, light.data.size = power * radius ** 2, size * radius / 2
        light.location = middle + Vector(way) * radius
        light.rotation_euler = (middle - light.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(light)
        studio.append(light)
    scene.collection.objects.link(camera)
    scene.camera = camera
    bpy.ops.mesh.primitive_plane_add(size=radius * 12, location=(0, 0, low.y))
    floor = bpy.data.materials.new("Lantai")
    floor.use_nodes = True
    next(n for n in floor.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.12, 0.12, 0.12, 1)
    bpy.context.object.data.materials.append(floor)
    scene.cycles.samples, scene.cycles.use_denoising = 40, True
    scene.render.resolution_x = scene.render.resolution_y = 640
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    tall = high.y - low.y
    # Benda tinggi (makhluk, lampu) didekati di kepalanya, benda lain di tengah mukanya.
    slim = face is not None or tall > 1.8 * max(high.x - low.x, high.z - low.z)
    front = -low.z  # muka benda menghadap -Z Roblox, yaitu +Y di sini
    near = Vector((middle.x, front * 0.5 + middle.y * 0.5, high.y - tall * 0.13)) if slim else Vector((middle.x, middle.y, middle.z))
    if face:
        near = Vector((face[0], -face[2], face[1] - tall * 0.05))
    close = max(0.5, tall * 0.42) if slim else radius * 1.15
    wide = 1.75 if slim else 2.1
    views = (
        (middle, Vector((0.62, 1.0, 0.48)), radius * wide),
        (middle, Vector((0.0, 1.0, 0.06)), radius * wide),
        (near, Vector((-0.28, 1.0, 0.05)), close * 1.7),
        (middle, Vector((-0.7, -1.0, 0.3)), radius * wide),
    )
    if slim:
        torch = bpy.data.objects.new("Senter", bpy.data.lights.new("Senter", "SPOT"))
        torch.data.spot_size, torch.data.spot_blend, torch.data.shadow_soft_size, torch.data.color = math.radians(44), 0.7, 0.04, (1, 0.9, 0.76)
        scene.collection.objects.link(torch)
        views += ((near, Vector((0.16, 1.0, 0.06)), close * 1.5), (middle, Vector((0.05, 1.0, 0.12)), radius * 3.0))
    sheet = np.zeros((1280, 1920 if slim else 1280, 4), "f4")
    for i, (aim, way, far) in enumerate(views):
        camera.location = aim + way.normalized() * far
        camera.rotation_euler = (aim - camera.location).to_track_quat("-Z", "Y").to_euler()
        if slim:
            dark = i > 3
            torch.hide_render = not dark
            torch.location = camera.location + Vector((-0.5, 0, -0.6))
            torch.rotation_euler = (aim - torch.location).to_track_quat("-Z", "Y").to_euler()
            torch.data.energy = (110 if i == 4 else 60) * far ** 2
            for light in studio:
                light.hide_render = dark
            if scene.world and scene.world.use_nodes:
                scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.01 if dark else bright
        scene.render.filepath = str(folder / "sudut.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath, check_existing=False)
        pixels = np.empty(len(image.pixels), "f4")
        image.pixels.foreach_get(pixels)
        bpy.data.images.remove(image)
        row, column = (1 - i // 2, i % 2) if i < 4 else (5 - i, 2)
        sheet[row * 640 : row * 640 + 640, column * 640 : column * 640 + 640] = pixels.reshape(640, 640, 4)
    (folder / "sudut.png").unlink()
    image = bpy.data.images.new("Lembar", sheet.shape[1], 1280)
    image.pixels.foreach_set(sheet.ravel())
    image.filepath_raw, image.file_format = str(folder / "preview.png"), "PNG"
    image.save()


def main():
    source, folder, size = sys.argv[sys.argv.index("--") + 1:]
    folder = Path(folder).resolve()  # Blender menafsirkan jalur relatif dengan caranya sendiri
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    kit = Kit()
    sys.path.insert(0, str(Path(source).resolve().parent))  # berkas _bersama.py di folder models/
    started = time.time()
    runpy.run_path(source)["build"](kit)
    print(f"build {time.time() - started:.1f}s")
    assert kit.objects, "build(kit) made nothing"
    carved = dense(kit)
    item = join(kit)
    item.name = item.data.name = Path(source).stem
    started = time.time()
    maps = bake(kit, int(size), folder, item, carved)
    if carved:
        bpy.data.objects.remove(carved)
    print(f"bake {time.time() - started:.1f}s on {bpy.context.scene.cycles.device}")
    dress(item, maps)
    report = audit(item, kit.floating)
    report["texture"] = int(size)
    if kit.bones:
        report["bones"] = [{"name": n, "parent": p, "at": list(at)} for n, p, at in kit.bones]
    export(item, folder, kit)
    photo(item, report, folder, kit.face)
    (folder / "report.json").write_text(json.dumps(report, indent=1), encoding="utf8")
    print("REPORT " + json.dumps(report))


main()
