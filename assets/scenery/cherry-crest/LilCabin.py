import bpy, math, json, os
from mathutils import Vector
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
colors = ["a55e30", "b2723d", "704125", "d39a59", "66765f", "435342", "a93529", "51331d"]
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
            uv.data[l].uv = ((k + 0.5) / 8 + 0.05 * sin((x + y) * 0.6), z * 0.05 + 0.05)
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


def box(x, y, z, w, d, h, k):
    rod((x - w / 2, y, z), (x + w / 2, y, z), d / 2, k, 4, h / 2)


box(0, 0, -0.08, 5.3, 5.3, 0.62, 2)
for i in range(15):
    z = 0.48 + i * 0.51
    box(0, 2.4, z, 5, 0.29, 0.505, i % 2)
    for s in [-1, 1]:
        box(s * 2.38, 0, z, 0.29, 4.85, 0.505, (i // 3) % 2)
for s in [-1, 1]:
    for y in [-2.44, 2.44]:
        box(2.4 * s, y, 4.06, 0.39, 0.39, 7.97, 2)
    box(s * 2.03, -2.4, 3.85, 0.41, 0.35, 7.52, 1)
    box(s * 1.83, -2.55, 3.83, 0.2, 0.2, 7.36, 3)
    rod((s * 1.82, -2.56, 7.04), (s * 1.07, -2.56, 7.63), 0.12, 3, 4)
box(0, -2.49, 7.76, 4.8, 0.32, 0.42, 1)
for y in [-2.41, 2.41]:
    for i in range(6):
        box(0, y, 8.11 + i * 0.29, 4.9 - i * 0.83, 0.29, 0.287, i % 2)
for s in [-1, 1]:
    for i in range(5):
        x = s * (2.64 - i * 0.58)
        z = 9.89 - abs(x) * 0.71
        rod(
            (x + s * 0.34, -2.94, z - 0.18), (x - s * 0.34, -2.94, z + 0.18), 2.94, 4, 4, 0.092
        ) if False else None
        rod((x + s * 0.34, 0, z - 0.18), (x - s * 0.34, 0, z + 0.18), 2.94, 4, 4, 0.092)
        box(x + s * 0.32, 0, z - 0.232, 0.11, 5.9, 0.12, 5)
    for y in [-2.85, 2.85]:
        rod((0, y, 9.81), (s * 3, y, 7.68), 0.112, 5, 4, 0.135)
box(0, 0, 9.98, 0.31, 6, 0.19, 5)
save("CabinShell")
reset()
for i in range(6):
    box(0, -1.98 + i * 0.73, 0.247, 4.5, 0.72, 0.09, 1)
for s in [-1, 1]:
    box(s * 1.88, 0.51, 3.28, 0.18, 3.4, 6, 7)
    for j in range(5):
        x = s * (1.65 - 0.185 * j)
        rod(
            (x, -0.85 + 0.42 * j, 0.28),
            (x, -0.28 + 0.45 * j, 5.92 - 0.57 * j),
            0.082,
            6 if j < 2 else 3,
            4,
            0.45,
        )
for j in range(3):
    box(0, 1.42, 1.34 + 1.74 * j, 2.12, 1.4, 0.15, 2)
    for k in range(3):
        for r in range(3):
            box((k - 1) * 0.54, 1.34, 1.61 + 1.74 * j + r * 0.32, 0.49, 1.24, 0.3, 3 if (k + r) % 2 else 1)
for i in range(3):
    z = 0.47 + i * 0.34
    for s in [-1, 1]:
        box(0, -1.42 + s * 0.58, z, 2.42, 0.13, 0.3, 6)
        box(s * 1.15, -1.42, z, 0.13, 1.14, 0.3, 6)
for k in range(7):
    rod((-0.88 + 0.285 * k, -1.39, 0.39), (-0.92 + 0.29 * k, -1.5, 1.44 + 0.2 * sin(k * 4)), 0.12, 3, 4)
save("CabinKit")
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/LilCabin.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.abspath("exports/LilCabin.glb"), export_format="GLB")
