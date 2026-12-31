"""Cherry Crest Farm Tour. Front is -Y, local X right, Z up. Dimensions in studs before metre conversion."""

import bpy, bmesh, sys, math, json, os, collections
from math import sin, cos, pi
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.geometry import delaunay_2d_cdt

folder = Path(__file__).resolve().parent
sys.path.insert(0, str(folder.parent))
assert bpy.app.background
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Cherry Crest  |  Farm Tour crossing"
sc.unit_settings.system = "METRIC"
materials = {}
manifest = {}


def linear(c):
    c = c / 255
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92


def material(c):
    c = c.lower()
    if c not in materials:
        m = bpy.data.materials.new("Farm Tour " + c)
        m.diffuse_color = tuple(linear(v) for v in bytes.fromhex(c)) + (1,)
        m.roughness = 0.72
        materials[c] = m
    return materials[c]


def begin():
    global verts, faces, inks
    verts = []
    faces = []
    inks = []


def add(vs, fs, cs):
    off = len(verts)
    verts.extend(map(tuple, vs))
    faces.extend(tuple(i + off for i in f) for f in fs)
    inks.extend([cs] * len(fs) if isinstance(cs, str) else cs)


def box(x, y, z, w, d, h, ink, b=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(w, d, h), verts=bm.verts[:])
    if b > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect="EDGES", profile=0.5)
    bm.verts.index_update()
    add(
        [p.co + Vector((x, y, z)) for p in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces], ink
    )
    bm.free()


def shaft(x, y, z, r, length, ink, vert=False, n=10):
    vs = []
    fs = []
    for sign in [-1, 1]:
        for i in range(n):
            a = 2 * i * pi / n
            u, v, w = r * cos(a), r * sin(a), sign * length / 2
            vs.append((x + u, y + v, z + w) if vert else (x + u, y - w, z + v))
    fs.extend([tuple(reversed(range(n))), tuple(range(n, n * 2))])
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, j + n, i + n))
    add(vs, fs, ink)


def link(x, y, z, w, h, r, side, ink):
    vs = []
    fs = []
    n, m = 12, 5
    for i in range(n):
        a = i * 2 * pi / n
        up = Vector((cos(a) / w, 0, sin(a) / h)).normalized()
        for j in range(m):
            b = j * 2 * pi / m
            u = w * cos(a) + r * cos(b) * up.x
            v = r * sin(b)
            vs.append((x + (-v if side else u), y + (u if side else v), z + h * sin(a) + r * cos(b) * up.z))
    for i in range(n):
        for j in range(m):
            p = i * m
            q = (i + 1) % n * m
            k = (j + 1) % m
            fs.append((p + j, p + k, q + k, q + j))
    add(vs, fs, ink)


def finish(name, roblox_material, part_color="ffffff"):
    pal = list(dict.fromkeys(inks))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    assert len(mesh.polygons) == len(inks)
    for c in pal:
        mesh.materials.append(material(c))
    for p, k in zip(mesh.polygons, inks):
        p.material_index = pal.index(k)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    err = [e for e in bm.edges if not e.is_manifold]
    if err:
        print(name, "Non-manifold", len(err), [tuple(round(q, 4) for q in e.verts[0].co) for e in err[:5]])
    assert not err
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    xyz = [(-v.co.x, v.co.z, v.co.y) for v in mesh.vertices]
    size = [max(t) - min(t) for t in zip(*xyz)]
    centre = [(max(t) + min(t)) / 2 for t in zip(*xyz)]
    # Quantise local vertices to the full signed 16-bit interval.
    scale = min(30000, math.floor(65520 / max(size)))
    q = [tuple(round((a - b) * scale) for a, b in zip(p, centre)) for p in xyz]
    tri = [(*t.vertices, t.material_index) for t in mesh.loop_triangles]
    assert len(tri) < 20000 and len(pal) < 256 and len(q) < 65535
    for a, b, c, k in tri:
        v = (Vector(q[b]) - Vector(q[a])).cross(Vector(q[c]) - Vector(q[a]))
        assert v.length > 0, ("degenerate", a, b, c)
    cm = ["ffffff"] if part_color != "ffffff" else pal
    assert len(cm) == len(pal)
    code = ["".join("%04x" % (i + 32768) for p in q for i in p), "".join("%04x%04x%04x%02x" % t for t in tri)]
    (folder / (name + ".json")).write_text(json.dumps([cm, *code, scale], separators=(",", ":")))
    manifest[name] = dict(
        size=size,
        center=centre,
        triangles=len(tri),
        vertices=len(q),
        material=roblox_material,
        color=part_color,
        palette=pal,
    )
    obj = bpy.data.objects.new(name, mesh)
    sc.collection.objects.link(obj)
    mesh.transform(Matrix.Scale(0.28, 4))
    obj["StudOffset"] = centre
    obj["RobloxMaterial"] = roblox_material
    print(
        name,
        len(tri),
        "triangles, extents",
        *[round(v, 3) for v in size],
        "centre",
        *[round(v, 3) for v in centre],
    )


