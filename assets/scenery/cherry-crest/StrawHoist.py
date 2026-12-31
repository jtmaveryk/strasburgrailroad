import bpy, math, json, os, random
from mathutils import Vector
from math import sin, cos, pi

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)


bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(9)
src = open("Show.py").read()
exec(
    src[src.index("def reset") : src.index("import numpy")]
    + src[src.index("def B(") : src.index("def label")]
)
colors = "926c46 a17b51 88603d 795536 60442e 393838 272627 938e83 b6afa0 943530 6c2823 256963 497057 b38235 523f64 ccc4ad 614336 464d50".split()
mats = []
for c in colors:
    m = bpy.data.materials.new(c)
    m.diffuse_color = tuple((j / 255) ** 2.2 for j in bytes.fromhex(c)) + (1,)
    mats.append(m)
reset()


def save(name):
    me = bpy.data.meshes.new(name)
    me.from_pydata(pts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for m in mats:
        me.materials.append(m)
    for p, i in zip(me.polygons, ids):
        p.material_index = i
    me.calc_loop_triangles()
    vs = "".join("%04x" % round(v * 1500 + 32768) for x, y, z in pts for v in (x, z, -y))
    ts = "".join("%04x%04x%04x%02x" % (*t.vertices, t.material_index) for t in me.loop_triangles)
    print(name, len(pts), len(ts) // 11)
    json.dump([colors, vs, ts], open("geometry/" + name + ".pack", "w"))
    reset()


def beam(a, b, r, k=0, d=None):
    rod(a, b, r, k, 4, d)


def panel(x, X, y, Y, z, l, r, k):
    i = len(pts)
    for yy in [y, Y]:
        pts.extend([(x, yy, z), (X, yy, z), (X, yy, r), (x, yy, l)])
    for f in [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]:
        face([i + j for j in f], k)


def textmesh(label, x, z, w, h):
    bpy.ops.object.text_add()
    o = bpy.context.object
    o.data.body = label
    o.data.font = bpy.data.fonts.load(_font_dir + "impact.ttf")
    o.data.resolution_u = 3
    o.data.extrude = 0.024
    o.data.space_character = 1.09
    bpy.ops.object.convert(target="MESH")
    me = o.data
    me.calc_loop_triangles()
    n = len(pts)
    a, b, c = [(min(v.co[i] for v in me.vertices) + max(v.co[i] for v in me.vertices)) / 2 for i in range(3)]
    for v in me.vertices:
        u, t, d = v.co
        pts.append((x + (u - a) * w / o.dimensions.x, -0.136 - d, z + (t - b) * h / o.dimensions.y))
    for t in me.loop_triangles:
        face([n + j for j in t.vertices], 15)
    bpy.data.objects.remove(o, do_unlink=True)


def top(x):
    return 14.55 - abs(x) * 0.31 - max(0, abs(x) - 5) * 0.88


for i in range(32):
    a = -8 + i * 0.5
    b = a + 0.498
    for y, z in [(-3.42, 8.75), (3.38, -0.44)]:
        panel(a, b, y, y + 0.21, z, top(a), top(b), random.choice([0, 1, 2, 2, 3]))
for s in [-1, 1]:
    for j in range(13):
        B(s * 7.98, -3 + j * 0.5, 4.46, 0.21, 0.497, 9.93, random.choice([0, 2, 3]))
    for y in [-3.55, 3.32]:
        B(7.83 * s, y, 4.48, 0.56, 0.52, 9.94, 2)
        beam((7.83 * s, y, 6.95), (5.93 * s, y, 8.97), 0.195, 0)
    for a, b in [(0, 5), (5, 8.43)]:
        for y in [-3.85, 0, 3.85]:
            beam((s * a, y, top(a)), (s * b, y, top(b)), 0.22, 2, 0.24)
        beam((s * a, 0, top(a) + 0.22), (s * b, 0, top(b) + 0.22), 4.06, 17, 0.096)
        for i in range(8):
            x = a + (b - a) * i / 8
            B(s * x, 0, top(x) + 0.352, 0.069, 8.13, 0.105, 5)
    B(s * 8.35, 0, top(8.35), 0.21, 8.06, 0.39, 2)
    B(s * 4, 0, 8.81, 0.35, 7.05, 0.37, 3)
    B(0, s * 3.48, 8.83, 16.1, 0.48, 0.48, 2)
    for j in range(2 if s > 0 else 0):
        B(0, s * 3.1, 5.8 + j * 1.7, 15.8, 0.21, 0.24, 4)
B(0, -3.54, 4.27, 0.54, 0.56, 9.56, 0)
for s in [-1, 1]:
    beam((0, -3.55, 6.93), (s * 1.86, -3.55, 8.88), 0.185, 2)
    x = s * 4
    B(x, -3, 13.66, 0.54, 9.6, 0.54, 2)
    B(x, -5.78, 13.93, 0.71, 4.16, 0.09, 17)
    beam((x, -3.51, 12.18), (x, -5.33, 13.55), 0.148, 3)
    B(x, -3.59, 13, 0.65, 0.42, 1.65, 2)
for x in [-7.83, 0, 7.83]:
    B(x, -4.38, 2.14, 0.49, 0.51, 5.27, 0)
    B(x, -3.99, 4.32, 0.33, 1, 0.32, 2)
for z in [0.5, 2.48, 4.39]:
    rod((-8.08, -4.68, z), (8.08, -4.68, z), 0.157, 0, 10)
B(0, 0, -0.11, 16.13, 7.73, 1.12, 4)
for j in range(10):
    B(0, -3.47 + j * 0.775, 0.47, 16.1, 0.77, 0.12, 3 if j % 3 else 2)
save("HoistBarn")


def pulley(x, y, z):
    rod((x - 0.17, y, z), (x + 0.17, y, z), 0.35, 7, 14)
    for s in [-1, 1]:
        rod((x + s * 0.17, y, z), (x + s * 0.23, y, z), 0.415, 5, 14)
        B(x + s * 0.26, y, z + (-0.27 if z < 6 else 0.27), 0.083, 0.42, 0.94, 5)
    rod((x - 0.36, y, z), (x + 0.36, y, z), 0.108, 8, 8)


for s in [-1, 1]:
    x = 4 * s
    for y, z in [(-7.23, 12.72), (-1.35, 8.01)]:
        pulley(x, y, z)
        B(x, y, z + (-0.7 if z < 6 else 0.7), 0.59, 0.45, 0.19, 5)
        if z > 6:
            rod((x, y, z + 0.71), (x, y, z + 0.86), 0.11, 5)
    rod((x, -7.24, 13.04), (x, -3.42, 13.04), 0.068, 11)
    rod((x, -3.25, 13.04), (x, -1.35, 8.35), 0.064, 11)
    for u in [-0.31, 0.31]:
        rod((x, -1.35 + u, 8.03), (x, -1.35 + u, 5.55), 0.066, 4)
    pulley(x, -1.35, 5.56)
    rod((x, -1.35, 5.58), (x, -1.35, 4.95), 0.08, 5)
    B(x, 0, 0.87, 5.01, 3.14, 0.29, 11)
    for u in [-1.52, 1.52]:
        for j in [-1, 1]:
            B(x + u, j * 1.44, 2.57, 0.168, 0.088, 3.18, 4)
            rod((x + u, j * 1.44, 4.14), (x, -1.35, 4.99), 0.055, 5)
        B(x + u, 0, 4.12, 0.168, 2.96, 0.085, 4)
        B(x + u, 0, 0.65, 0.28, 3.14, 0.24, 11)
    for z in [0.5, 2.48, 4.39]:
        for xx in [0, 7.83 * s]:
            rod((xx, -4.65, z), (xx, -4.89, z), 0.082, 5, 8)
    # pull rope, through the sheave and down to the grass
    points = [(x, -7.23 - 0.34 * sin(i * pi / 10), 12.72 + 0.34 * cos(i * pi / 10)) for i in range(6)]
    points += [(x + 0.32 * s * i / 12, -7.57 - 0.21 * i, 12.72 - 1.01 * i) for i in range(1, 13)]
    points += [(x + 0.32 * s, -10.25, 0.25), (x + 0.38 * s, -10.52, 0.09)]
    points += [(x + s * (0.38 + 0.49 * sin(i * 0.55)), -10.52 - 0.31 * i, 0.085) for i in range(1, 13)]
    for a, b in zip(points, points[1:]):
        rod(a, b, 0.082, 11, 8)
    for j in [8, 13]:
        a, b = map(Vector, points[j : j + 2])
        for i in range(5):
            rod(a.lerp(b, i * 0.066), a.lerp(b, (i + 1) * 0.066), 0.125 + 0.044 * sin(i * pi / 4), 11, 9)
save("HoistRigging")


def sign(x, y, z, w, h, title, logo):
    B(x, y, z, w, 0.12, h, 15)
    B(x, y - 0.07, z, w - 0.13, 0.04, h - 0.12, 9)
    n = len(pts)
    textmesh(title, x + (0.48 if logo else 0), z, w - (1.48 if logo else 0.35), h * 0.64)
    for i in range(n, len(pts)):
        a, b, c = pts[i]
        pts[i] = (a, y + b + 0.026, c)
    if logo:
        a = x - w / 2 + 0.63
        rod((a - 0.08, y - 0.23, z + 0.33), (a + 0.08, y - 0.23, z - 0.19), 0.16, 13, 9)
        for s in [-1, 1]:
            rod((a + 0.03, y - 0.25, z - 0.41), (a + 0.33 * s, y - 0.25, z + 0.11), 0.08, 12)
    for j in [-1, 1]:
        rod((x + j * (w / 2 - 0.13), y - 0.1, z), (x + j * (w / 2 - 0.13), y - 0.14, z), 0.034, 7)


sign(0, -3.475, 10.22, 9.55, 1.85, "Straw Bale Hoist", True)
for s in [-1, 1]:
    sign(4 * s, -4.88, 4.37, 4.76, 0.72, ("6:1" if s < 0 else "4:1") + "  Pulley Ratio", False)
save("HoistSigns")
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/StrawHoist.blend"))
