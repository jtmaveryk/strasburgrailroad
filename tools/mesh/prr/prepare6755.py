from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, json, os, bmesh, math
from mathutils import Vector

d = str(_scratch) + "/"
g = json.load(open(_project / "assets/rolling-stock/PRR-6755/source/PRR6755.gltf"))
g["nodes"][0].update(translation=[0, 0, 0], rotation=[0, 0, 0, 1])
for i, n in enumerate(g["nodes"]):
    n["name"] = "src6755_%04d" % i
json.dump(g, open(d + "local6755.gltf", "w"))
scene = bpy.data.scenes.new("6755 workshop")
bpy.context.window.scene = scene
import contextlib, io

with contextlib.redirect_stdout(io.StringIO()):
    bpy.ops.import_scene.gltf(filepath=d + "local6755.gltf")
import bpy, bmesh, math, ast, collections, os
from mathutils import Vector, Matrix
from math import sin, cos, pi

d = str(_scratch) + "/"
src = bpy.data.scenes["6755 workshop"]
s = bpy.data.scenes.new("Pennsylvania 6755")
bpy.context.window.scene = s
groups = collections.defaultdict(list)


def push(k, V, F, C):
    groups[k].append((V, F, C))


def mono(k, V, F, c=(17, 17, 17)):
    push(k, V, F, [tuple(x / 255 for x in c)] * len(V))


before = 0
for o in src.objects:
    if o.type != "MESH" or o.get("Transparency", 0) > 0:
        continue
    m = o.data
    before += len(m.polygons)
    bm = bmesh.new()
    bm.from_mesh(m)
    bm.transform(o.matrix_world)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.00015)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.017, verts=list(bm.verts), edges=list(bm.edges))
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.verts.index_update()
    k = "Glass" if o.get("Transparency", 0) > 0 else o.get("Material", "steel").title()
    if k in ("Metal", "Smoothplastic"):
        k = ("Tender" if int(o.name.split("_")[1]) < 105 else "Engine") + " " + k
    c = tuple(x / 255 for x in ast.literal_eval(o["Color"]))
    layer = bm.verts.layers.float_color.active
    push(
        k,
        [tuple(v.co) for v in bm.verts],
        [tuple(v.index for v in f.verts) for f in bm.faces],
        [tuple(v[layer])[:3] if layer else c for v in bm.verts],
    )
    bm.free()
total = 0
for k, L in groups.items():
    L.sort(key=lambda a: a[0][0][1])
    count = 0
    while L:
        V = []
        F = []
        C = []
        while L and len(F) + len(L[-1][1]) < 14500:
            v, f, c = L.pop()
            off = len(V)
            V.extend(v)
            C.extend(c)
            F.extend([tuple(i + off for i in face) for face in f])
        assert V
        count += 1
        name = k + " %02d" % count
        me = bpy.data.meshes.new(name)
        me.from_pydata(V, [], F)
        me.update()
        ob = bpy.data.objects.new(name, me)
        s.collection.objects.link(ob)
        attr = me.color_attributes.new(name="Color", type="BYTE_COLOR", domain="POINT")
        for a, c in zip(attr.data, C):
            a.color_srgb = (*c, 1)
        me.set_sharp_from_angle(angle=math.radians(36))
        for p in me.polygons:
            p.use_smooth = True
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        bs = nt.nodes.get("Principled BSDF")
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        nt.links.new(vc.outputs[0], bs.inputs["Base Color"])
        bs.inputs["Roughness"].default_value = 0.43
        if "Metal" in k:
            bs.inputs["Metallic"].default_value = 0.33
        if k == "Glass":
            bs.inputs["Alpha"].default_value = 0.36
            mat.surface_render_method = "BLENDED"
        if k == "Neon":
            nt.links.new(vc.outputs[0], bs.inputs["Emission Color"])
            bs.inputs["Emission Strength"].default_value = 1.5
        me.materials.append(mat)
        total += len(me.loop_triangles)
print(before, total, [(o.name, len(o.data.loop_triangles)) for o in s.objects])
