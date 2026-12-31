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
colors = "926c46 a17b51 88603d 795536 60442e 393838 272627 938e83 b6afa0 943530 6c2823 256963 497057 b38235 523f64 ccc4ad 614336 a8b0af".split()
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
    o.data.font = bpy.data.fonts.load(_font_dir + "%s" % font)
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


def letters(label, x, y, z, w, h, k, angle=0, script=False):
    global font
    font = "BRUSHSCI.TTF" if script else "impact.ttf"
    n = len(pts)
    f = len(ids)
    textmesh(label, x, 0, w, h)
    for i in range(n, len(pts)):
        u, v, t = pts[i]
        v += 0.115
        pts[i] = (u, y + v * cos(angle) + t * sin(angle), z + t * cos(angle) - v * sin(angle))
    for i in range(f, len(ids)):
        ids[i] = k


def ball(x, y, z, r, k):
    n = 12
    for j in range(7):
        a = (j - 3) * pi / 6
        idx = len(pts)
        for i in range(n):
            pts.append((x + r * cos(a) * cos(i * pi / 6), y + r * cos(a) * sin(i * pi / 6), z + r * sin(a)))
        if j:
            for i in range(n):
                b = (i + 1) % n
                face([idx - n + i, idx - n + b, idx + b, idx + i], k)


def ring(x, y, z, r, h, k):
    n = 28
    for rad, d in [(r, 0), (r, h), (r - 0.075, h), (r - 0.075, 0.01)]:
        for i in range(n):
            pts.append((x + rad * cos(i * 2 * pi / n), y + rad * sin(i * 2 * pi / n), z + d))
    idx = len(pts) - 4 * n
    for j in range(3):
        for i in range(n):
            a = idx + j * n + i
            b = idx + j * n + (i + 1) % n
            face([a, b, b + n, a + n], k if j == 0 else 5 if j == 1 else 6)


# foundation, return channels and apron
B(0, -1.7, -0.02, 23.94, 18.8, 2.57, 4)
for i in range(5):
    B(0, -11.15, 1.04 - i * 0.48, 23.98, 0.17, 0.474, [0, 2, 3, 4, 4][i])
for s in [-1, 1]:
    for i in range(4):
        B(11.98 * s, -1.7, 1.04 - i * 0.52, 0.16, 18.8, 0.51, 2 + i % 2)
    for j in range(15):
        y = 0.28 + j * 0.515
        B(s * 11.78, y, 5.436, 0.39, 0.518, 9.255, random.choice([0, 2, 3]))
    for y in [0.18, 7.55]:
        B(s * 11.64, y, 5.16, 0.72, 0.52, 9.29, 2)
    for j in range(16):
        a = j * 0.5
        b = a + 0.497

        def g(v):
            return 10 + min(v, 8 - v) * 1.19

        n = len(pts)
        panel(a, b, -0.17, 0.17, 10, g(a) + 0.07, g(b) + 0.07, 2 + j % 2)
        for i in range(n, len(pts)):
            u, v, z = pts[i]
            pts[i] = (s * 11.78 - v, u, z)
for j in range(40):
    B(-11.7 + j * 0.6, 7.68, 5.49, 0.602, 0.34, 9.15, 3)
for y in [0, 7.59]:
    B(0, y, 9.46, 23.95, 0.46, 0.47, 3)
for x in [-11.6, -5.8, 0, 5.8, 11.6]:
    B(x, 0, 5.49, 0.38, 0.46, 8.09, 1)
    B(x, 3.83, 9.49, 0.34, 7.88, 0.43, 3)
    for u in [-0.465, 0.465]:
        B(x + u, -5.45, 1.57, 0.106, 11.3, 0.59, 0)
    B(x, -4.62, 1.87, 1.08, 9.77, 0.155, 1)
    B(x, -10.3, 1.28, 0.81, 1.53, 0.069, 6)
    B(x, -11.12, 1.36, 0.85, 0.13, 0.21, 0)
    B(x, 0, 2, 0.405, 0.48, 0.34, 5)
    for y in [-9.23, -0.58]:
        rod((x, y, 1.94), (x, y, 1.97), 0.054, 5)