begin()
oak = "5d503a"
# Two mortised uprights, the track-side foot reaches slightly further down the bank.
box(0, 0, 3.065, 20.92, 0.815, 0.765, oak, 0.042)
for x, bottom in [(-7.55, -17.10), (7.55, -17.92)]:
    top = 2.69
    box(x, 0, (top + bottom) / 2, 0.745, 0.765, top - bottom, oak, 0.033)
finish("TourFrame", "Wood", oak)
begin()
# Three joined, cream-painted planks. Narrow recessed seams between them.
box(0, 0, 0, 12.73, 0.186, 4.035, "977c55", 0.014)
for i, col in enumerate(["e4d9b9", "e9dfc2", "e5dbbd"]):
    for s in [-1, 1]:
        box(0, s * 0.105, (i - 1) * 1.333, 12.735, 0.065, 1.33, col, 0.008)
for s in [-1, 1]:
    box(0, 0, s * 2.029, 12.868, 0.283, 0.066, "cbbc96", 0.01)
    box(s * 6.4, 0, 0, 0.066, 0.283, 3.997, "cfc3a5", 0.01)
finish("EnamelBoard", "Wood")
begin()
for x in (-7.55, 7.55):
    for s in (-1, 1):
        shaft(x, s * 0.418, 3.065, 0.119, 0.035, "352e24", n=14)
        shaft(x, s * 0.45, 3.065, 0.074, 0.058, "786e5f", n=6)
    box(x, 0, 3.486, 0.82, 0.83, 0.088, "625745", 0.016)
    shaft(x, 0, 3.553, 0.134, 0.095, "41392e", True, 8)
for x in (-5.16, 0, 5.16):
    shaft(x, 0, 2.661, 0.112, 0.076, "534b41", True)
    shaft(x, 0, 2.585, 0.04, 0.117, "54544f", True)
    link(x, 0, 2.472, 0.089, 0.107, 0.028, False, "585959")
    link(x, 0, 2.317, 0.083, 0.111, 0.028, True, "858279")
    shaft(x, 0, 2.166, 0.04, 0.15, "494944", True)
    box(x, 0, 2.105, 0.14, 0.36, 0.087, "827f73", 0.011)
    for s in (-1, 1):
        box(x, s * 0.158, 1.964, 0.133, 0.049, 0.294, "78776c", 0.012)
        shaft(x, s * 0.193, 1.89, 0.045, 0.037, "403c35", n=8)
for x in (-6.22, 6.22):
    for z in (-1.842, 1.842):
        for s in (-1, 1):
            shaft(x, s * 0.145, z, 0.042, 0.043, "786d57", n=10)
finish("TourHardware", "Metal")

# Flatten painted overlaps into one watertight raised inlay so there's no decal z fighting.
begin()


