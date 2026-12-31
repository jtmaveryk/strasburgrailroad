from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, bmesh, math, ast, collections, os
from mathutils import Vector, Matrix
from math import sin, cos, pi

d = str(_scratch) + "/"
src = bpy.data.scenes["5711 workshop"]
s = bpy.data.scenes.new("Pennsylvania 5711")
bpy.context.window.scene = s
groups = collections.defaultdict(list)


def push(k, V, F, C):
    groups[k].append((V, F, C))


def mono(k, V, F, c=(17, 17, 17)):
    push(k, V, F, [tuple(x / 255 for x in c)] * len(V))


before = 0
for o in src.objects:
    if (
        o.type != "MESH"
        or o.get("Transparency", 0) > 0
        or o.get("Material") in ("plastic", "neon")
        or o.get("Color") == "(163, 162, 165)"
    ):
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
    L.sort(key=lambda a: a[0][0][2])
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
        me.validate()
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
import bpy, math

s = bpy.context.scene
for o in s.objects:
    if o.type != "MESH" or len(o.data.polygons) < 1300 or "Drivers" in o.name:
        continue
    bpy.context.view_layer.objects.active = o
    mod = o.modifiers.new("Simplify", "DECIMATE")
    mod.ratio = 0.4
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.set_sharp_from_angle(angle=math.radians(35))
print(sum(len(o.data.loop_triangles) for o in s.objects if o.type == "MESH"))
import bpy, math
from mathutils import Vector

s = bpy.context.scene
s.render.engine = "BLENDER_WORKBENCH"
sh = s.display.shading
sh.light = "STUDIO"
sh.color_type = "VERTEX"
sh.show_cavity = True
sh.cavity_type = "WORLD"
sh.show_specular_highlight = True
s.world = bpy.data.worlds.new("Slate")
s.world.color = (0.22, 0.25, 0.29)
s.view_settings.view_transform = "Standard"
s.view_settings.exposure = 1
ca = bpy.data.cameras.new("Review")
ob = bpy.data.objects.new("Review", ca)
s.collection.objects.link(ob)
s.camera = ob
ca.type = "ORTHO"
ca.ortho_scale = 150
ob.location = (23, 41, 100)
ob.rotation_euler = (
    Matrix.Rotation(math.pi / 2, 4, "Y")
    @ Vector((-100, -41, 23)).to_track_quat("-Z", "Y").to_matrix().to_4x4()
).to_euler()
s.render.resolution_x = 1300
s.render.resolution_y = 480
s.render.resolution_percentage = 100
s.render.filepath = str(_scratch / "test.png")
bpy.ops.render.render(write_still=True)
