import bpy, math, json, os
from mathutils import Vector
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
colors = ["b6b7aa", "5a5951", "ffcf35", "33302c", "884c2b", "6e3922", "a93529", "dad3bf"]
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


def pipe(points, r, k, n=8):
    base = len(pts)
    for j, p in enumerate(points):
        v = (Vector(points[min(len(points) - 1, j + 1)]) - Vector(points[max(j - 1, 0)])).normalized()
        u = Vector((1, 0, 0))
        w = v.cross(u)
        for i in range(n):
            t = i * 2 * pi / n
            pts.append(Vector(p) + r * (cos(t) * u + sin(t) * w))
        if j:
            for i in range(n):
                a = base + (j - 1) * n + i
                b = base + (j - 1) * n + (i + 1) % n
                face([a, b, b + n, a + n], k)


def arc(x, y, z, r, a, b, n):
    return [(x, y + r * cos(a + (b - a) * j / n), z + r * sin(a + (b - a) * j / n)) for j in range(n + 1)]


pipe(
    [(0, -0.3, 4.1)]
    + arc(0, -3.64, 3.25, 0.85, pi / 2, pi, 7)
    + arc(0, -3.64, 1.87, 0.85, pi, 1.5 * pi, 7)
    + [(0, -0.3, 1.02)],
    0.116,
    0,
    10,
)
box(0, -0.409, 2.56, 0.29, 0.08, 3.52, 1)
for z in [1.02, 4.1, 5.56]:
    rod((0, -0.32, z), (0, -0.6, z), 0.162, 1, 10)
for s in [-1, 1]:
    for j in [-1, 1]:
        a = (s * 0.18, -0.52 + j * 0.044, 5.56)
        b = (3 * s, -1.34 + j * 0.044, 3.04)
        pass
    rod((s * 0.14, -0.52, 5.56), (s * 0.39, -0.59, 5.34), 0.08, 3)
save("Guard")
reset()
for s in [-1, 1]:
    for j in [-1, 1]:
        rod((s * 2.82, -0.52 + j * 0.044, 5.56), (s * 0.34, -1.34 + j * 0.044, 3.04), 0.044, 2, 6)
for j in [-1, 1]:
    for s in [-1, 1]:
        rod((j * 0.31, -1.34 + s * 0.05, 3.04), (j * 0.55, -1.29 + s * 0.05, 3.24), 0.063, 3)
patch(
    lambda i, j: (
        (i - 0.5) * 0.88,
        -1.35 + (j - 0.5) * 0.58,
        2.65 + 1.52 * (i - 0.5) ** 2 + 0.68 * (j - 0.5) ** 2,
    ),
    8,
    4,
    3,
)
box(0, -1.36, 2.68, 0.38, 0.63, 0.08, 1)
save("Pouch")
reset()
for x in [-5.3, 5.3]:
    pipe(arc(x, 0, 1.81, 1.82, 0, 2 * pi, 40), 0.065, 3)
    for i in range(12):
        t = i * pi / 6
        rod((x, 0, 1.81), (x, 1.82 * sin(t), 1.81 + 1.82 * cos(t)), 0.029, 1, 5)
    rod((x - 0.2, 0, 1.81), (x + 0.2, 0, 1.81), 0.17, 3, 10)
    rod((x, -1.84, -0.02), (x, 1.84, -0.02), 0.065, 3)
    for s in [-1, 1]:
        rod((x, s * 1.81, -0.04), (x, s * 1.81, 1.81), 0.068, 3)
for x in [-5.08, 0, 5.08]:
    rod((x, -1.03, 1.39), (x, 0.85, 1.39), 0.09, 3)
    rod((x, 0.78, 1.39), (x, 1.32, 3.24), 0.09, 3)
for i in range(4):
    box(0, -0.78 + i * 0.44, 1.56, 10.34, 0.415, 0.16, 4 + i % 2)
for i in range(4):
    box(0, 0.755 + i * 0.12, 1.86 + i * 0.41, 10.34, 0.16, 0.385, 5 - i % 2)
    for x in [-4.88, 4.88]:
        rod((x, 0.62 + i * 0.12, 1.86 + i * 0.41), (x, 0.74 + i * 0.12, 1.86 + i * 0.41), 0.053, 3)
for s in [-1, 1]:
    rod((-5.1, 1.14 + s * 0.19, 2.47 + s * 0.72), (5.1, 1.14 - s * 0.19, 2.47 - s * 0.72), 0.044, 3)
save("WheelSeat")
for name in ["Guard", "Pouch", "WheelSeat"]:
    ob = bpy.data.objects[name]
    if name == "WheelSeat":
        ob.location = (0, -19, 0)
    else:
        ob.location.x = -18 if name == "Guard" else -15
        mod = ob.modifiers.new("Bays", "ARRAY")
        mod.use_relative_offset = False
        mod.use_constant_offset = True
        mod.constant_offset_displace = (6, 0, 0)
        mod.count = 7 if name == "Guard" else 6
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/GiantSlinger.blend"))