def relief(draw, mapcoord, tol=0.015, front=-0.197, rear=-0.116):
    coords = []
    polys = []
    paint = []

    def path(pts, color):
        pts = [Vector((x, -y)) for x, y in pts]
        if sum(p.x * q.y - p.y * q.x for p, q in zip(pts, pts[1:] + pts[:1])) < 0:
            pts.reverse()
        polys.append(list(range(len(coords), len(coords) + len(pts))))
        coords.extend(pts)
        paint.append(color)

    draw(path)
    points, edges, tris, _, __, orig = delaunay_2d_cdt(coords, [], polys, 0, tol, True)
    used = [(f, paint[max(ids)]) for f, ids in zip(tris, orig) if ids and paint[max(ids)]]
    ix = {j: i for i, j in enumerate(sorted({k for f, c in used for k in f}))}
    vs = []
    fs = []
    cs = []
    edge = {}
    n = len(ix)
    for y in [front, rear]:
        for j in ix:
            u, v = points[j]
            X, Z = mapcoord(u, -v)
            vs.append((X, y, Z))
    for t, color in used:
        f = tuple(ix[i] for i in t)
        fs.extend([f, tuple(i + n for i in reversed(f))])
        cs.extend([color, "3a221d"])
        for a, b in zip(f, f[1:] + f[:1]):
            if (b, a) in edge:
                del edge[b, a]
            else:
                edge[a, b] = 1
    for a, b in edge:
        fs.append((a, a + n, b + n, b))
        cs.append("41201d")
    add(vs, fs, cs)


# Hand-shaped, condensed capitals. Each pair of digits is local x/y in cap-height units.
letters = {
    "F": (61, "2,0 61,0 60,18 23,18 23,44 52,44 52,62 23,62 22,100 1,100"),
    "A": (73, "23,1 49,0 73,99 51,100 47,79 24,79 20,100 0,99", "27,62 36,22 44,62"),
    "R": (
        69,
        "1,0 37,0 50,2 60,8 65,19 65,41 62,49 56,56 49,59 69,99 45,100 29,62 22,62 22,100 1,100",
        "22,17 35,17 41,19 44,24 44,37 41,43 36,45 22,45",
    ),
    "M": (84, "1,0 25,0 42,47 58,0 83,0 84,100 63,100 63,43 48,83 35,83 20,43 20,100 0,100"),
    "T": (67, "0,0 67,0 66,18 44,18 44,100 23,100 22,18 1,18"),
    "O": (
        68,
        "34,0 49,1 59,6 65,14 67,25 67,76 64,87 57,95 47,99 33,100 19,99 9,94 3,86 1,75 1,24 4,13 11,5 21,1",
        "34,17 41,18 45,23 46,29 46,72 44,79 40,82 34,83 27,82 23,78 22,72 22,28 24,21 28,18",
    ),
    "U": (
        69,
        "1,1 22,0 22,71 24,79 29,82 35,83 42,81 46,76 47,69 47,0 68,0 68,75 65,86 58,95 48,99 34,100 20,99 10,94 4,86 1,76",
    ),
    "W": (94, "0,0 21,0 29,63 39,11 56,11 66,63 73,0 94,0 77,100 57,100 47,54 37,100 16,100"),
    "G": (
        69,
        "35,0 49,1 60,6 66,15 68,30 47,31 46,24 42,19 35,17 28,18 23,23 22,30 22,71 24,79 28,82 35,83 42,81 46,77 47,60 34,60 34,44 68,44 68,94 51,99 34,100 19,99 9,94 3,86 1,75 1,24 4,13 11,5 21,1",
    ),
    "N": (70, "1,0 23,0 49,56 49,0 69,0 69,100 48,100 21,44 21,100 1,100"),
    "I": (22, "0,0 21,0 22,100 0,100"),
    "D": (
        68,
        "1,0 37,0 51,2 61,9 66,18 67,28 67,74 64,86 58,93 48,98 36,100 1,100",
        "22,17 34,17 41,19 45,24 46,31 46,70 44,78 39,82 33,83 22,83",
    ),
    "E": (60, "1,0 60,0 60,17 22,17 22,40 52,40 52,58 22,58 22,82 60,82 60,100 1,100"),
}