save("SkeeJoinery")
# folded metal roof, battens and sign
for s in [-1, 1]:

    def roof(x, t):
        return (x, 4 + s * t, 14.8 - t * 1.19)

    beam(roof(0, 0), roof(0, 4.7), 12.41, 17, 0.114)
    for j in range(33):
        x = -12.32 + j * 0.77
        beam(
            Vector(roof(x, 0)) + Vector((0, 0, 0.19)),
            Vector(roof(x, 4.7)) + Vector((0, 0, 0.19)),
            0.043,
            7,
            0.075,
        )
        for t in [0.21, 4.43]:
            a = Vector(roof(x, t)) + Vector((0, 0, 0.24))
            rod(a, a + Vector((0, s * 0.069, 0.055)), 0.045, 5)
    for x in [-12.26, 12.26]:
        beam(roof(x, 0), roof(x, 4.7), 0.135, 7, 0.21)
    B(0, 4 + s * 4.62, 9.23, 24.74, 0.19, 0.21, 7)
B(0, 4, 14.89, 24.89, 0.49, 0.24, 7)
save("SkeeTin")
a = math.atan(1 / 1.19)
C = Vector((0, 1.05, 11.76))
v = Vector((0, sin(a), cos(a)))
f = Vector((0, -cos(a), sin(a)))
for j in [-1, 1]:
    beam(C + v * j - f * 0.18 - Vector((6, 0, 0)), C + v * j - f * 0.18 + Vector((6, 0, 0)), 0.106, 4, 0.11)
beam(C - v * 1.26, C + v * 1.26, 6.39, 15, 0.113)
c = C + f * 0.115
letters("Country", -4.46, c.y, c.z, 3.45, 1.27, 5, a, True)
letters("SKEE BALL", 1.86, c.y, c.z, 8.45, 1.87, 9, a)
for x in [-6.21, 6.21]:
    for j in [-1, 1]:
        p = c + v * j * 1.09 + Vector((x, 0, 0))
        rod(p, p + f * 0.047, 0.055, 5)
save("SkeeFascia")
# single lane
B(0, -5.45, 1.299, 4.79, 11.42, 0.102, 7)
B(0, 0.9, 1.357, 4.78, 1.38, 0.16, 5)
beam((0, 1.45, 1.36), (0, 2.26, 1.79), 2.39, 5, 0.077)
B(0, 4.85, 1.45, 5.4, 5.6, 0.38, 6)
B(0, 7.41, 5.58, 5.76, 0.18, 8.09, 15)
for i in range(3):
    ring(0, 4.13 + i * 0.38, 1.63, 1.94 - i * 0.57, 0.57 + i * 0.55, 5)
for s in [-1, 1]:
    ring(s * 2.05, 2.58, 1.63, 0.412, 0.42, 8)
    rod((s * 2.05, 2.58, 1.63), (s * 2.05, 2.58, 1.76), 0.34, 6, 12)
for x, z, r, txt in [
    (-1.57, 6.64, 0.54, "40"),
    (1.57, 6.64, 0.54, "40"),
    (-1.74, 4.65, 0.57, "50"),
    (1.74, 4.65, 0.57, "50"),
    (0, 5.51, 1.055, "100"),
]:
    rod((x, 7.265, z), (x, 7.33, z), r, 9, 24)
    rod((x, 7.245, z), (x, 7.265, z), r * 0.88, 13, 24)
    letters(txt, x, 7.232, z, r * 1.28, r * 0.74, 10)
letters("Country", 0, 7.31, 8.7, 2.74, 0.7, 5, 0, True)
letters("SKEE BALL", 0, 7.31, 7.89, 4.06, 0.73, 10)
save("SkeeLane")
for x in [-11.6, 0, 5.8]:
    ball(x, -10.44, 1.64, 0.33, 13)
save("SkeeBalls")
for x in [-8.7, -2.9, 2.9, 8.7]:
    ob = bpy.data.objects["SkeeLane"]
    if x != -8.7:
        ob = ob.copy()
        bpy.context.collection.objects.link(ob)
    ob.location.x = x
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/CountrySkee.blend"))
