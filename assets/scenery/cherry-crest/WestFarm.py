import bpy, math, json, os, random
from mathutils import Vector, Matrix
from math import sin, cos, pi

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)


bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(41)
V = Vector
colors = "a87952 a5744e 94623c a47046 855736 70462c b8885e 523524 36271e 31251f 4f5559 939593 bbc1c0 898f92 747b7e d6cfb9 2e3638 20272a 17242c 35454c 161b1e 933329 69211f e6d6b3 c89854 706453 876e52 b18b5e 4f462f 5d514a 76452b 1c1712 573020 c2b495 232125".split()
colors[:7] = "a1714c 996943 95623e 9f6c44 865736 6b462f aa7b51".split()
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
    o.data.font = bpy.data.fonts.load(_font_dir + "framd.ttf")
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
    name = "West" + name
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
    manifest[name] = [site, mat, collide]
    assert len(ts) // 14 < 19500
    for x, y, z, deg in places:
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        ob.location = (site[0], -site[1] - 285, site[2] - 16.33)
        ob.rotation_euler.z = math.radians(site[3])
    reset()


# All profiles run from ridge to eave. Heights are above grade, in studs.
def prism(loop, off, k):
    off = V(off)
    q = list(map(V, loop))
    N = len(q)
    j = len(pts)
    if (q[1] - q[0]).cross(q[2] - q[0]).dot(off) < 0:
        q = q[::-1]
    pts.extend(q)
    pts.extend([p + off for p in q])
    face(list(range(j, j + N))[::-1], k)
    face(list(range(j + N, j + 2 * N)), k)
    for a in range(N):
        b = (a + 1) % N
        face([j + a, j + b, j + b + N, j + a + N], k)


def H(pro, x):
    x = abs(x)
    for (u, a), (v, b) in zip(pro, pro[1:]):
        if x <= v + 0.001:
            return a + (b - a) * (x - u) / (v - u)
    return pro[-1][1]


def planks(w, y, bottom, top, step=0.86, batten=False):
    count = round(w / step)
    step = w / count
    for i in range(count):
        a = -w / 2 + i * step
        b = a + step - 0.012
        za = top(a) if callable(top) else top
        zb = top(b) if callable(top) else top
        y1 = y - random.uniform(0.073, 0.092)
        prism(
            [(a, y1, bottom), (b, y1, bottom), (b, y1, zb), (a, y1, za)],
            (0, 0.112, 0),
            random.choice([0, 1, 1, 2, 3, 3, 4, 6]),
        )
        if batten and i and i % 2 == 0:
            B(a - 0.006, y - 0.114, (bottom + za) / 2, 0.088, 0.097, za - bottom, 2)
        if i % 3 != 0 and za - bottom > 3:
            x = a + step * random.uniform(0.25, 0.75)
            h = random.uniform(bottom + 1, za - 0.86)
            rod((x, y1 + 0.008, h), (x, y1 - 0.014, h), 0.043, 5, 6, 0.081)


def xtrim(x, y, z, w, h, th=0.122, col=6):
    for s in [-1, 1]:
        beam((x - w / 2, y, z - h * s / 2), (x + w / 2, y, z + h * s / 2), 0.04, col, th / 2)


def casing(x, y, z, w, h, k=5, t=0.161, depth=0.12):
    for s in [-1, 1]:
        B(x + s * (w - t) / 2, y, z, t, depth, h - 2 * t, k)
        B(x, y, z + s * (h - t) / 2, w, depth, t, k)


def louver(x, y, z, w, h):
    B(x, y - 0.112, z, w, 0.118, h, 9)
    casing(x, y - 0.182, z, w + 0.17, h + 0.17, 2, 0.102, 0.145)
    for i in range(round(h / 0.17)):
        B(x, y - 0.193, z - h / 2 + 0.112 + 0.17 * i, w - 0.06, 0.103, 0.073, 10)


def window(x, y, z, w, h, shutter=False):
    B(x, y - 0.127, z, w, 0.139, h, 18)
    B(x, y - 0.203, z, w - 0.21, 0.045, h - 0.2, 17)
    if shutter:
        for i in range(5):
            B(x + (i - 2) * (w - 0.25) / 5, y - 0.222, z, (w - 0.25) / 5 - 0.018, 0.071, h - 0.25, 32)
        xtrim(x, y - 0.272, z, w - 0.24, h - 0.24, 0.12, 4)
    else:
        B(x, y - 0.232, z + h * 0.31, w - 0.26, 0.033, h * 0.153, 16)
    casing(x, y - 0.234, z, w + 0.108, h + 0.108, 5, 0.134, 0.218)
    B(x, y - 0.247, z - h / 2 - 0.023, w + 0.23, 0.367, 0.125, 4)