def words(msg, span, baseline, h, space):
    items = []
    for i, c in enumerate(msg):
        initial = i == 0 or msg[i - 1] == " "
        size = 1.10 if initial else 1
        items.append((i, c, size, (letters[c][0] * size if c != " " else 28)))
    total = sum(m[-1] for m in items) + space * (len(msg) - 1)
    left = -span * 0.5
    for i, c, size, w in items:
        if c != " ":

            def pigment(path):
                for j, outline in enumerate(letters[c][1:]):
                    path(
                        [tuple(map(float, p.split(","))) for p in outline.split()],
                        None if j else ["80252b", "752129", "7d2026", "792129"][i % 4],
                    )

            height = h * (1.15 if size > 1 else 1) * [1, 0.99, 1.014, 0.994, 1.006][i % 5]
            bias = [-0.008, 0.012, -0.003, 0.008][i % 4]
            relief(
                pigment,
                lambda x, y: (
                    left + size * x * span / total + bias * (y - 50) / 50,
                    baseline + (100 - y) * height / 100 + sin(i * 4) * 0.009,
                ),
                0.01,
                -0.205,
                -0.105,
            )
        left += span * (w + space) / total


words("FARM TOUR", 9.69, 0.172, 1.38, 14)
words("WAGON RIDE", 7.28, -1.693, 1.27, 13)


def wheel(path, x, y, r):
    def ring(c, r, n=24):
        path([(x + r * cos(i * 2 * pi / n), y + r * sin(i * 2 * pi / n)) for i in range(n)], c)

    path(
        [
            (
                x + (r if i % 4 in [0, 1] else r * 0.95) * cos(i * pi / 28),
                y + (r if i % 4 in [0, 1] else r * 0.95) * sin(i * pi / 28),
            )
            for i in range(56)
        ],
        "1e2121",
    )
    ring("363739", r * 0.76)
    ring("ede4c9", r * 0.625)
    ring("b0aa8a", r * 0.474)
    ring("425842", r * 0.331, 16)
    ring("e1c276", r * 0.145, 12)


def tractor(path):
    def p(c, *pts):
        path(pts, c)

    def rect(c, x, y, w, h):
        p(c, (x, y), (x + w, y), (x + w, y + h), (x, y + h))

    dark = "152e2b"
    g = "25563e"
    green = "367352"
    gold = "ddae4d"
    p(
        dark,
        (8, 105),
        (10, 57),
        (17, 45),
        (20, 12),
        (33, 8),
        (95, 10),
        (104, 53),
        (152, 59),
        (166, 74),
        (170, 107),
        (156, 113),
        (138, 109),
        (121, 121),
        (31, 119),
    )
    p(green, (16, 63), (21, 48), (28, 13), (87, 14), (97, 61), (78, 68))
    p("b5d3c8", (28, 19), (50, 18), (50, 57), (23, 50))
    p("dce3ce", (30, 21), (46, 21), (27, 44))
    p("bed2bb", (57, 18), (86, 19), (93, 62), (57, 56))
    p("dae9db", (61, 20), (79, 20), (61, 50))
    rect(dark, 51, 16, 6, 44)
    rect(dark, 14, 6, 86, 8)
    rect(green, 22, 2, 72, 6)
    rect("2c3834", 121, 26, 6, 34)
    rect("242728", 120, 20, 9, 10)
    rect("8a917f", 122, 34, 2, 17)
    p(g, (95, 58), (151, 62), (163, 74), (157, 89), (110, 98), (86, 88))
    p(green, (103, 58), (152, 63), (158, 72), (106, 76))
    p(gold, (103, 76), (160, 73), (159, 79), (103, 82))
    p("f9d992", (155, 64), (161, 66), (164, 72), (155, 71))
    rect(dark, 110, 85, 20, 7)
    rect("274b36", 76, 95, 51, 12)
    rect("8b947d", 81, 105, 29, 4)
    p(dark, (5, 90), (9, 72), (25, 56), (43, 52), (62, 56), (78, 66), (89, 80), (83, 88))
    p(green, (6, 84), (11, 67), (29, 55), (46, 51), (64, 56), (80, 66), (86, 76), (74, 70), (36, 68))
    p(gold, (15, 63), (30, 54), (49, 52), (69, 58), (52, 56), (32, 58))
    wheel(path, 44, 103, 41)
    wheel(path, 142, 114, 29)


