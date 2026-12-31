import bpy, math, json, os, random
from mathutils import Vector, Matrix
from math import sin, cos, pi

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)


bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(41)
V = Vector
colors = "ab875d 96714e 87643e be9866 67482e 434241 28282b 798186 bbc5c8 a62532 651821 23426b 458055 d9a824 593948 efe4c9 674635 aab4bc 212127 dac55b 2f6684 c26b38 595f61 877b61 d2d5cf c9d1d5".split()
mats = []
for c in colors:
    m = bpy.data.materials.new(c)
    m.diffuse_color = tuple((j / 255) ** 2.2 for j in bytes.fromhex(c)) + (1,)
    m.roughness = 0.78
    mats.append(m)


def reset():
    global pts, faces, ids
    pts = []
    faces = []
    ids = []


reset()


def face(f, k):
    faces.append(f)
    ids.append(k)


def rod(a, b, r, k=0, n=6, d=None):
    a, b = V(a), V(b)
    v = (b - a).normalized()
    u = v.cross(V((0, 0, 1)) if abs(v.z) < 0.99 else V((1, 0, 0))).normalized()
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


def B(x, y, z, w, d, h, k=0):
    rod((x - w / 2, y, z), (x + w / 2, y, z), d / 2, k, 4, h / 2)


def beam(a, b, r, k=0, d=None):
    rod(a, b, r, k, 4, d)


def lathe(profile, k=7, N=32, seal=True):
    b = len(pts)
    for j, (r, z) in enumerate(profile):
        for i in range(N):
            a = i * 2 * pi / N
            pts.append(V((r * cos(a), r * sin(a), z)))
        if j:
            for i in range(N):
                a = b + (j - 1) * N + i
                c = b + (j - 1) * N + (i + 1) % N
                face([a, c, c + N, a + N], k if type(k) == int else k[(j - 1) % len(k)])
    if seal:
        face(list(range(b, b + N))[::-1], 6)
        face(list(range(len(pts) - N, len(pts))), 7)


def shift(n, x, y, z, theta=0):
    M = Matrix.Rotation(theta, 3, "Z")
    for j in range(n, len(pts)):
        pts[j] = M @ V(pts[j]) + V((x, y, z))


def line(path, r=0.06, k=18, N=5):
    b = len(pts)
    path = list(map(V, path))
    axis = V((0, 0, 1))
    for j, q in enumerate(path):
        v = (path[min(j + 1, len(path) - 1)] - path[max(0, j - 1)]).normalized()
        if abs(axis.dot(v)) > 0.96:
            axis = V((1, 0, 0)) if abs(v.x) < 0.95 else V((0, 1, 0))
        u = v.cross(axis).normalized()
        w = v.cross(u)
        axis = w
        for i in range(N):
            t = i * 2 * pi / N
            pts.append(q + r * (cos(t) * u + sin(t) * w))
        if j:
            for i in range(N):
                a = b + (j - 1) * N + i
                c = b + (j - 1) * N + (i + 1) % N
                face([a, c, c + N, a + N], k)


def letters(label, x, y, z, w, h, k=15):
    bpy.ops.object.text_add()
    o = bpy.context.object
    o.data.body = label
    o.data.font = bpy.data.fonts.load(_font_dir + "FRAMDCN.TTF")
    o.data.resolution_u = 2
    o.data.extrude = 0.019
    bpy.ops.object.convert(target="MESH")
    me = o.data
    me.calc_loop_triangles()
    n = len(pts)
    a, b, c = [(min(v.co[i] for v in me.vertices) + max(v.co[i] for v in me.vertices)) / 2 for i in range(3)]
    for v in me.vertices:
        u, t, d = v.co
        pts.append(V((x + (u - a) * w / o.dimensions.x, y - 0.014 - d, z + (t - b) * h / o.dimensions.y)))
    for t in me.loop_triangles:
        face([n + j for j in t.vertices], k)
    bpy.data.objects.remove(o, do_unlink=True)


