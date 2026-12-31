import bpy, math, json, os
from mathutils import Vector
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
colors = [
    "b69870",
    "614933",
    "383632",
    "c7a066",
    "98352c",
    "ad2633",
    "912633",
    "24505a",
    "c49b74",
    "713e59",
    "1c4944",
]
mats = []
for i, c in enumerate(colors):
    m = bpy.data.materials.new("Finish %02d" % i)
    m.diffuse_color = tuple((j / 255) ** 2.2 for j in bytes.fromhex(c)) + (1,)
    m.roughness = 0.8
    mats.append(m)


def reset():
    global pts, faces, ids
    pts = []
    faces = []
    ids = []


def face(f, k):
    faces.append(f)
    ids.append(k)


def rod(a, b, r, k=0, n=6, d=None):
    a, b = Vector(a), Vector(b)
    v = (b - a).normalized()
    u = v.cross(Vector((0, 0, 1)) if abs(v.z) < 0.99 else Vector((1, 0, 0))).normalized()
    w = v.cross(u)
    base = len(pts)
    for q in (a, b):
        for i in range(n):
            t = (i + 0.5) * 2 * pi / n
            f = 1.41421356 if n == 4 else 1
            pts.append(q + f * (r * cos(t) * u + (d or r) * sin(t) * w))
    for i in range(n):
        j = (i + 1) % n
        face([base + i, base + j, base + j + n, base + i + n], k)
    face([base + i for i in reversed(range(n))], k)
    face([base + n + i for i in range(n)], k)


def patch(fn, n, m, k):
    base = len(pts)
    for i in range(n + 1):
        for j in range(m + 1):
            pts.append(Vector(fn(i / n, j / m)))
            q = len(pts) - 1
            if i * j:
                face([q - m - 2, q - 1, q, q - m - 1], k)


def save(name):
    me = bpy.data.meshes.new(name)
    me.from_pydata(pts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for m in mats:
        me.materials.append(m)
    uv = me.uv_layers.new()
    for p, k in zip(me.polygons, ids):
        p.material_index = k
        for l in p.loop_indices:
            x, y, z = pts[me.loops[l].vertex_index]
            uv.data[l].uv = ((k + 0.5) / 12 + 0.037 * sin((x + y) * 0.6), z * 0.05 + 0.05)
    me.calc_loop_triangles()
    center = sum((Vector(q) for q in ob.bound_box), Vector()) / 8

    def xyz(q):
        return [round(v, 3) for v in (q.x, q.z, -q.y)]

    data = [
        xyz(center),
        [xyz(v - center) for v in pts],
        [[a + 1, b + 1, c + 1, ids[t.polygon_index]] for t in me.loop_triangles for a, b, c in [t.vertices]],
    ]
    json.dump(data, open("geometry/" + name + ".json", "w"), separators=(",", ":"))
    return ob


reset()


def height(x):
    return 13.65 + 0.95 * (x / 19) ** 2


for s in [-1, 1]:
    y = 3 * s
    for x in [-18, -6, 6, 18]:
        rod((x, y, -1.6), (x, y, height(x)), 0.29, 0, 4)
        rod((x, y, height(x) - 0.57), (x, y, height(x) - 0.34), 0.32, 1, 4)
        rod((x, y - 0.34, height(x) - 0.06), (x, y + 0.34, height(x) - 0.06), 0.095, 2)
    for x in range(-21, 21, 3):
        rod((x, y, height(x)), (x + 3, y, height(x + 3)), 0.23, 0, 4, 0.3)
for x in range(-18, 19, 12):
    rod((x, -3.25, height(x)), (x, 3.25, height(x)), 0.23, 1, 4)
for x in [-15, -9, -3, 3, 9, 15]:
    rod((x, -3, height(x) - 0.14), (x, 3, height(x) - 0.14), 0.16, 1, 4)
    rod((x, 0, height(x) - 0.5), (x, 0, height(x)), 0.14, 2)
patch(lambda a, b: (42 * a - 21, 6.6 * b - 3.3, height(42 * a - 21) + 0.32 - 0.18 * sin(pi * b)), 14, 4, 2)
rod((-4.9, -3.36, 12.9), (4.9, -3.36, 12.9), 0.12, 4, 4, 1.27)
for z in (11.6, 14.2):
    rod((-5, -3.36, z), (5, -3.36, z), 0.16, 3, 4, 0.075)
for x in [-4.86, 4.86]:
    rod((x, -3.36, 11.6), (x, -3.36, 14.2), 0.09, 3, 4)
save("HammockFrame")
reset()


def cloth(a, b):
    u = 2 * a - 1
    return (
        u * (1.38 + 0.18 * b),
        -1.62 + 3.02 * b,
        1.1
        + 1.12 * u * u
        + 2.93 * b**3
        + 0.49 * (1 - b) ** 6
        - 0.78 * u * u * b**3
        + 0.042 * cos(15 * u) * sin(pi * b),
    )


patch(cloth, 16, 12, 5)
for s in [0, 1]:
    for i in range(12):
        rod(cloth(s, i / 12), cloth(s, (i + 1) / 12), 0.052, 5, 5)
    for i in range(16):
        rod(cloth(i / 16, s), cloth((i + 1) / 16, s), 0.046, 5, 5)
seat = save("Sling")
for i, x in enumerate([-15, -9, -3, 3, 9, 15]):
    o = seat if not i else seat.copy()
    if i:
        bpy.context.collection.objects.link(o)
    o.location.x = x
    o.material_slots[5].link = "OBJECT"
    o.material_slots[5].material = mats[5 + i]
reset()
rod((-1.94, 0, 4.65), (1.94, 0, 4.65), 0.092, 3, 8)
for s in [-1, 1]:
    a = (s * 1.76, 0, 4.65)
    rod(a, (0, 0, 7), 0.045, 1)
    rod((s * 1.75, 0, 4.65), (s * 1.87, 0, 4.65), 0.14, 1)
    for j in [0, 0.38, 0.68, 1]:
        rod(a, cloth((s + 1) / 2, j), 0.034, 1, 5)
rod((0, 0, 6.85), (0, 0, 7.17), 0.116, 2)
rig = save("Suspension")
for i, x in enumerate([-15, -9, -3, 3, 9, 15]):
    o = rig if not i else rig.copy()
    if i:
        bpy.context.collection.objects.link(o)
    o.location.x = x
reset()
for x in [-15, -9, -3, 3, 9, 15]:
    rod((x, 0, 7.1), (x, 0, height(x) - 0.32), 0.052, 1, 6)
save("Hangers")
for z, t, size in [(13.43, "HANGIN' OUT AT", 0.89), (12.4, "CHERRY CREST ADVENTURE FARM", 0.57)]:
    bpy.ops.object.text_add(location=(0, -3.5, z), rotation=(pi / 2, 0, 0))
    d = bpy.context.object.data
    d.body = t
    d.align_x = "CENTER"
    d.align_y = "CENTER"
    d.size = size
    d.extrude = 0.009
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/Hammocks.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.abspath("exports/Hammocks.glb"), export_format="GLB")