def door(x, y, b, w, h, braces=True):
    z = b + h / 2
    B(x, y - 0.112, z, w, 0.141, h, 31)
    for i in range(7):
        B(
            x + (i - 3) * (w - 0.15) / 7,
            y - 0.181,
            z,
            (w - 0.15) / 7 - 0.026,
            0.071,
            h - 0.165,
            [4, 5, 32, 5][i % 4],
        )
    if braces:
        for j in [-1, 1]:
            xtrim(x, y - 0.233, z + j * h * 0.24, w - 0.29, h * 0.455, 0.15, 2)
        B(x, y - 0.236, z, w - 0.3, 0.127, 0.174, 4)
    casing(x, y - 0.215, z, w + 0.15, h + 0.099, 4, 0.184, 0.19)
    for j in [-1, 1]:
        B(x - w / 2 + 0.33, y - 0.33, z + j * h * 0.317, 0.62, 0.05, 0.115, 20)
    B(x + w * 0.32, y - 0.358, z, 0.091, 0.123, 0.52, 10)
    B(x, y - 0.313, b - 0.082, w + 0.504, 0.82, 0.203, 25)


def endwall(pro, w, dep, bottom):
    # planks follow each change of pitch exactly
    for (u, a), (v, b) in zip(pro, pro[1:]):
        if u >= w:
            break
        v = min(w, v)
        for s in [-1, 1]:
            n = len(pts)
            width = v - u
            planks(width, 0, bottom, lambda t: H(pro, t + (v + u) / 2) - 0.092)
            shift(n, (v + u) / 2 * s, -dep, 0)
            if s < 0:
                for p in pts[n:]:
                    p.x = -p.x - (v + u)
                for f in reversed(faces):
                    if f[0] < n:
                        break
                    f.reverse()


def roof(pro, depth, seams=34, cut=None):
    for i, ((u, a), (v, b)) in enumerate(zip(pro, pro[1:])):
        for s in [-1, 1]:
            prism(
                [(s * u, -depth, a), (s * v, -depth, b), (s * v, depth, b), (s * u, depth, a)],
                (0, 0, -0.182),
                12,
            )
            for j in range(seams + 1):
                y = -depth + 0.065 + j * (depth * 2 - 0.13) / seams
                lim = min(v, cut(y) if cut and i == 0 else v)
                if lim > u + 0.07:
                    beam((s * u, y, a + 0.037), (s * lim, y, H(pro, lim) + 0.037), 0.037, 13, 0.056)
            for t in [-1, 1]:
                beam(
                    (s * u, t * (depth - 0.021), a - 0.091),
                    (s * v, t * (depth - 0.021), b - 0.091),
                    0.079,
                    14,
                    0.124,
                )
                beam(
                    (s * u, t * (depth - 0.092), a - 0.242),
                    (s * v, t * (depth - 0.092), b - 0.242),
                    0.102,
                    4,
                    0.128,
                )
            B(s * v, 0, b - 0.04, 0.126, 2 * depth + 0.072, 0.166, 13)
            if i == len(pro) - 2:
                B(s * (v - 0.081), 0, b - 0.271, 0.181, 2 * depth, 0.279, 5)
                B(s * (v + 0.043), 0, b - 0.16, 0.11, 2 * depth + 0.08, 0.183, 14)
    B(0, 0, pro[0][1] + 0.044, 0.312, depth * 2 + 0.222, 0.166, 13)


