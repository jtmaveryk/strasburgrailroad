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
colors = "926c46 a17b51 88603d 795536 60442e 393838 272627 938e83 b6afa0 943530 6c2823 35506a 497057 b38235 523f64 ccc4ad 614336 464d50".split()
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


def top(x):
    u = abs(x)
    return 15.1 - 0.38 * u if u <= 5.4 else 13.048 - 1.18 * (u - 5.4)


for i in range(30):
    a = -9 + i * 0.6
    b = a + 0.597
    panel(a, b, -0.18, 0.17, 8.5, top(a), top(b), random.choice([0, 1, 2, 2, 3]))
for z in [0.25, 3, 5.65, 8.45]:
    B(0, 0, z, 18.45, 0.48, 0.46, 0)
for x in [-4.8, 1.9]:
    B(x, 0, 2.87, 0.45, 0.49, 5.74, 1)
for s in [-1, 1]:
    for y in [0, 4]:
        B(9 * s, y, 4.14, 0.73, 0.74, 8.94, 0)
        beam((9 * s, y, 6.35), (6.92 * s, y, 8.45), 0.28, 2)
    B(s * 9, 2, 8.36, 0.66, 4.7, 0.5, 3)
    for y in [-6, 5.8]:
        B(s * 12, y, 2.09, 0.52, 0.55, 4.8, 2)
        for z in [0.52, 2.12, 3.8]:
            rod((s * 9, 0 if y < 0 else 4, z), (s * 12, y, z), 0.18, 3, 10)
    for z in [0.52, 2.12, 3.8]:
        rod((s * 9, 0, z), (s * 9, 4, z), 0.18, 3, 10)
    for a, b in [(0, 5.4), (5.4, 9.56)]:
        for y in [-0.51, 2, 4.47]:
            beam((s * a, y, top(a)), (s * b, y, top(b)), 0.24, 2, 0.23)
        beam((s * a, 2, top(a) + 0.205), (s * b, 2, top(b) + 0.205), 2.84, 5, 0.115)
        for j in range(9):
            x = a + (b - a) * j / 9
            B(s * x, 2, top(x) + 0.36, 0.085, 5.67, 0.11, 6)
B(0, 4, 8.44, 18.4, 0.55, 0.54, 3)
B(0, 4, 13, 10.95, 0.34, 0.34, 3)
B(0, 4, 14.02, 0.32, 0.32, 2.07, 2)
B(-1.5, -0.69, 3.24, 3.7, 1.68, 0.38, 2)
for x in [-3, -0.1]:
    beam((x, 0, 2), (x, -1.32, 3.1), 0.105, 3)
save("MusicTimber")
# Cast iron, enamel, chrome
for x in [-8.99, 9]:
    for z in [0.55, 5.65, 8.4]:
        B(x, -0.39, z, 0.71, 0.07, 0.64, 5)
        for u in [-0.21, 0.21]:
            rod((x + u, -0.43, z), (x + u, -0.49, z), 0.064, 7)
for x in [-3.6, -1.2, 1.2, 3.6]:
    rod((x, -0.43, top(x) - 0.35), (x, -0.43, top(x) - 0.16), 0.19, 7, 12)
for i in range(8):
    x = -8.26 + i * 0.415
    rod((x, -0.38, 2.27 - i * 0.175), (x, -0.38, 5.46), 0.148, [9, 10, 13, 12, 11, 14, 9, 13][i], 10)
    rod((x, -0.38, 5.27), (x, -0.38, 5.42), 0.16, 7, 10)
for i in range(12):
    x = -3 + i * 0.272
    B(x, -0.78, 3.49, 0.216, 1.25 - i * 0.044, 0.13, 7 if i % 2 else 8)
    for y in [-0.53, -1.03]:
        rod((x, y, 3.54), (x, y, 3.59), 0.039, 5)


def wire(x, z, h):
    rod((x, -0.23, z), (x, -0.23, h), 0.022, 7)


