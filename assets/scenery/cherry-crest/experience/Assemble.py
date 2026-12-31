"""Assemble the custom geometry using the placements in the Studio edit session."""

from pathlib import Path
import bpy, json, math
from mathutils import Matrix, Vector

base = Path(__file__).resolve().parent
assert bpy.app.background and Path(bpy.data.filepath).name == "Farm Experience Center.blend"
sc = bpy.context.scene
m = json.loads((base / "CurrentAssets.json").read_text())
pts = json.loads((base / "PlacedFinal.json").read_text())
kit = {o.name: o for o in list(bpy.data.objects) if o.type == "MESH"}
with bpy.data.libraries.load(str(base / "bay-revision" / "Coop.blend"), link=False) as (s, t):
    t.objects = ["CoopAndLeanTo"]
bpy.data.objects.remove(kit["CoopAndLeanTo"], do_unlink=True)
kit["CoopAndLeanTo"] = t.objects[0]
B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
C = {}
tints = {}
for row in pts:
    k, h, sx, sy, sz, x, y, z = row[:8]
    a = row[8:17]
    cat = row[-1]
    if cat not in C:
        C[cat] = bpy.data.collections.new(cat)
        sc.collection.children.link(C[cat])
    R = Matrix([a[:3], a[3:6], a[6:9]])
    p = kit[k].copy()
    C[cat].objects.link(p)
    meta = m[k]
    wx, wy, wz = meta["size"]
    orig = B @ Vector(meta["center"]) * 0.28
    S = Matrix.Diagonal((sx / wx, sz / wz, sy / wy, 1))
    loc = Vector((x + 13778, 1916 - z, y)) * 0.28
    p.matrix_world = (
        Matrix.Translation(loc) @ (B @ R @ B.transposed()).to_4x4() @ S @ Matrix.Translation(-orig)
    )
    p["MeshId"] = meta["id"]
    p["Studio tint"] = h
    if h != "ffffff":
        for slot in p.material_slots:
            mat = slot.material
            uid = (mat.name, h)
            if uid not in tints:
                mt = mat.copy()
                mt.diffuse_color = tuple(
                    v * (b / 255) ** 2.2 for v, b in zip(mat.diffuse_color[:3], bytes.fromhex(h))
                ) + (1,)
                if mt.node_tree:
                    for node in mt.node_tree.nodes:
                        if node.type == "BSDF_PRINCIPLED":
                            node.inputs["Base Color"].default_value = mt.diffuse_color
                tints[uid] = mt
            slot.link = "OBJECT"
            slot.material = tints[uid]
    assert (p.matrix_world @ orig - loc).length < 0.002
for obj in kit.values():
    bpy.data.objects.remove(obj, do_unlink=True)
sc.name = "Cherry Crest | Discovery Barn and Farmyard"
sc["Scope"] = (
    "Custom mesh placements. The map terrain, cloned fences, lights, signs and other Studio items stay in the place."
)
assert len([o for o in sc.objects if o.type == "MESH"]) == len(pts)
eye = Vector((60, 101, 47))
target = Vector((2, 54, 4))
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            v = area.spaces.active
            v.shading.type = "SOLID"
            v.shading.color_type = "MATERIAL"
            v.shading.show_cavity = True
            v.shading.cavity_type = "BOTH"
            v.overlay.show_overlays = False
            r = v.region_3d
            r.view_perspective = "PERSP"
            r.view_location = target
            r.view_rotation = (target - eye).to_track_quat("-Z", "Y")
            r.view_distance = 74
bpy.context.preferences.filepaths.save_version = 0
print(len(pts), "placed mesh objects")
bpy.ops.wm.save_as_mainfile(filepath=str(base / "Discovery Barn and Farmyard.blend"), compress=True)