def gable(pro, dep, fy, base, width, top, peak, cladding=True, vent=True):
    # Dormer cheek and valley meet their parent roof at its true slope.
    slope = (pro[0][1] - pro[1][1]) / pro[1][0]

    def back(z):
        return -(pro[0][1] - z) / slope + 0.026

    def zval(x):
        return peak - abs(x) * (peak - top) / width

    if cladding:
        B(0, -dep + 0.07, (base + top) / 2, 2 * width, 0.216, top - base, 4)
        if dep > 8:
            B(0, -dep + 0.824, (base + top) / 2, 2 * width - 0.033, 1.493, top - base, 4)
        planks(2 * width, -dep, base, zval, 0.63)
        for s in [-1, 1]:
            prism(
                [(s * width, -dep, base), (s * width, -dep, top), (s * width, back(top), top)],
                (-s * 0.13, 0, 0),
                2,
            )
            for j in range(1, 7):
                y = -dep + (back(top) + dep) * j / 7
                z = pro[0][1] + slope * y
                if z < top - 0.16:
                    B(s * width, y, (z + top) / 2, 0.05, 0.046, top - z, 5)
            B(s * (width - 0.067), -dep - 0.117, (base + top) / 2, 0.128, 0.111, top - base, 4)
        if vent:
            louver(0, -dep, base + (top - base) * 0.56, 1.42, 1.62)
    else:
        for s in [-1, 1]:
            e = width + 0.246
            z = zval(e)
            prism(
                [
                    (0, -fy, peak + 0.095),
                    (e * s, -fy, z + 0.095),
                    (e * s, back(z), z + 0.095),
                    (0, back(peak), peak + 0.095),
                ],
                (0, 0, -0.159),
                12,
            )
            for j in range(1, round(e / 0.63) + 1):
                x = j * (e - 0.076) / round(e / 0.63)
                h = zval(x) + 0.143
                B(x * s, (-fy + back(h - 0.076)) / 2, h, 0.074, fy + back(h - 0.076), 0.087, 13)
            beam((0, -fy, peak - 0.064), (e * s, -fy, z - 0.064), 0.083, 4, 0.144)
            beam((0, -fy - 0.02, peak + 0.061), (e * s, -fy - 0.02, z + 0.061), 0.078, 13, 0.07)
            B(s * e, (-fy + back(z)) / 2, z - 0.031, 0.084, fy + back(z), 0.205, 14)
        B(0, (-fy + back(peak)) / 2, peak + 0.122, 0.191, fy + back(peak) + 0.12, 0.141, 13)


def turn(fn, x, y, ang, *args):
    n = len(pts)
    fn(*args)
    shift(n, x, y, 0, ang)


def fan(x, y, z):
    B(x, y - 0.322, z, 2.256, 0.644, 1.648, 13)
    B(x, y - 0.673, z, 2.142, 0.092, 1.461, 10)
    casing(x, y - 0.738, z, 2.203, 1.57, 12, 0.112, 0.13)
    for j in range(10):
        B(x, y - 0.748, z - 0.53 + j * 0.117, 1.932, 0.044, 0.045, 14)
    for dx in (-0.67, 0.67):
        B(x + dx, y - 0.31, z - 0.863, 0.118, 0.625, 0.149, 10)
        beam((x + dx, y - 0.567, z - 0.91), (x + dx, y - 0.141, z - 1.28), 0.048, 10)


def backing(profile, halfWidth, halfDepth, bottom):
    # Solid underlay behind the hairline seams in each upper gable
    for (x, z), (e, t) in zip(profile, profile[1:]):
        if x >= halfWidth:
            break
        e = min(halfWidth, e)
        for sign in (-1, 1):
            prism(
                [
                    (sign * x, -halfDepth, bottom),
                    (sign * e, -halfDepth, bottom),
                    (sign * e, -halfDepth, H(profile, e) - 0.205),
                    (sign * x, -halfDepth, z - 0.205),
                ],
                (0, 2 * halfDepth, 0),
                8,
            )


