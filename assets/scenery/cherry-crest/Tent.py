import os
import bpy, math, json

bpy.ops.wm.read_factory_settings(use_empty=True)
vs = []
fs = []
N = 48
M = 24
for i in range(N + 1):
    for j in range(M + 1):
        x = i * 72 / N - 36
        y = j * 32 / M - 16
        a = max(0, 1 - abs(y) / 16)
        b = min(1, (36 - abs(x)) / 12)
        d = min(abs(x - k) for k in [-24, 0, 24])
        z = (
            11
            + 7 * (a * b) ** 1.55
            + 4 * max(0, 1 - math.hypot(d / 12, y / 16)) ** 2.15
            - 0.19 * (math.sin(x * math.pi / 9) ** 2 * (1 - a) + math.sin(y * math.pi / 8) ** 2 * (1 - b))
        )
        vs.append((x, y, z))
        if i * j:
            k = len(vs) - 1
            fs.append((k - M - 2, k - 1, k, k - M - 1))
me = bpy.data.meshes.new("Tensioned vinyl")
me.from_pydata(vs, [], fs)
me.update()
ob = bpy.data.objects.new("Barn Yard | Triple peak", me)
bpy.context.collection.objects.link(ob)
uv = me.uv_layers.new()
for p in me.polygons:
    p.use_smooth = True
    for l in p.loop_indices:
        x, y, z = vs[me.loops[l].vertex_index]
        uv.data[l].uv = (x / 72 + 0.5, y / 32 + 0.5)
mat = bpy.data.materials.new("Ivory PVC")
mat.diffuse_color = (0.94, 0.93, 0.88, 1)
mat.roughness = 0.65
mat.use_backface_culling = False
me.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/BarnYardTent.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.abspath("exports/BarnYardTent.glb"), export_format="GLB")
json.dump([round(z, 3) for x, y, z in vs], open("geometry/tentZ.json", "w"))