for x, z, r, k in [
    (-6.7, 6.99, 0.78, 9),
    (5.37, 6.98, 1.02, 8),
    (3.18, 4.21, 0.56, 7),
    (5, 4.49, 0.55, 11),
    (6.59, 4.02, 0.77, 8),
    (8, 4.5, 0.55, 5),
    (3.5, 1.65, 0.84, 6),
    (7.69, 1.56, 0.81, 16),
]:
    for s in [-1, 1]:
        wire(x + s * r * 0.48, z + r * 0.64, 8.45 if z > 6 else 5.6 if z > 3 else 3)
    rod((x, -0.42, z), (x, 0.03, z), r, k, 18)
    rod((x, -0.45, z), (x, -0.41, z), r * 0.86, 17 if k == 6 else k, 18)
    for j in range(18):

        def pt(i):
            return (x + r * cos(i * pi / 9), -0.445, z + r * sin(i * pi / 9))

        rod(pt(j), pt(j + 1), 0.04, 7 if k != 9 else 10, 5)
    if z > 6:
        for i in range(-3, 4):
            for j in range(-3, 4):
                if i * i + j * j < 12:
                    rod(
                        (x + i * r * 0.217, -0.46, z + j * r * 0.217),
                        (x + i * r * 0.217, -0.45, z + j * r * 0.217),
                        0.04,
                        5,
                        6,
                    )
    else:
        rod((x, -0.25, z + r * 0.76), (x + 0.24, -0.25, z + r + 0.52), 0.083, k)
B(5.63, -0.23, 1.58, 1.62, 0.23, 1.82, 17)
for j in range(11):
    B(5.63, -0.37, 0.86 + j * 0.145, 1.44, 0.08, 0.047, 7)
for x in [5.13, 6.13]:
    wire(x, 2.49, 3)
for x in [-3.3, -2.45, 1.15, 2.44, 8.54]:
    wire(x, 1.45, 3)
    rod((x, -0.23, 0.53), (x, -0.23, 1.63), 0.084, 9)
    rod((x, -0.23, 1.57), (x, -0.23, 1.84), 0.155, 6)
# salvaged nose grille, muffler and arched hood
for x in [-4.05, -3.05, 0.34, 1.32, -1.68]:
    wire(x, 7.88, 8.55)
for x in [-4.59, -2.52]:
    B(x, -0.13, 6.96, 0.23, 0.6, 2.25, 10)
for j in range(10):
    B(-3.56, -0.34, 5.99 + j * 0.195, 1.96, 0.19, 0.095, 9)
B(-3.55, -0.16, 8, 2.21, 0.66, 0.39, 9)
rod((-1.68, -0.19, 5.68), (-1.68, -0.19, 8.41), 0.1, 5)
rod((-1.68, -0.19, 6.11), (-1.68, -0.19, 7.68), 0.32, 7, 12)
for i in range(16):
    a = -1.19 + i * 0.15
    b = a + 0.15
    f = lambda u: 6.39 + 1.81 * math.sqrt(max(0, 1 - (u / 1.21) ** 2))
    panel(0.82 + a, 0.82 + b, -0.47, 0.09, 5.93, f(a), f(b), 10)
B(0.83, -0.45, 5.98, 2.42, 0.2, 0.15, 16)
save("MusicPercussion")
B(-0.56, -0.27, 11.7, 7.62, 0.23, 2.24, 15)
for x in [-4.15, 3.04]:
    for z in [10.81, 12.57]:
        rod((x, -0.39, z), (x, -0.44, z), 0.052, 5)
for j in range(5):
    for i in range(12):

        def point(t):
            return (-3.88 + t * 0.56, -0.402, 10.96 + 0.085 * j + 0.088 * sin(t * 0.67))

        rod(point(i), point(i + 1), 0.013, 5, 4)
for i in [1, 2, 4, 7, 9, 10]:
    x = -3.88 + i * 0.56
    z = 11.06 + 0.1 * sin(i * 0.67)
    rod((x, -0.44, z), (x, -0.41, z), 0.09, 6, 9)
    B(x + 0.079, -0.426, z + 0.16, 0.026, 0.03, 0.32, 6)
bpy.ops.object.text_add()
o = bpy.context.object
o.data.body = "MUSIC BARN"
o.data.font = bpy.data.fonts.load(_font_dir + "impact.ttf")
o.data.resolution_u = 4
o.data.extrude = 0.023
o.data.align_x = "CENTER"
o.data.align_y = "CENTER"
bpy.ops.object.convert(target="MESH")
me = o.data
me.calc_loop_triangles()
n = len(pts)
for v in me.vertices:
    x, y, z = v.co
    pts.append((-0.56 + x * 6.78 / o.dimensions.x, -0.432 - z, 12.04 + y * 0.88 / o.dimensions.y))
for t in me.loop_triangles:
    face([n + j for j in t.vertices], 9)
bpy.data.objects.remove(o, do_unlink=True)
save("MusicMarquee")
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/MusicBarn.blend"))