# Twin-pitch barn next to the rail line
site = [-22.3, -246.5, 16.49, 176]
A = [(0, 19.2), (4.97, 14.12), (12.13, 11.69)]
W, D = 7.62, 14.76
B(0, 0, 0.023, 2 * W + 0.55, 2 * D + 0.561, 0.497, 25)
B(0, 0, 4.83, 2 * W, 2 * D, 9.24, 7)
B(0, 0, 10.24, 21, 29.6, 1.55, 5)
for s in [-1, 1]:
    n = len(pts)
    planks(W * 2, -D, 0.21, 9.42, 0.89)
    endwall(A, 10.93, D + 0.044, 9.381)
    B(0, -D - 0.162, 9.359, 21.96, 0.201, 0.22, 5)
    B(0, -D - 0.09, 9.182, 2 * W + 0.18, 0.123, 0.147, 4)
    for k in [-1, 1]:
        window(2.455 * k, -D - 0.04, 10.719, 2.102, 2.027)
        B(k * W, -D - 0.044, 4.865, 0.242, 0.237, 9.157, 4)
        B(k * 10.866, -D - 0.142, 10.585, 0.175, 0.14, 2.356, 2)
    louver(0, -D - 0.044, 16.533, 0.963, 1.441)
    shift(n, 0, 0, 0, 0 if s == 1 else pi)
    n = len(pts)
    planks(D * 2, -W, 0.21, 9.451, 0.869)
    B(0, -W - 0.127, 9.238, 2 * D, 0.255, 0.34, 5)
    B(0, -10.864, 10.578, 2 * D + 0.09, 0.207, 2.389, 5)
    planks(D * 2, -10.99, 9.453, 11.906, 0.87)
    B(0, -11.088, 9.432, 2 * D + 0.2, 0.208, 0.212, 5)
    B(0, -9.285, 9.527, 2 * D, 3.31, 0.147, 7)
    for j in [-1, 1]:
        window(j * 9.36, -W, 4.67, 2.84, 4.392, True)
        B(j * 8.82, -9.17, 9.274, 0.216, 3.112, 0.199, 4)
    door(0, -W, 0.41, 3.64, 6.667)
    B(0, -8.955, 0.136, 2 * D + 0.61, 3.33, 0.439, 25)
    B(0, -10.653, 0.079, 2 * D + 0.74, 0.158, 0.442, 29)
    for j in range(-6, 7):
        B(j * 2.3, -11.511, 11.57, 0.171, 0.913, 0.208, 4)
    for dx in [-7.08, 7.08]:
        turn(gable, dx, 0, 0, A, 4.78, 5.14, 14.26, 2.185, 17.38, 18.931, True, True)
    shift(n, 0, 0, 0, s * pi / 2)
backing(A, 10.90, D - 0.025, 10.995)
save("DormerBarn")


def barnCut(y):
    u = abs(abs(y) - 7.08)
    if u > 2.41:
        return 12.13
    return (19.18 - (18.931 - u * 1.551 / 2.185)) / 1.022


roof(A, 15.66, 36, barnCut)
for s in [-1, 1]:
    for dx in [-7.08, 7.08]:
        turn(gable, 0, dx, s * pi / 2, A, 4.78, 5.14, 14.26, 2.185, 17.38, 18.931, False)
fan(0, -D - 0.05, 10.395)
for s in [-1, 1]:
    for x in [-10.5, 10.5]:
        for j in range(3):
            B(x, s * (D + 0.19), 9.86 + 0.715 * j, 0.065, 0.035, 0.065, 10)
B(6.919, -14.99, 1.287, 0.664, 0.319, 1.885, 14)
B(6.919, -15.18, 2.21, 0.749, 0.269, 0.107, 13)
for i in [-1, 1]:
    rod((6.919 + i * 0.173, -15.01, 0), (6.919 + i * 0.173, -15.01, 0.52), 0.071, 10)
save("DormerTin", mat="SmoothPlastic", collide=False)

