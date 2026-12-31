import os

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)
from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, bmesh, math, ast, collections, os
from mathutils import Vector, Matrix
from math import sin, cos, pi

d = str(_scratch) + "/"
src = bpy.data.scenes["1361 workshop"]
s = bpy.data.scenes.new("Pennsylvania 1361")
bpy.context.window.scene = s
groups = collections.defaultdict(list)


def push(k, V, F, C):
    groups[k].append((V, F, C))


def mono(k, V, F, c=(17, 17, 17)):
    push(k, V, F, [tuple(x / 255 for x in c)] * len(V))


before = 0
for o in src.objects:
    if o.type != "MESH" or o.get("Material") == "plastic":
        continue
    m = o.data
    before += len(m.polygons)
    bm = bmesh.new()
    bm.from_mesh(m)
    bm.transform(o.matrix_world)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.00015)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.005, verts=list(bm.verts), edges=list(bm.edges))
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
for x in [-3.466, 3.48]:
    for y in [8.306, 14.8, 21.302]:

        def wheel(P, F):
            mono("Drivers", [(x + a, y + b, -3.95 + c) for a, b, c in P], F)

        for r, R, w in [(2.65, 3, 0.375), (0.01, 0.69, 0.4)]:
            n = 48
            wheel(
                [
                    (a, t * cos(i * 2 * pi / n), t * sin(i * 2 * pi / n))
                    for i in range(n)
                    for a, t in [(-w, r), (-w, R), (w, R), (w, r)]
                ],
                [
                    (4 * i + j, 4 * ((i + 1) % n) + j, 4 * ((i + 1) % n) + (j + 1) % 4, 4 * i + (j + 1) % 4)
                    for i in range(n)
                    for j in range(4)
                ],
            )
        for i in range(18):
            t = i * pi / 9
            wheel(
                [
                    (a, b * cos(t) - c * sin(t), b * sin(t) + c * cos(t))
                    for a in [-0.17, 0.17]
                    for b, c in [(0.53, -0.14), (2.72, -0.085), (2.72, 0.085), (0.53, 0.14)]
                ],
                [(3, 2, 1, 0), (4, 5, 6, 7)] + [(j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j) for j in range(4)],
            )


def label(txt, center, right, width, height, color=(239, 184, 56)):
    f = bpy.data.curves.new("Lettering", "FONT")
    f.body = txt
    f.align_x = "CENTER"
    f.align_y = "CENTER"
    f.resolution_u = 3
    f.space_character = 1.16
    font = _font_dir + ("timesbd.ttf" if len(txt) > 4 else "arialbd.ttf")
    if os.path.exists(font):
        f.font = bpy.data.fonts.load(font, check_existing=True)
    ob = bpy.data.objects.new("Type", f)
    s.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    V = [v.co.copy() for v in me.vertices]
    F = [tuple(p.vertices) for p in me.polygons]
    lo = [min(v[i] for v in V) for i in range(2)]
    hi = [max(v[i] for v in V) for i in range(2)]
    mono(
        "Numbers and lettering",
        [
            Vector(center)
            + Vector(right) * width * ((v.x - lo[0]) / (hi[0] - lo[0]) - 0.5)
            + Vector((0, 0, height * ((v.y - lo[1]) / (hi[1] - lo[1]) - 0.5)))
            for v in V
        ],
        F,
        color,
    )
    bpy.data.objects.remove(ob, do_unlink=True)


for side in [-1, 1]:
    label("PENNSYLVANIA", (0.04 + side * 5.035, -22.5, -0.05), (0, side, 0), 15.4, 1.05)
    label("1361", (0.04 + side * 4.47, -2.91, 0.22), (0, side, 0), 3.04, 1.05)
    label("1361", (0.04 + side * 0.525, 33.04, 6.32), (0, side, 0), 1.04, 0.44, (12, 12, 12))
label("1361", (0.04, 33.21, 2.47), (-1, 0, 0), 0.93, 0.31)
label("1361", (0.15, -34.87, 0.24), (1, 0, 0), 2, 0.68)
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