def wagon(path):
    def rect(c, x, y, w, h):
        path([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], c)

    path([(2, 73), (169, 73), (163, 110), (156, 116), (12, 116)], "132e2a")
    rect("3f7043", 6, 77, 158, 22)
    rect("c1c78d", 6, 79, 158, 3)
    rect("1f4936", 7, 88, 157, 10)
    for i in range(4):
        rect("163e32", 9 + 49 * i, 74, 5, 31)
    rect("101d24", 5, 102, 160, 8)
    rect("c99244", 8, 100, 157, 3)
    wheel(path, 33, 120, 23)
    wheel(path, 137, 120, 23)
    rect("2f473e", 161, 106, 13, 6)


def rider(path):
    import corn

    corn.draw(lambda pts, c: path([(3 + x * 0.65, 1 + y * 0.53) for x, y in pts], c))


def picture(draw, cx):
    relief(draw, lambda x, y: (cx + (x - 86) * 0.01355, -0.888 + (73 - y) * 0.01240), 0.045, -0.202, -0.117)


picture(tractor, 4.978)


def loadwagon(path):
    rider(path)
    wagon(path)


picture(loadwagon, -4.978)
finish("WagonLettering", "SmoothPlastic")

# Low tapered tub, planted with ivy and clusters of red, coral and ivory blooms.
import random

rnd = random.Random(236)
begin()


def lathe(rings, n, cols):
    vs = []
    fs = []
    inks = []
    for z, r in rings:
        vs.extend((r * cos(i * 2 * pi / n), r * sin(i * 2 * pi / n), z) for i in range(n))
    for k, col in enumerate(cols):
        for i in range(n):
            j = (i + 1) % n
            fs.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
            inks.append(col)
    fs.extend([tuple(reversed(range(n))), tuple(range((len(rings) - 1) * n, len(rings) * n))])
    add(vs, fs, inks + ["372a22", "302117"])


lathe(
    [
        (-0.3, 0.76),
        (0.10, 0.85),
        (0.16, 0.89),
        (0.19, 0.85),
        (0.93, 1.097),
        (0.96, 1.16),
        (1.13, 1.17),
        (1.16, 1.10),
        (1.10, 1.02),
    ],
    18,
    ["37251e", "925441", "522f21", "643d2d", "895640", "573328", "98634c", "593328"],
)


def bud(x, y, z, r, h, c, t, n=6):
    vs = [(x, y, z - h * 0.61), (x, y, z + h)]
    vs.extend((x + r * cos(k * 2 * pi / n), y + r * sin(k * 2 * pi / n), z) for k in range(n))
    faces = [p for i in range(n) for p in [(i + 2, (i + 1) % n + 2, 1), ((i + 1) % n + 2, i + 2, 0)]]
    add(vs, faces, [t, c] * n)


for i in range(30):
    a = i * 2.4
    r = 1.04 * math.sqrt((i + 0.5) / 30)
    bud(
        cos(a) * r,
        sin(a) * r,
        1.19 + 0.55 * (1 - r * r),
        0.49,
        0.62,
        "1f331b",
        rnd.choice(["3d5621", "2d471f", "294325"]),
    )