# Grandma's Kitchen, the cross-gabled concession building
site = [16.6, -302, 17.094, -127]
K = [(0, 14.86), (8.13, 9.069)]
W, D = 13.88, 7.13
B(0, 0, 0.02, 2 * W + 0.43, 2 * D + 0.445, 0.564, 25)
B(0, 0, 4.89, W * 2, D * 2, 9.28, 7)
for s in [-1, 1]:
    n = len(pts)
    planks(W * 2, -D, 0.267, 9.636, 0.812)
    B(0, -D - 0.164, 9.338, W * 2 + 0.27, 0.198, 0.377, 4)
    for x in [-W, W]:
        B(x, -D - 0.073, 4.885, 0.23, 0.25, 9.26, 5)
    if s == 1:
        for x in [-9.26, 9.26]:
            window(x, -D, 6.87, 3.876, 3.90)
            B(x, -D - 0.504, 4.71, 4.24, 0.982, 0.17, 2)
            for k in [-1, 1]:
                beam((x + k * 1.38, -D - 0.76, 4.64), (x + k * 1.38, -D - 0.158, 4.016), 0.066, 5)
        planks(13.24, -D - 0.25, 0.43, 8.088, 0.837)
        for x in [-6.63, 6.63]:
            B(x, -D - 0.337, 4.168, 0.281, 0.252, 7.844, 4)
        B(0, -D - 0.36, 8.124, 13.56, 0.271, 0.19, 5)
    else:
        for x in [-8.92, 0, 8.92]:
            B(x, -D - 0.11, 5.855, 7.656, 0.154, 4.74, 20)
            for k in [-1, 1]:
                B(x + k * 1.849, -D - 0.196, 5.897, 3.51, 0.1, 4.367, 18)
                B(x + k * 1.849, -D - 0.251, 7.651, 3.501, 0.04, 0.645, 19)
            B(x, -D - 0.276, 5.871, 0.124, 0.15, 4.493, 10)
            casing(x, -D - 0.245, 5.863, 7.79, 4.916, 5, 0.184, 0.216)
            B(x, -D - 0.753, 3.473, 8.07, 1.544, 0.208, 3)
            B(x, -D - 0.767, 3.592, 8.114, 1.601, 0.074, 14)
            for k in [-1, 1]:
                B(x + 2.847 * k, -D - 0.788, 3.307, 0.141, 1.316, 0.152, 4)
                beam((x + 2.847 * k, -D - 1.239, 3.27), (x + 2.847 * k, -D - 0.165, 2.027), 0.091, 5)
            B(x, -D - 0.366, 8.441, 7.98, 0.62, 0.216, 4)
        B(0, -D - 1.82, 0.103, 27.765, 3.922, 0.327, 25)
    gable(K, 8.562, 9.122, 8.584, 5.751, 10.35, 14.42, True, False)
    for dx in [-5.45, 5.45]:
        beam((dx, -7.205, 7.242), (dx, -8.425, 8.653), 0.111, 5)
    louver(0, -8.583, 12.699, 0.881, 1.115)
    shift(n, 0, 0, 0, 0 if s > 0 else pi)
    n = len(pts)
    endwall(K, D, W, 0.267)
    B(0, -W - 0.124, 9.38, 2 * D, 0.197, 0.248, 4)
    louver(0, -W, 11.782, 1.256, 1.54)
    if s < 0:
        door(-0.52, -W, 0.344, 3.452, 6.968, False)
        for x in [-2.67, 1.63]:
            beam((x, -W - 0.183, 6.21), (x, -W - 2.405, 7.202), 0.095, 4)
            beam((x, -W - 0.16, 7.775), (x, -W - 2.565, 7.202), 0.132, 5)
    else:
        window(0, -W, 5.72, 3.224, 3.436, True)
    shift(n, 0, 0, 0, s * pi / 2)
turn(backing, 0, 0, pi / 2, K, D - 0.02, W - 0.015, 9.50)
save("GrandmasKitchen")


def cutK(y):
    if abs(y) > 5.996:
        return 8.14
    return (14.82 - (14.42 - abs(y) * 4.07 / 5.751)) / 0.7123


turn(roof, 0, 0, pi / 2, K, 14.774, 36, cutK)
for a in [0, pi]:
    turn(gable, 0, 0, a, K, 8.562, 9.122, 8.584, 5.751, 10.35, 14.42, False)
n = len(pts)
beam((-0.52, -W - 0.092, 7.931), (-0.52, -W - 2.797, 7.325), 2.772, 12, 0.105)
for i in range(-4, 5):
    beam((-0.52 + i * 0.653, -W - 0.114, 8.054), (-0.52 + i * 0.653, -W - 2.787, 7.449), 0.036, 13, 0.048)
shift(n, 0, 0, 0, -pi / 2)
# two galvanized flues with aprons, rain collars and caps
for x, y in [(-1.08, -1.37), (7.698, -3.46)]:
    n = len(pts)
    lathe(
        [
            (0.794, 12.67),
            (0.79, 14.048),
            (0.627, 14.282),
            (0.63, 15.467),
            (0.898, 15.556),
            (0.939, 16.138),
            (0.974, 16.274),
            (0.956, 16.392),
            (0.511, 16.462),
            (0.178, 16.534),
        ],
        [13, 14, 12, 10, 14, 12, 13, 12, 13],
        20,
    )
    shift(n, x, y, 0)
    for j in range(2):
        h = 15.638 + j * 0.321
        rod((x, y, h), (x, y, h + 0.068), 0.956, 13, 22)
    if x > 0:
        beam(
            (x, y - 1.073, H(K, y - 1.073) + 0.075), (x, y + 1.073, H(K, y + 1.073) + 0.075), 1.12, 13, 0.067
        )