manifest = {}


def save(name, places=[(0, 0, 0, 0)], mat="Wood", collide=True):
    name = "Mill" + name
    me = bpy.data.meshes.new(name)
    me.from_pydata(pts, [], faces)
    me.update()
    for m in mats:
        me.materials.append(m)
    for p, i in zip(me.polygons, ids):
        p.material_index = i
    me.calc_loop_triangles()
    vs = "".join("%04x" % round(v * 600 + 32768) for x, y, z in pts for v in (x, z, -y))
    ts = "".join(
        "%04x%04x%04x%02x" % (*t.vertices, t.material_index) for t in me.loop_triangles if t.area > 1e-8
    )
    print(name, len(pts), len(ts) // 14)
    json.dump([colors, vs, ts], open("geometry/" + name + ".pack", "w"))
    manifest[name] = [places, mat, collide]
    for x, y, z, deg in places:
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        ob.location = (x, y, z)
        ob.rotation_euler.z = math.radians(deg)
    reset()


P = [(x, y, 0, 0) for y in (-26, 0, 26) for x in (-26, 0, 26) if x or y]
F = [(0, -26, 0, 0)]
# bolted timber towers
for x in [-4.5, 4.5]:
    for y in [-4.5, 4.5]:
        B(x, y, 5.6, 0.552, 0.552, 12.04, random.choice([0, 1]))
        B(x, y, 1.03, 0.62, 0.62, 0.92, 6)
        B(x, y, 11.54, 0.595, 0.595, 1.06, 6)
        for s in [-1, 1]:
            for z in [11.26, 11.8, 1.26]:
                rod((x + 0.29 * s, y, z), (x + 0.35 * s, y, z), 0.067, 7, 6)
                rod((x, y + 0.29 * s, z), (x, y + 0.35 * s, z), 0.067, 7, 6)
        beam((x, y, 9.12), (x * 0.50, y, 11.58), 0.185, 2)
        beam((x, y, 9.12), (x, y * 0.50, 11.58), 0.185, 1)
        for z in [9.57, 10.7]:
            u = (z - 9.12) / 2.46
            rod((x * (1 - 0.5 * u), y - 0.207, z), (x * (1 - 0.5 * u), y + 0.207, z), 0.065, 6)
for s in [-1, 1]:
    for z in [1.13, 11.64]:
        B(s * 4.5, 0, z, 0.48, 8.5, 0.6, 2)
        B(0, s * 4.5, z, 8.48, 0.48, 0.6, 1)
    for x in [-2.2, 2.2]:
        B(x, s * 2.16, 1.05, 0.33, 4.45, 0.52, 4)
for j in range(13):
    B(0, (j - 6) * 0.725, 1.52, 9.52, 0.71, 0.205, [0, 1, 3, 0, 0][j % 5])
for y in [-2.9, 0, 2.9]:
    B(0, y, 11.72, 8.62, 0.42, 0.43, 4)
for j in range(13):
    B(0, (j - 6) * 0.673, 11.972, 8.44, 0.66, 0.11, 2)
save("Trestle", P)
# corrugated zinc bins with raised seams and filling hatches
for tall in [False, True]:
    N = 24 if tall else 13
    h = 12.1 + 0.262 * N
    lathe([(5.09, 11.98), (5.24, 12.02), (5.24, 12.13)], 22, 36)
    prof = [(5.13, 12.1)]
    for i in range(N):
        z = 12.1 + i * 0.262
        prof.extend([(5.238, z + 0.103), (5.233, z + 0.158), (5.13, z + 0.262)])
    lathe(prof, [7, 17, 8], 36)
    lathe(
        [(5.18, h - 0.07), (5.29, h), (5.29, h + 0.1), (1.03, h + 2.78), (0.94, h + 2.79)], [7, 22, 17, 7], 36
    )
    lathe([(0.96, h + 2.76), (0.96, h + 3.01), (1.04, h + 3.06), (0.96, h + 3.14)], 5, 24)
    for i in range(12):
        a = i * pi / 6
        c, d = cos(a), sin(a)
        rod((c * 5.26, d * 5.26, h + 0.12), (c * 0.99, d * 0.99, h + 2.82), 0.037, 8, 5)
        if i % 2 == 0:
            rod((c * 5.19, d * 5.19, 12.12), (c * 5.19, d * 5.19, h), 0.058, 22, 5)
    rod((0.92, 0, h + 2.86), (1.5, 0, h + 4.33), 0.055, 5)
    if tall:
        for y in [-0.54, 0.54]:
            rod((0.78, y, h + 3.04), (5.54, y, h + 0.18), 0.055, 5)
        for i in range(9):
            x = 1 + i * 0.55
            z = h + 3.04 - (x - 0.78) * 0.60
            rod((x, -0.57, z), (x, 0.57, z), 0.042, 22)
    save("HeadBin" if tall else "Bin", F if tall else [p for p in P if p not in F], "SmoothPlastic", False)
# curved enamel nameplate, red and white checks
for i in range(24):
    B((i - 11.5) * 0.315, -5.293, 16.03, 0.315, 0.13, 3.72, 11)
for j in range(12):
    for i in range(24):
        if min(i, 23 - i, j, 11 - j) < 2:
            B(
                (i - 11.5) * 0.315,
                -5.376,
                16.03 + (j - 5.5) * 0.31,
                0.316,
                0.045,
                0.311,
                9 if (i + j) % 2 else 15,
            )
letters("CHERRY CREST", 0, -5.37, 16.49, 5.95, 0.853)
letters("FEED MILL", 0, -5.37, 15.50, 4.82, 0.85)
for j, p in enumerate(pts):
    x, y, z = p
    a = x / 5.35
    pts[j] = V((-y * sin(a), y * cos(a), z))
save("Enamel", F, "SmoothPlastic", False)
# grain elevator and pipes
B(0, 0, 15.38, 0.94, 0.94, 31.25, 5)
for z in [1.55, 9, 15, 20, 25, 30.21]:
    B(0, 0, z, 1.086, 1.086, 0.18, 6)
B(0, 0, 30.96, 1.13, 1.16, 1.42, 22)
for x, y, z in [(0, -26, 21.37), (0, 26, 18.5), (26, 0, 18.5), (-26, 0, 18.5)]:
    a = V((0, 0, 30.23))
    b = V((x, y, z))
    rod(a, b, 0.193, 7, 10)
    for t in [0.026, 0.55, 0.966]:
        rod(a.lerp(b, t), a.lerp(b, t + 0.014), 0.23, 5, 10)
rod((0, 0, 31.66), (0, 0, 31.86), 0.62, 5, 8)
save("Elevator", mat="SmoothPlastic", collide=False)
# connection beams across all eight exterior spans
spans = [
    (-13, -26, 0, 0),
    (13, -26, 0, 0),
    (26, -13, 0, 90),
    (26, 13, 0, 90),
    (13, 26, 0, 180),
    (-13, 26, 0, 180),
    (-26, 13, 0, -90),
    (-26, -13, 0, -90),
]
for s in [-1, 1]:
    B(0, 4.5 * s, 11.64, 16.54, 0.43, 0.55, 1)
    for u in [-1, 1]:
        B(u * 8.06, s * 4.5, 11.64, 0.8, 0.505, 0.60, 6)
        for x in [7.84, 8.22]:
            rod((u * x, s * 4.5 - 0.27, 11.64), (u * x, s * 4.5 + 0.27, 11.64), 0.073, 7)
save("Span", spans)
# overhead lattice and two black climbing curtains
for x in [-8.5, 8.5]:
    B(x, 0, 1.27, 0.44, 9, 0.41, 2)
for j in range(24):
    B((j - 11.5) * 0.68, 0, 12.025, 0.33, 9.6, 0.19, 0 if j % 3 else 2)
for y in [-3.92, 3.92]:
    B(0, y, 1.25, 17.02, 0.38, 0.42, 2)
    B(0, y, 11.65, 17.02, 0.32, 0.44, 1)
    for i in range(17):
        x = i - 8
        line([(x, y, 1.34), (x, y, 11.62)], 0.057)
        for z in [1.54, 11.32]:
            rod((x, y, z - 0.11), (x, y, z + 0.11), 0.086, 7)
    for j in range(10):
        z = 1.93 + j
        rod((-8.05, y, z), (8.05, y, z), 0.057, 18)
        for i in range(-8, 9):
            B(i, y, z, 0.156, 0.155, 0.163, 6)
save("Scramble", [spans[1]], "SmoothPlastic", False)
# timber frames and hanging white obstacles
for y in [-2.7, 2.7]:
    B(0, y, 11.48, 16.72, 0.3, 0.38, 2)
    for i in range(5):
        x = -6.85 + 3.08 * i + (1.49 if y > 0 else 0)
        rod((x, y, 11.31), (x, y, 10.75), 0.065, 5)
        rod((x, y, 1.24), (x, y, 10.86), 0.188, 24, 10)
        for z in [1.24, 10.78]:
            rod((x, y, z), (x, y, z + 0.16), 0.209, 8, 10)
for x in [-8.4, 8.4]:
    B(x, 0, 11.54, 0.43, 9, 0.46, 2)
for y in [-2.7, 2.7]:
    for x in [-8.44, 8.44]:
        B(x, y, 1.5, 0.21, 0.61, 0.21, 5)
    rod((-8.4, y, 1.48), (8.4, y, 1.48), 0.085, 18)
save("Weave", [spans[0]], "SmoothPlastic", False)


# 12-sided yellow and black net tunnel
def loop(i, j):
    a = j * pi / 6
    x = (i - 8) * 1.04
    r = 2.25
    return (x, r * sin(a), 4.76 - 0.79 * (1 - (x / 8.32) ** 2) + r * cos(a))


for j in range(12):
    line([loop(i, j) for i in range(17)], 0.074, 18 if j % 3 == 0 else 19)
for i in range(17):
    line([loop(i, j) for j in range(13)], 0.067, 18 if i in (0, 16) or i % 4 == 0 else 19)
    for j in range(12):
        x, y, z = loop(i, j)
        rod((x - 0.098, y, z), (x + 0.098, y, z), 0.116, 6, 5)
for s in [-1, 1]:
    x = 8.44 * s
    for z in [2.53, 6.99]:
        B(x, 0, z, 0.32, 9, 0.29, 2)
    for y in [-2.32, 2.32]:
        B(x, y, 4.76, 0.31, 0.27, 4.56, 3)
    for y in [-4.5, -2.32, 2.32, 4.5]:
        for z in [2.53, 6.99]:
            B(x, y, z, 0.5, 0.54, 0.42, 5)
    for j in range(12):
        _, y, z = loop(0, j)
        if abs(y) > 1.57:
            rod((x, y, z), (x, math.copysign(2.32, y), z), 0.094, 5)
        else:
            rod((x, y, z), (x, y, 6.99 if z > 4.76 else 2.53), 0.094, 5)
save("Tunnel", [spans[2]], "SmoothPlastic", False)


# rope V crossing
def vee(i, j, s):
    x = (i - 8) * 1.05
    u = j / 6
    return (x, s * (0.35 + 3.16 * u), 1.58 + 5.74 * u - 0.53 * (1 - (x / 8.4) ** 2))


for s in [-1, 1]:
    for x in [-8.46, 8.46]:
        beam((x, 0, 1.53), (x, 4.5 * s, 8.98), 0.194, 0)
        for j in range(7):
            _, y, z = vee(0, j, s)
            rod((x - 0.27, y, z), (x + 0.27, y, z), 0.078, 5)
    for i in range(17):
        line([vee(i, j, s) for j in range(7)], 0.055, 19)
        for j in range(7):
            x, y, z = vee(i, j, s)
            rod((x - 0.09, y, z), (x + 0.09, y, z), 0.102, 6, 5)
    for j in range(7):
        line([vee(i, j, s) for i in range(17)], 0.071, 18 if j in (0, 3, 6) else 19)
for i in range(-3, 4):
    line([(x, i * 0.106, z) for x, y, z in [vee(j, 0, 1) for j in range(17)]], 0.081, 6)
save("Shaker", [spans[7]], "SmoothPlastic", False)
# Suspended plank crossing
for s in [-1, 1]:
    for x in [-8.47, 8.47]:
        B(x, s * 3, 3.91, 0.4, 0.43, 4.9, 1)
        B(x, s * 3, 6.27, 0.52, 0.57, 0.28, 5)
        B(x, s * 3.69, 5.99, 0.34, 1.55, 0.32, 3)
    line([(i * 1.06, s * 3, 6.26 - 0.48 * (1 - (i / 8) ** 2)) for i in range(-8, 9)], 0.076, 5)
    line([(i * 1.06, s * 2.31, 1.435 - 0.39 * (1 - (i / 8) ** 2)) for i in range(-8, 9)], 0.045, 7)
for i in range(9):
    x = (i - 4) * 1.88
    v = 1 - (x / 8.48) ** 2
    z = 1.475 - 0.39 * v
    B(x, 0, z, 1.17, 5.1, 0.18, [0, 1, 3][i % 3])
    for s in [-1, 1]:
        for k in [-1, 1]:
            rod((x + 0.44 * k, s * 2.31, z), (x, 3 * s, 6.26 - 0.48 * v), 0.063, 18)
        rod((x - 0.116, s * 3, 6.26 - 0.48 * v), (x + 0.116, s * 3, 6.26 - 0.48 * v), 0.14, 6)
save("Footbridge", [spans[3]], "Wood", True)


# Tyre traverse and rear stepping rounds
def tire(x, y, z):
    i = len(pts)
    lathe(
        [
            (1.23, -0.42),
            (1.38, -0.27),
            (1.38, 0.28),
            (1.23, 0.42),
            (0.73, 0.42),
            (0.62, 0.28),
            (0.62, -0.28),
            (0.73, -0.42),
            (1.23, -0.42),
        ],
        [6, 5, 6, 6, 18, 18, 18, 6],
        16,
        False,
    )
    for j in range(16):
        k = len(pts)
        B(1.39, 0, 0.01, 0.043, 0.16, 0.46, 6)
        shift(k, 0, 0, 0, pi * j / 8)
    shift(i, x, y, z)


for j in range(6):
    x = -6.85 + j * 2.74
    y = (-1) ** j * 0.78
    tire(x, y, 0.99)
    for s in [-1, 1]:
        rod((x, y + 1.11 * s, 1.29), (x, y + 1.11 * s, 0.02), 0.152, 4)
for s in [-1, 1]:
    for x in [-8.5, 8.5]:
        B(x, s * 3.36, 5.69, 0.35, 2.31, 0.34, 1)
    line([(i * 1.06, s * 2.77, 5.69 - 0.47 * (1 - (i / 8) ** 2)) for i in range(-8, 9)], 0.086, 18)
save("Tires", [spans[6]], "SmoothPlastic")
for i in range(7):
    x = (i - 3) * 2.35
    y = (-1) ** i * 0.83
    z = 1.4 - 0.42 * cos(i * 0.98) ** 2
    rod((x, y, -0.36), (x, y, z), 0.975, 2, 12)
    rod((x, y, z), (x, y, z + 0.117), 1.01, 0, 12)
    rod((x, y, z - 0.32), (x, y, z - 0.17), 0.99, 5, 12)
for s in [-1, 1]:
    for x in [-8.5, 8.5]:
        B(x, s * 3.36, 5.49, 0.35, 2.31, 0.34, 1)
    line([(i * 1.06, s * 2.77, 5.49 - 0.47 * (1 - (i / 8) ** 2)) for i in range(-8, 9)], 0.086, 18)
save("Rounds", [spans[5]])
for y in [-2.41, 2.41]:
    B(0, y, 11.33, 17, 0.3, 0.46, 2)
    for x in [-6, 0, 6]:
        B(x, y, 0.68, 0.35, 0.35, 1.98, 3)
    B(0, y, 1.45, 17.1, 0.64, 0.34, 0)
for i in range(14):
    x = -7.54 + i * 1.16
    rod((x, -2.4, 11.23), (x, 2.4, 11.23), 0.09, 7, 9)
for x in [-8.38, 8.38]:
    B(x, 0, 11.47, 0.47, 9, 0.48, 3)
save("Traverse", [spans[4]])
# Central timber shed, climbing wall on one slope
B(0, 0, 0.83, 13.65, 14.62, 0.65, 4)
for j in range(19):
    B(0, (j - 9) * 0.75, 1.24, 13.71, 0.739, 0.19, 0 if j % 3 else 1)
for s in [-1, 1]:
    for y in [-6.87, 6.87]:
        B(s * 6.56, y, 5.1, 0.53, 0.53, 10.97, 1)
        beam((s * 6.56, y, 8.17), (s * 4.34, y, 10.38), 0.181, 2)
        beam((0, y, 13.39), (s * 7.58, y, 10.06), 0.24, 0)
        B(0, y, 10.33, 13.51, 0.47, 0.47, 2)
        B(0, y, 11.81, 0.31, 0.32, 2.96, 2)
        beam((0, y, 10.4), (s * 2.18, y, 12.34), 0.145, 3)
        B(s * 6.56, y, 1.42, 0.57, 0.56, 0.67, 5)
    B(s * 6.56, 0, 10.34, 0.44, 13.94, 0.44, 0)
    beam((0, 0, 13.58), (s * 7.76, 0, 10.17), 7.74, 7, 0.106)
    for j in range(19):
        y = (j - 9) * 0.85
        beam((0, y, 13.71), (s * 7.73, y, 10.31), 0.037, 17, 0.049)
    if s < 0:
        continue
    for j in range(6):
        B(-6.58, (j - 2.5) * 0.81, 3.01, 0.21, 0.813, 3.41, 2 if j % 2 else 0)
    B(-6.58, 0, 4.78, 0.4, 5.02, 0.19, 1)
for y in [-6.87, 6.87]:
    for x in [-2.84, 2.84]:
        B(x, y, 3.7, 0.35, 0.35, 5.13, 1)
        for j in range(5):
            B(x + math.copysign(1.88, x), y, 1.69 + j * 0.599, 3.69, 0.21, 0.585, 1 + j % 3)
        B(x + math.copysign(1.88, x), y, 4.54, 3.91, 0.35, 0.21, 0)
        B(x, y, 6.31, 0.41, 0.41, 0.16, 5)
for j in range(12):
    z = 1.65 + j * 0.739
    B(6.64, 0, z, 0.25, 13.29, 0.731, [0, 1, 3, 0][j % 4])
    for i in range(3):
        y = -5 + i * 4.06 + random.random() * 1.7
        k = random.choice([9, 20, 12, 13, 21])
        rod((6.74, y, z), (6.99, y + 0.06, z + 0.077), 0.244, k, 6, 0.169)
        rod((6.98, y + 0.06, z + 0.077), (7.037, y + 0.06, z + 0.077), 0.048, 5, 6)
B(0, 0, 5.23, 1.26, 1.26, 9.65, 11)
B(0, 0, 1.08, 1.75, 1.75, 1.36, 6)
B(0, 0, 13.62, 1.21, 1.21, 0.63, 5)
save("ClimbingHall")
# center routes from front/back
for s in [-1, 1]:
    for x in [-2.84, 2.84]:
        B(x, s * 21.52, 3.86, 0.32, 0.32, 4.98, 2)
        B(x, s * 21.52, 6.36, 0.42, 0.42, 0.15, 5)
        line([(x, s * (6.87 + 14.65 * i / 12), 6.11 - 0.42 * sin(i * pi / 12)) for i in range(13)], 0.075)
        line([(x, s * (6.87 + 14.65 * i / 12), 4.15 - 0.35 * sin(i * pi / 12)) for i in range(13)], 0.052)
        for i in range(1, 12):
            y = s * (6.87 + 14.65 * i / 12)
            rod((x, y, 1.19), (x, y, 6.11 - 0.42 * sin(i * pi / 12)), 0.044)
        beam((x, s * 7.07, 1.03), (x, s * 21.42, 1.18), 0.175, 3)
    for i in range(15):
        y = 7.62 + 0.923 * i
        B(0, s * y, 1.25 + i * 0.017, 5.67, 0.894, 0.178, [2, 0, 1][i % 3])
# second wall bars and side yard
for s in [-1, 1]:
    for y in [-4.5, 4.5]:
        B(s * 14.08, y, 10.31, 15.14, 0.35, 0.46, 2)
        B(s * 21.54, y, 10.31, 0.6, 0.62, 0.61, 6)
for y in [-4.5, 4.5]:
    for i in range(13):
        x = -7.05 - i * 1.14
        rod((x, y, 1.25), (x, y, 10.33), 0.061, 18)
    for j in range(9):
        rod((-6.5, y, 1.32 + j), (-21.55, y, 1.32 + j), 0.056, 18)
    B(-14.1, y, 1.22, 15.2, 0.39, 0.31, 2)
for i in range(12):
    x = -7.34 - i * 1.23
    B(x, 0, 1.26, 1.218, 8.97, 0.17, 0 if i % 2 else 1)
for i in range(13):
    x = 7.14 + i * 1.15
    rod((x, -4.5, 10.33), (x, 4.5, 10.33), 0.086, 19)
for j in range(3):
    B(0, -31.14 - j, 1.03 - 0.45 * j, 8.95, 1.04, 0.89, 1 if j != 1 else 0)
save("Walks")
# The site uses the farm's existing fence and picnic table meshes in Studio.
# Entry panels
for s in [-1, 1]:
    B(s * 6.5, -37.8, 3.1, 0.46, 0.46, 6.72 if s < 0 else 9.61, 2)
B(-6.51, -38.14, 3.22, 3.68, 0.24, 4.73, 15)
letters("WARNING", -6.51, -38.27, 4.95, 3.1, 0.71, 9)
for i, label in enumerate(["ADULT", "SUPERVISION", "REQUIRED"]):
    letters(label, -6.51, -38.27, 3.91 - 0.73 * i, 2.91 if i else 1.85, 0.43, 5)
B(6.51, -38.11, 4.43, 2.31, 0.26, 6.94, 3)
for i, k in enumerate([13, 12, 9, 20, 15]):
    B(6.51, -38.27, 1.72 + i * 1.34, 2.14, 0.102, 1.34, k)
letters("FEED MILL", 6.51, -38.33, 7.13, 1.98, 0.43, 5)
for j in range(4):
    rod((5.84, -38.34, 1.69 + j * 1.34), (5.84, -38.385, 1.69 + j * 1.34), 0.285, 15, 8)
    for k in [-1, 1]:
        B(6.84, -38.342, 1.69 + j * 1.34 + k * 0.16, 1.04, 0.032, 0.092, 5 if j == 0 else 15)
save("Entry", [(0, -1.2, 0, 0)], mat="SmoothPlastic", collide=False)
# Darker cedar preview. Studio applies the tint when the mesh is placed.
for m in mats[:5]:
    m.diffuse_color = tuple(c * 0.42 for c in m.diffuse_color[:3]) + (1,)
json.dump(manifest, open("geometry/FeedMill.json", "w"))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/FeedMill.blend"))
