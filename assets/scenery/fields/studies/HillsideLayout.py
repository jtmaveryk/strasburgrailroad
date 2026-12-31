import bpy, json, math
from pathlib import Path
from mathutils import Vector
from math import pi

root = Path(__file__).resolve().parent
plan = json.load(open(root / "HillsidePlan.json"))
sc = bpy.context.scene
# Height approximation for the soil underlay only, sampled from the live terrain grids.
grids = [json.load(open(root / f"HillsideShape{i}.json"))["g"] for i in range(1, 4)]


def terrain(x, z):
    weights = []
    for g, f in zip(grids, plan["fields"]):
        cx, cz = f["center"]
        a = (x - cx) / 8 + (len(g[0]) - 1) / 2
        b = (z - cz) / 8 + (len(g) - 1) / 2
        i = max(0, min(len(g[0]) - 1, round(a)))
        j = max(0, min(len(g) - 1, round(b)))
        h = g[j][i] * 0.01
        if h > -150:
            weights.append(((a - i) ** 2 + (b - j) ** 2, h))
    return min(weights)[1] - 0.48 if weights else 28


def surface(label, verts, faces, c1, c2):
    m = bpy.data.meshes.new(label)
    m.from_pydata(verts, [], faces)
    m.update()
    o = bpy.data.objects.new(label, m)
    sc.collection.objects.link(o)
    mat = bpy.data.materials.new(label)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    link = mat.node_tree.links.new
    tex = nodes.new("ShaderNodeTexNoise")
    coord = nodes.new("ShaderNodeTexCoord")
    tex.inputs["Scale"].default_value = 0.2
    link(coord.outputs["Object"], tex.inputs["Vector"])
    mix = nodes.new("ShaderNodeMixRGB")
    mix.inputs[1].default_value = (*c1, 1)
    mix.inputs[2].default_value = (*c2, 1)
    link(tex.outputs["Fac"], mix.inputs[0])
    link(mix.outputs[0], nodes.get("Principled BSDF").inputs[0])
    m.materials.append(mat)


v = []
f = []
n = 45
for x, a, b in plan["bounds"]:
    for j in range(n):
        z = a + (b - a) * j / (n - 1)
        k = len(v)
        v.append((-x, z, terrain(x, z)))
        if k >= n and j > 0:
            f.append((k - n - 1, k - n, k, k - 1))
surface("Surveyed soil", v, f, (0.058, 0.029, 0.014), (0.32, 0.192, 0.093))
surface(
    "Grass context",
    [(10200, 100, 5), (14000, 100, 5), (14000, 4000, 5), (10200, 4000, 5)],
    [(0, 1, 2, 3)],
    (0.034, 0.054, 0.012),
    (0.08, 0.132, 0.04),
)
cam = sc.camera
cam.location = (12410, 3030, 1610)
cam.rotation_euler = (Vector((12410, 2145, 40)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.location = (12410, 2145, 1600)
cam.rotation_euler = (0, 0, pi)
cam.data.ortho_scale = 2120
bpy.data.objects["Surveyed soil"].visible_shadow = False
sc.render.resolution_x = 1800
sc.render.resolution_y = 720
sc.cycles.samples = 5
sc.render.filepath = str(root / "HillsideLayout.png")
bpy.ops.render.render(write_still=True)