save("KitchenTin", mat="SmoothPlastic", collide=False)
# two-sided trade signs, framed painted boards with relief characters
for theta in [0, pi]:
    n = len(pts)
    B(0, -7.536, 9.592, 10.82, 0.287, 2.915, 22)
    B(0, -7.697, 9.592, 10.617, 0.083, 2.767, 21)
    casing(0, -7.77, 9.592, 10.83, 2.935, 23, 0.087, 0.088)
    for s in [-1, 1]:
        for u in [-1, 1]:
            rod((s * 5.172, -7.726, 9.592 + u * 1.202), (s * 5.172, -7.814, 9.592 + u * 1.202), 0.045, 10, 8)
    letters("GRANDMA'S", 0.346, -7.765, 10.178, 8.573, 1.006, 23)
    letters("KITCHEN", 0.493, -7.766, 8.98, 7.29, 1.005, 23)
    # little gold wheat sprig
    beam((-4.95, -7.802, 8.525), (-4.238, -7.802, 10.325), 0.039, 24)
    for i in range(4):
        a = -4.802 + 0.143 * i
        z = 8.88 + i * 0.37
        for b in [-1, 1]:
            rod((a, -7.812, z), (a + b * 0.249 + 0.058, -7.815, z + 0.304), 0.085, 24, 6, 0.074)
    for p in pts[n:]:
        p.z = 9.624 + (p.z - 9.592) * 0.847
        p.x *= 0.849
        p.y -= 1.185
    shift(n, 0, 0, 0, theta)
save("KitchenLettering", mat="SmoothPlastic", collide=False)
# Gambrel service shed, on its own island
site = [-22.8, -335.0, 16.34, -164]
S = [(0, 14.065), (3.038, 13.094), (5.825, 9.428)]
W, D = 5.064, 6.352
B(0, 0, 0.043, 10.667, 13.155, 0.417, 29)
B(0, 0, 5.024, 10.13, 12.706, 9.61, 7)
for s in [-1, 1]:
    n = len(pts)
    endwall(S, W, D, 0.207)
    louver(0, -D, 12.071, 1.23, 1.286)
    for k in [-1, 1]:
        B(k * W, -D - 0.058, 5.111, 0.21, 0.224, 9.864, 4)
        beam((0, -D - 0.153, 13.726), (k * 2.924, -D - 0.153, 12.787), 0.125, 2, 0.142)
        beam((k * 2.924, -D - 0.156, 12.787), (k * W, -D - 0.156, 9.877), 0.128, 2, 0.141)
    if s < 0:
        for dx in [-1.835, 1.835]:
            door(dx, -D, 0.30, 3.47, 7.353)
        B(0, -D - 0.332, 7.932, 7.80, 0.37, 0.237, 4)
    shift(n, 0, 0, 0, 0 if s > 0 else pi)
    n = len(pts)
    planks(2 * D, -W, 0.21, 10.06, 0.758)
    B(0, -W - 0.124, 9.737, 2 * D + 0.18, 0.26, 0.272, 5)
    for dx in [-2.84, 2.84]:
        B(dx, -W - 0.149, 6.356, 2.877, 0.113, 4.346, 5)
        for j in range(-2, 3):
            B(dx + j * 0.54, -W - 0.246, 6.356, 0.523, 0.156, 4.243, [3, 1, 2, 0, 3][j + 2])
        for j in [-1, 1]:
            B(dx, -W - 0.393, 6.356 + j * 1.922, 2.935, 0.193, 0.216, 6)
        casing(dx, -W - 0.267, 6.356, 3.045, 4.51, 4, 0.13, 0.133)
    shift(n, 0, 0, 0, s * pi / 2)
backing(S, W - 0.02, D - 0.012, 9.78)
save("IslandGambrel")
roof(S, 6.967, 19)
for s in [-1, 1]:
    for j in range(17):
        y = (j - 8) * 0.795
        rod((s * 5.451, y, 9.851), (s * 5.522, y, 9.921), 0.045, 10, 6)
save("IslandTin", mat="SmoothPlastic", collide=False)
json.dump(manifest, open("geometry/WestFarm.json", "w"))
for scr in bpy.data.screens:
    for a in scr.areas:
        if a.type == "VIEW_3D":
            a.spaces.active.region_3d.view_distance = 121
            a.spaces.active.shading.color_type = "MATERIAL"
bpy.context.scene.unit_settings.scale_length = 0.28
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/WestFarm.blend"))
