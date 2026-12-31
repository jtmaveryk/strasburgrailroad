import bpy, math, json, os, numpy as np
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
v = []
f = []
uv = []
for i in range(19):
    for j in range(13):
        u = i / 6
        t = j / 6
        a, b = sin(u * pi) ** 2, sin(t * pi) ** 2
        z = (
            12.6
            - 1.12 * a
            - 0.88 * b
            - 0.85 * a * b
            + 0.15 * cos(u * pi) * sin(t * pi)
            + 0.09 * sin(8 * u + 3 * t) * a
        )
        v.append((22 * u - 33, 20 * t - 20, z + 0.05 * (20 * t - 20)))
        uv.append((u, t))
        q = len(v) - 1
        if i * j:
            f.append((q - 14, q - 1, q, q - 13))
me = bpy.data.meshes.new("Draped shade")
me.from_pydata(v, [], f)
me.update()
ob = bpy.data.objects.new("Grove shade cloth", me)
bpy.context.collection.objects.link(ob)
layer = me.uv_layers.new()
for l in me.loops:
    layer.data[l.index].uv = uv[l.vertex_index]
for p in me.polygons:
    p.use_smooth = True
n = 512
y, x = np.mgrid[0:n, 0:n]
edge = np.minimum.reduce([x, y, n - 1 - x, n - 1 - y])
weave = (x % 6 < 2) | (y % 5 < 2)
seam = (edge < 5) | (abs(x - 256) < 2)
val = (
    43
    + 4 * np.sin(y * 0.21 + np.sin(x / 44))
    + 5 * np.cos(x * 0.11 + np.sin(y / 32))
    + np.random.default_rng(1).normal(0, 3, x.shape)
)
rgba = np.stack([val, val + 1, val + 2, np.where(seam, 253, np.where(weave, 223, 47))], -1).astype("uint8")
rgba[seam, :3] = 22
im = bpy.data.images.new("Charcoal woven shade", n, n, alpha=True)
im.pixels.foreach_set((rgba / 255).astype("float32").ravel())
im.filepath_raw = os.path.abspath("textures/GroveShade.png")
im.file_format = "PNG"
im.save()
im.pack()
m = bpy.data.materials.new("Charcoal mesh")
m.use_nodes = True
m.blend_method = "HASHED"
node = m.node_tree.nodes.new("ShaderNodeTexImage")
node.image = im
node.location = (-550, 250)
for s, d in [("Color", "Base Color"), ("Alpha", "Alpha")]:
    m.node_tree.links.new(node.outputs[s], m.node_tree.nodes.get("Principled BSDF").inputs[d])
me.materials.append(m)
me.calc_loop_triangles()
mid = (max(p[2] for p in v) + min(p[2] for p in v)) / 2
json.dump(
    [
        mid,
        [[round(x, 4), round(z - mid, 4), -y, *uv[i]] for i, (x, y, z) in enumerate(v)],
        [list(t.vertices) for t in me.loop_triangles],
    ],
    open("geometry/GroveShade.json", "w"),
)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/GroveShade.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.abspath("exports/GroveShade.glb"), export_format="GLB")
