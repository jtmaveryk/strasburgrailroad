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


posts = [(-12, 11.6, 2.65), (0, 13.12, 3.18), (14, 13.12, 3.18)]
for x, h, z in posts:
    B(x, 0, (h - 0.52) / 2, 0.78, 0.79, h + 0.52, 0)
    for s in [-1, 1]:
        rod((x, s * 0.375, z), (x, s * 0.444, z), 0.265, 5, 14)
        rod((x, s * 0.44, z), (x, s * 0.464, z), 0.179, 6, 14)
        for j in [-0.21, 0.21]:
            rod((x + j, s * 0.39, h - 0.34), (x + j, s * 0.45, h - 0.34), 0.061, 5)
B(-7.22, 0, 11.94, 13.66, 0.69, 0.68, 2)
B(7, 0, 13.46, 18, 0.79, 0.68, 0)
for x, h in [(-12, 11.94), (0, 13.46), (14, 13.46)]:
    for u in [-0.17, 0.17]:
        rod((x + u, -0.42, h), (x + u, 0.42, h), 0.071, 5)
save("TugTimbers")
for x, w, z, label in [(-6, 10.04, 10.18, "Tug of War Jr."), (7, 12.05, 11.7, "Tug of War")]:
    B(x, 0, z, w, 0.168, 1.98, 15)
    for i in range(16):
        B(
            x + (i - 7.5) * (w - 0.17) / 16,
            -0.097,
            z,
            (w - 0.17) / 16 - 0.008,
            0.046,
            1.82,
            9 if i % 4 else 10,
        )
    for u in [-w * 0.44, 0, w * 0.44]:
        rod((x + u, 0, z + 0.93), (x + u, 0, z + 1.5), 0.038, 5)
        rod((x + u, -0.15, z + 0.795), (x + u, 0.1, z + 0.795), 0.047, 7)
    textmesh(label, x + 0.66, z - 0.03, w - 1.98, 1.19)
    # corn ear and husks
    a = x - w / 2 + 0.89
    rod((a - 0.12, -0.166, z + 0.42), (a + 0.07, -0.166, z - 0.28), 0.216, 13, 10)
    for s in [-1, 1]:
        rod((a + 0.06, -0.199, z - 0.58), (a + s * 0.45, -0.199, z + 0.12), 0.104, 12, 7)
    for j in range(3):
        for i in range(4):
            rod(
                (a + (j - 1) * 0.104 - 0.1 + i * 0.035, -0.373, z + 0.325 - i * 0.14),
                (a + (j - 1) * 0.104 - 0.1 + i * 0.035, -0.39, z + 0.325 - i * 0.14),
                0.041,
                1,
                5,
            )
save("TugLettering")
for idx, (x, h, z) in enumerate(posts):
    length = [12, 18.5, 16][idx]

    def path(t):
        u = abs(t)
        return Vector(
            (
                x
                + 0.57 * sin(t * 0.62) * min(1, u / 6)
                + 0.48 * sin(t * 1.43) * max(0, (u - length + 3) / 3),
                t,
                0.114 + (z - 0.114) * max(0, 1 - max(0, u - 0.52) / 4.8) ** 2,
            )
        )

    N = int(length * 9)
    for j in range(N + 1):
        t = (2 * j / N - 1) * length
        v = (path(t + 0.01) - path(t - 0.01)).normalized()
        u = v.cross(Vector((1, 0, 0))).normalized()
        w = v.cross(u)
        base = len(pts)
        for i in range(7):
            a = i * 2 * pi / 7 + j * 0.33
            pts.append(path(t) + 0.109 * (u * cos(a) + w * sin(a)))
        if j:
            for i in range(7):
                k = (i + 1) % 7
                face([base - 7 + i, base - 7 + k, base + k, base + i], 0 if i % 3 == 0 else 1)
    for s in [-1, 1]:
        for u in [length - 0.68, length - 3.85, 6.1]:
            for i in range(5):
                a = u + 0.072 * i
                rod(path(s * a), path(s * (a + 0.076)), 0.149 + 0.048 * sin(i * pi / 4), 0 if i % 2 else 1, 9)
        rod(path(s * (length - 0.24)), path(s * length), 0.119, 9 if idx != 0 else 11, 9)
save("TugLines")
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/TugOfWar.blend"))