for i in range(102):
    a = i * 2.39996
    r = 0.48 + rnd.random() * 0.66
    z = 1.53 + 0.59 * (1 - r) + rnd.uniform(-0.16, 0.24)

    def pt(t, side, d):
        return ((r + t) * cos(a) - side * sin(a), (r + t) * sin(a) + side * cos(a), z + d)

    end = rnd.uniform(-0.54, 0.27) if r > 0.75 else rnd.uniform(0.02, 0.45)
    ln = rnd.uniform(0.45, 0.83)
    v = [
        pt(0, 0, 0),
        pt(ln * 0.5, -0.19, end * 0.29 + 0.09),
        pt(ln * 0.5, 0, end * 0.29 + 0.18),
        pt(ln * 0.5, 0.19, end * 0.29 + 0.09),
        pt(ln, 0, end),
        pt(ln * 0.48, 0, end * 0.2),
    ]
    add(
        v,
        [(0, 1, 2), (2, 1, 4), (0, 2, 3), (3, 2, 4), (5, 1, 0), (4, 1, 5), (3, 5, 0), (4, 5, 3)],
        ["375323", "375323", rnd.choice(["517033", "64823a", "42692e"]), "4a6928"] + ["213b20"] * 4,
    )
for i in range(27):
    a = i * 2.4
    r = math.sqrt((i + 0.4) / 27) * 1.36
    x, y = cos(a) * r, sin(a) * r
    z = 2.49 - 0.52 * r * r + rnd.uniform(-0.09, 0.09)
    shaft(x, y, z - 0.26, 0.038, 0.58, "2d4319", True, n=5)
    c, t = rnd.choice(
        [
            ("9b1824", "d8352d"),
            ("8b1326", "ce243e"),
            ("b23728", "f85636"),
            ("a82320", "ee3431"),
            ("c0a17a", "f8e9cd"),
        ]
    )
    for j in range(5):
        b = j * 2.4
        bud(x + cos(b) * 0.15, y + sin(b) * 0.15, z + rnd.uniform(-0.05, 0.05), 0.139, 0.15, c, t, n=5)
    bud(x, y, z + 0.07, 0.137, 0.15, c, t, n=5)
    bud(x + 0.01, y, z + 0.21, 0.053, 0.05, "d18726", "ffdd87", n=5)
finish("GeraniumTub", "SmoothPlastic")
# For preview only, translate the centered planter to the base of the right post.
sc.objects["GeraniumTub"].location = (7.55 * 0.28, -1.46 * 0.28, -16.6 * 0.28)
(folder / "manifest.json").write_text(json.dumps(manifest, indent=2))
bpy.context.view_layer.update()
for a in bpy.context.screen.areas:
    if a.type == "VIEW_3D":
        s = a.spaces.active
        s.shading.type = "SOLID"
        s.shading.color_type = "MATERIAL"
        s.overlay.show_overlays = False
        s.region_3d.view_rotation = Matrix.Rotation(pi / 2, 3, "X").to_quaternion()
        s.region_3d.view_location = (0, 0, -2.14)
        s.region_3d.view_distance = 11
        s.region_3d.view_perspective = "ORTHO"
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "FLAT"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_specular_highlight = False
sc.display.shading.background_type = "WORLD"
sc.world = bpy.data.worlds.new("Backdrop")
sc.world.color = (0.19, 0.29, 0.39)
sc.render.resolution_x = 1450
sc.render.resolution_y = 510
sc.render.resolution_percentage = 100
sc.render.filepath = str(folder / "Face.png")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "Farm Tour Wagon Ride.blend"))
cam = bpy.data.cameras.new("Preview")
ob = bpy.data.objects.new("Preview", cam)
sc.collection.objects.link(ob)
sc.camera = ob
cam.type = "ORTHO"
cam.ortho_scale = 4.12
ob.location = (0, -12, 0)
ob.rotation_euler = (pi / 2, 0, 0)
bpy.ops.render.render(write_still=True)


cam.ortho_scale = 6.65
ob.location = (0, -12, -1.955)
sc.render.resolution_x = 860
sc.render.resolution_y = 856
sc.render.filepath = str(folder / "Frame.png")
bpy.ops.render.render(write_still=True)
