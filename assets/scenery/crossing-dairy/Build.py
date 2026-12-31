import bpy, math, random, json, struct, base64
import numpy as np
from mathutils import Vector as V, Matrix as M
from math import pi, sin, cos, radians
from pathlib import Path

root = Path(__file__).resolve().parent
grid = np.array(json.loads((root / "grade.json").read_text())) / 100


def H(x, y):
    i, j = int(x / 5), int(y / 5)
    s = x / 5 - i
    t = y / 5 - j
    return (grid[j, i] * (1 - s) + grid[j, i + 1] * s) * (1 - t) + (
        grid[j + 1, i] * (1 - s) + grid[j + 1, i + 1] * s
    ) * t


random.seed(87)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Dairy | Crossing Lane"
pal = "bfbcb0 789987 a6aeb1 48494d 242e40 a4a39a 893933 433126 20303a d4d0bf 5a4331 9ba19c 817d74 3c5228 6c766e 282a29".split()
mat = bpy.data.materials.new("Dairy | painted boards and zinc")
mat.use_nodes = True
nt = mat.node_tree
shader = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
pix = np.ones((4, 1024, 1024, 4), dtype=np.float32)
y, x = np.mgrid[0:256, 0:256]
rng = np.random.default_rng(88)
for i, k in enumerate(pal):
    roof = i in [1, 2, 14]
    j = (x - 8) % (24 if roof else 16)
    tone = (
        rng.normal(0, 3, x.shape)
        + rng.normal(0, 3, (1, 256))
        + np.sin(x * 1.8 + y * 0.017) * 4
        + np.sin(x * 0.09 + y * 0.045) * 3
    )
    dx = 0 * x
    dy = 0 * x
    if roof or i in [0, 6, 7, 10]:
        tone += np.select([j == 0, j == 1], [-42, 17], 0)
        dx = np.select([j == 0, j == 1], [40, -38], 0)
    elif i in [3, 4, 5, 12]:
        tone += np.where((y % 16 == 0) | ((x + y // 16 * 16) % 32 == 0), -23, 0)
        dy = np.select([y % 16 == 0, y % 16 == 1], [31, -28], 0)
    p = pix[:, i // 4 * 256 : i // 4 * 256 + 256, i % 4 * 256 : i % 4 * 256 + 256, :3]
    p[0] = (np.array(list(bytes.fromhex(k))) + tone[:, :, None]) / 255
    p[1] = np.stack((128 + dx, 128 + dy, 252 + 0 * x), axis=-1) / 255
    p[2] = (
        [193, 147, 139, 195, 111, 202, 180, 210, 57, 163, 212, 104, 220, 227, 166, 183][i]
        - tone[:, :, None] * 0.54
    ) / 255
    p[3] = [0, 65, 98, 24, 113, 0, 14, 0, 30, 0, 0, 161, 0, 0, 51, 0][i] / 255
for i, lab in enumerate(["Base Color", "Normal", "Roughness", "Metallic"]):
    im = bpy.data.images.new("Dairy " + lab, width=1024, height=1024, alpha=False)
    if i:
        im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(pix[i, ::-1].clip(0, 1).flatten())
    im.update()
    im.filepath_raw = str(root / (lab + ".png"))
    im.file_format = "PNG"
    im.save()
    im.pack()
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = im
    node.location = (-760, 400 - i * 360)
    if i == 1:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.location = (-390, -50)
        nt.links.new(node.outputs[0], nm.inputs["Color"])
        node = nm
    nt.links.new(node.outputs[0], shader.inputs[lab])
S = 1.07
stats = {}


def begin(name):
    global nm, vs, fs, uvs
    nm = name
    vs = []
    fs = []
    uvs = []


def place(u, v, ang=0, h=None):
    global O, R
    O = V(((u - 435) * S, (405 - v) * S, H(u, v) if h == None else h))
    R = M.Rotation(radians(ang), 3, "Z")


def finish():
    mesh = bpy.data.meshes.new(nm)
    mesh.from_pydata(vs, [], fs)
    mesh.update()
    assert not mesh.validate(), nm
    uv = mesh.uv_layers.new()
    for l, q in zip(uv.data, uvs):
        l.uv = q
    obj = bpy.data.objects.new(nm, mesh)
    sc.collection.objects.link(obj)
    mesh.materials.append(mat)
    mesh.calc_loop_triangles()
    a, b = np.array(vs).min(axis=0), np.array(vs).max(axis=0)
    c = (a + b) * 0.5

    def rb(v):
        return [v[0], v[2], -v[1]]

    buf = bytearray()
    for pt in vs:
        buf.extend(struct.pack("<fff", *rb(np.array(pt) - c)))
    for tri in mesh.loop_triangles:
        for v, l in zip(tri.vertices, tri.loops):
            x, y = uvs[l]
            buf.extend(struct.pack("<HHH", v, round(x * 65535), round((1 - y) * 65535)))
    (root / (nm + ".b64")).write_bytes(base64.b64encode(buf))
    stats[nm] = dict(c=rb(c), size=list(map(abs, rb(b - a))), nv=len(vs), nt=len(mesh.loop_triangles))
    print(nm, len(vs), len(mesh.loop_triangles))
    assert len(mesh.loop_triangles) <= 19999


def add(pts, faces, m):
    off = len(vs)
    vs.extend([tuple(O + R @ V(p)) for p in pts])
    for f in faces:
        fs.append(tuple(off + j for j in f))
        p = [V(pts[j]) for j in f]
        n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
        if abs(n.z) < 0.1:
            u = V((-n.y, n.x, 0))
            v = V((0, 0, 1))
        else:
            v = (V((0, 0, 1)) - n * n.z).normalized() if abs(n.z) < 0.999 else V((0, 1, 0))
            u = v.cross(n).normalized()
        x = [a.dot(u) for a in p]
        y = [a.dot(v) for a in p]
        w = max(x) - min(x)
        h = max(y) - min(y)
        tx = min(238, w * (9 if m in [1, 2, 14] else 13))
        ty = min(238, h * 11)
        ox = m % 4 * 256 + 9 + random.random() * (238 - tx)
        oy = m // 4 * 256 + 9 + random.random() * (238 - ty)
        uvs.extend(
            [
                (
                    (ox + (a - min(x)) * tx / max(0.01, w)) / 1024,
                    1 - (oy + (max(y) - b) * ty / max(0.01, h)) / 1024,
                )
                for a, b in zip(x, y)
            ]
        )


def box(x, y, z, w, d, h, m, rot=None):
    c = V((x, y, z))
    r = rot if rot != None else M.Identity(3)
    add(
        [
            c + r @ V((a * w / 2, b * d / 2, g * h / 2))
            for g in [-1, 1]
            for a, b in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        ],
        [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
        m,
    )


def rod(a, b, t, m):
    a = V(a)
    b = V(b)
    box(*((a + b) * 0.5), t, t, (b - a).length, m, (b - a).to_track_quat("Z", "Y").to_matrix())


def lathe(x, y, prof, m, n=18):
    pts = [(x + r * cos(j * 2 * pi / n), y + r * sin(j * 2 * pi / n), z) for z, r in prof for j in range(n)]
    f = [tuple(reversed(range(n))), tuple(range(len(pts) - n, len(pts)))]
    for k in range(len(prof) - 1):
        for j in range(n):
            a = k * n + j
            b = k * n + (j + 1) % n
            f.append((a, b, b + n, a + n))
    add(pts, f, m)


def cyl(x, y, z, r, h, m, n=16):
    lathe(x, y, [(z, r), (z + h, r)], m, n)


def roof(w, d, h, r, m, over=1.15):
    ang = math.atan2(r, w / 2)
    l = (w / 2 + over) / cos(ang)
    for side in [-1, 1]:
        a = side * (w / 2 + over) / 2
        z = h + r - l * sin(ang) / 2
        rot = M.Rotation(side * ang, 3, "Y")
        box(a, 0, z, l + 0.06, d + over * 2, 0.53, m, rot)
        for y in [-d / 2 - over, d / 2 + over]:
            box(a, y, z - 0.18, l + 0.04, 0.26, 0.7, 9, rot)
        box(a * 2, 0, h - over * math.tan(ang) - 0.26, 0.3, d + over * 2 + 0.2, 0.52, 3)
        for q in range(1, max(2, round(d / 3.6))):
            y = (q / max(2, round(d / 3.6)) - 0.5) * d
            box(a, y, z + 0.31, l, 0.105, 0.14, m, rot)
    box(0, 0, h + r + 0.31, 0.75, d + over * 2 + 0.3, 0.28, m)


def shell(w, d, h, r, m=0, tin=2, base=1.2):
    box(0, 0, (base - 6) / 2, w + 0.26, d + 0.26, base + 6, 12)
    add(
        [
            (x, y, z)
            for y in [-d / 2, d / 2]
            for x, z in [(-w / 2, base), (w / 2, base), (w / 2, h), (0, h + r), (-w / 2, h)]
        ],
        [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)],
        m,
    )
    for i in [-1, 1]:
        for j in [-1, 1]:
            box(w / 2 * i, d / 2 * j, h / 2, 0.54, 0.54, h, 9)
    roof(w, d, h, r, tin)


def wall(side, dist, fun, *args):
    global O, R
    o, r = O, R
    R = r @ M.Rotation(radians(side), 3, "Z")
    O = o + R @ V((0, -dist, 0))
    fun(*args)
    O, R = o, r


def window(x, z, w=3, h=4, sh=False):
    box(x, -0.13, z, w + 0.55, 0.34, h + 0.56, 9)
    box(x, -0.34, z, w, 0.14, h, 8)
    for zz in [-0.18, 0.17]:
        box(x, -0.44, z + zz * h, w, 0.14, 0.13, 9)
    box(x, -0.44, z, 0.13, 0.14, h, 9)
    box(x, -0.34, z - h / 2 - 0.26, w + 0.85, 0.74, 0.24, 9)
    if sh:
        for s in [-1, 1]:
            box(x + s * (w * 0.5 + 0.84), -0.19, z, 1.05, 0.35, h + 0.36, 3)


def door(x, w, h, m=7, kind=0, z=0):
    box(x, -0.22, z + h / 2, w + 0.84, 0.45, h + 0.5, 9)
    box(x, -0.5, z + h / 2, w, 0.25, h, m)
    if kind == 0:
        box(x, -0.7, z + h / 2, 0.22, 0.22, h, 9)
        box(x, -0.6, z + h + 0.53, w + 2, 0.65, 0.23, 15)
        for s in [-1, 1]:
            for j in [0, 1]:
                rod(
                    (x + 0.1 * s, -0.69, z + 0.24 + j * (h - 0.48)),
                    (x + (w / 2 - 0.2) * s, -0.69, z + h - 0.24 - j * (h - 0.48)),
                    0.2,
                    9,
                )
    elif kind == 1:
        for j in range(1, int(h / 1.5)):
            box(x, -0.66, z + j * 1.5, w, 0.1, 0.07, 3)
        for j in [-1, 0, 1]:
            box(x + j * w * 0.28, -0.73, z + h * 0.67, w * 0.2, 0.08, 1, 8)
    else:
        box(x, -0.7, z + h * 0.7, w * 0.73, 0.13, h * 0.39, 8)
        box(x + w * 0.32, -0.86, z + h * 0.41, 0.18, 0.3, 0.5, 11)


def vent(z, w):
    box(0, -0.22, z, w, 0.43, w * 1.18, 3)
    for i in range(5):
        box(0, -0.51, z + (i - 2) * w * 0.2, w, 0.25, 0.14, 14)


def row(pos, z, w=3, h=4, sh=False):
    for x in pos:
        window(x, z, w, h, sh)


begin("BankBarn")
place(233, 365, 7, 15.25)
shell(47, 74, 27, 17, 0, 1, 7)
for side in [0, 180]:
    wall(side, 37, vent, 36, 3.8)
    wall(side, 37, row, [-16, -8, 8, 16], 18, 2.3, 4)
    wall(side, 37, door, 0, 10, 10, 0, 0, 18)
    wall(side, 37, door, 0, 13, 10, 7, 1)
    wall(side, 37, row, [-17, -11, 11, 17], 4, 3, 2.6)
wall(-90, 23.5, door, 1, 19, 15, 7, 0, 6)
wall(-90, 23.5, row, [-26, -18, 18, 26], 17, 3.2, 4)
for y in [-31, -23, -15, 15, 23, 31]:
    wall(-90, 23.5, window, y, 4, 3.5, 2.5)
for s in [-1, 1]:
    for y in [-36, 36]:
        cyl(23.9 * s, y, -0.35, 0.24, 26.8, 14, 8)
# Forebay milk room and west equipment bay
place(253, 406, 7, 15.25)
shell(22, 13, 10, 3, 0, 2)
wall(0, 6.5, door, 5, 3.8, 7.7, 14, 2)
wall(0, 6.5, row, [-6, 0], 5, 3.1, 3)
place(200, 343, 7, 15.25)
shell(16, 21, 12, 4, 0, 2)
wall(-90, 8, door, 0, 14, 10, 0, 1)
# High cross-gabled barn section
place(267, 343, 97, 15.25)
shell(38, 43, 25, 9, 0, 2, 6)
for side in [0, 180]:
    if side == 180:
        continue
    wall(side, 21.5, row, [-15, -10, -5, 0, 5, 10, 15], 13, 2.2, 3.2)
    wall(side, 21.5, row, [-14, -9, 9, 14], 4, 2.7, 2.4)
    wall(side, 21.5, door, 0, 6, 8, 6, 2)
    wall(side, 21.5, vent, 28, 3)
wall(90, 19, row, [-14, -6, 2, 10, 17], 16, 3, 5)
for pos in [-11, 8]:
    wall(90, 19, door, pos, 12, 10, 15, 1)
place(275, 377, 7, 15.25)
shell(34, 34, 16, 6, 0, 2)
wall(0, 17, row, [-12, 10], 6, 4, 4)
place(305, 371, 97, 15.25)
shell(36, 33, 12.8, 6, 0, 1)
wall(0, 16.5, door, 0, 8, 9, 7, 0)
wall(0, 16.5, row, [-12, 12], 6, 3.9, 3.4)
for side in [90, -90]:
    boxside = [-12, -6, 0, 6, 12]
    wall(side, 18, row, boxside, 7, 4.4, 4)
finish()
begin("StaveSilos")
for ix, (u, v, r, h, m) in enumerate(
    [(198, 391, 6.7, 63, 4), (201, 408, 7.9, 76, 4), (281, 406, 8.25, 80, 5)]
):
    place(u, v, 7, 15.25)
    cyl(0, 0, -2, r + 0.58, 3.35, 12, 24)
    cyl(0, 0, 1.34, r, h - 1.34, m, 24)
    lathe(
        0,
        0,
        [
            (h - 0.12, r + 0.24),
            (h + 0.69, r + 0.23),
            (h + r * 0.47, r * 0.86),
            (h + r * 0.78, r * 0.55),
            (h + r * 0.89, r * 0.18),
        ],
        11,
        24,
    )
    cyl(0, 0, h + r * 0.88, 1.29, 0.48, 3)
    for z in range(3, h, 4 if ix == 2 else 6):
        cyl(0, 0, z, r + 0.11, 0.14, 3 if ix == 2 else 14, 24)
    for z in [h - 1.1, h * 0.63, h * 0.36]:
        cyl(0, 0, z, r + 0.16, 0.53, 11, 24)
    for angle in range(0, 360, 30):
        a = radians(angle)
        rod((r * cos(a), r * sin(a), h + 0.3), (0.9 * cos(a), 0.9 * sin(a), h + r * 0.88), 0.105, 3)
    for s in [-1, 1]:
        box(0.92 * s, -r - 0.41, h * 0.5, 0.17, 0.24, h + 1, 11)
    for z in range(2, h, 2):
        box(0, -r - 0.44, z, 1.88, 0.24, 0.14, 11)
    cyl(r + 0.65, 0, 0.25, 0.66, h + 1, 14, 10)
    rod((r + 0.65, 0, h + 1), (r * 0.54, 0, h + r * 0.7), 1.16, 14)
    for z in range(5, h, 10):
        box(r + 0.4, 0, z, 2.3, 1.53, 0.28, 3)
finish()
begin("StoneHouse")
place(266, 201, 6, 15.25)
shell(35, 34, 21, 11, 12, 3, 2)
for s in [-90, 90]:
    for z in [6.7, 16.7]:
        wall(s, 17.5, row, [-12, -4, 4, 12], z, 3.15, 5.1, True)
for s in [0, 180]:
    wall(s, 17, row, [-12, -4, 4, 12], 16.8, 3.2, 5, True)
    wall(s, 17, row, [-12, 12], 6.9, 3.3, 5.2, True)
    wall(s, 17, window, 0, 25, 2.8, 3.6)
for yy in [-13, 13]:
    box(3, yy, 30, 3, 3, 10, 7)
    box(3, yy, 35, 3.65, 3.7, 0.68, 12)
    box(3, yy, 35.6, 3.1, 3.1, 0.65, 6)
place(266, 228, 96, 15.25)
shell(21, 51, 16.4, 8.8, 0, 3, 2)
for side in [0, 180]:
    wall(side, 25.5, row, [-5.4, 5.4], 11.8, 2.9, 4.2, True)
    wall(side, 25.5, window, 0, 19.3, 2.5, 2.9)
    wall(side, 25.5, door, 0, 3.7, 7.8, 7, 2, 1)
wall(-90, 10.5, row, [-19, -10, 1, 11, 20], 12.7, 3, 4.4, True)
wall(-90, 10.5, row, [-19, -10, 11, 20], 5.45, 3.4, 4, True)
wall(-90, 10.5, door, 1, 4.5, 7.5, 7, 2, 1.2)
box(-14.3, 0, -0.12, 7.6, 51, 2.9, 12)
box(-14.3, 0, 9.4, 8.55, 52, 0.52, 14, M.Rotation(-0.16, 3, "Y"))
for y0 in [-24, -16, -8, -3, 5, 12, 18, 24]:
    box(-17.4, y0, 4.87, 0.55, 0.55, 8.08, 9)
    box(-17.4, y0, 2, 0.83, 0.86, 1.6, 9)
box(-17.4, 0, 8.42, 0.7, 51, 0.62, 9)
for j in range(3):
    box(-18.65 - j * 0.9, 1, 0.28 - j * 0.4, 1, 7, 1.5, 12)
place(275, 176, 6, 15.25)
shell(24, 20, 16, 7, 0, 3)
for side in [-90, 90]:
    wall(side, 12, row, [-5, 5], 9.8, 3, 5, True)
wall(180, 10, row, [-7, 0, 7], 9, 3, 5, True)
place(239, 247, 5, 15.25)
shell(17, 14, 9, 5, 0, 3)
wall(0, 7, window, 0, 5.5, 3, 4)
finish()
begin("CoachHouses")
place(344, 311, 6, 15.25)
shell(34, 34, 20, 8, 0, 1)
for side in [0, 180, 90, -90]:
    wall(side, 17, row, [-11, 0, 11], 15, 3.6, 4.4)
    if abs(side) == 90:
        for x in [-8.12, 8.12]:
            wall(side, 17, door, x, 12.7, 9.6, 0, 1)
    else:
        wall(side, 17, row, [-11, 11], 5.7, 3.6, 4.2)
        wall(side, 17, door, 0, 4, 8, 7, 2)
place(369, 274, 5, 15.25)
shell(26, 36, 10.9, 6.8, 0, 1)
for side in [-90, 90]:
    wall(side, 13, row, [-12, 12], 6, 3.5, 3.5)
    wall(side, 13, door, 0, 5, 8, 10, 2)
wall(0, 18, door, 0, 16, 9.2, 0, 1)
wall(180, 18, vent, 12.4, 2.6)
place(416, 218, 6, 15.25)
shell(11, 13, 8.5, 3.2, 0, 2)
wall(-90, 5.5, door, 0, 5, 7.6, 14, 2)
place(146, 308, 5, 15.25)
shell(31, 38, 14, 7.5, 0, 2)
for s in [0, 180]:
    wall(s, 19, vent, 17, 2.8)
    wall(s, 19, door, 0, 19, 12, 0, 1)
wall(90, 15.5, row, [-13, -6, 0, 6, 13], 7, 3.5, 4)
box(-6, 0, 21.7, 1.5, 1.5, 7, 3)
place(188, 65, 4, 5.3)
shell(33, 46, 12, 4.7, 0, 2)
wall(0, 23, door, 0, 20, 10, 7, 0)
for side in [-90, 90]:
    for x in [-16, -5, 6, 17]:
        wall(side, 16.5, door, x, 9.5, 10, 15, 1)
finish()
begin("ImplementSheds")
place(142, 470, 2, 15.45)
shell(40, 74, 14, 7, 6, 2, 1.4)
for side in [0, 180]:
    wall(side, 37, door, 0, 18, 12, 0, 1)
    wall(side, 37, vent, 16.6, 3.3)
for side in [-90, 90]:
    wall(side, 20, row, [-29, -20, -11, -2, 7, 16, 25], 9.5, 4.5, 2.6)
for s in [-1, 1]:
    box(s * 20.1, 0, 12.3, 0.28, 74, 2.9, 9)
place(353, 441, 9, 17.9)
roof(40, 57, 13, 6.5, 2)
box(0, 0, -1.65, 41, 58, 4.3, 12)
for side in [-1, 1]:
    box(19.4 * side, 0, 12.4, 1, 57, 1.2, 10)
    box(19.4 * side, 0, 2, 0.83, 57, 3, 10)
    for j in range(6):
        y0 = -28 + j * 11.2
        box(19.4 * side, y0, 6.6, 0.86, 0.88, 13, 10)
        for s in (-1, 1):
            if 0 <= j + s <= 5:
                rod((19.4 * side, y0, 9), (19.4 * side, y0 + s * 3.3, 12.5), 0.5, 10)
        if side == 1:
            box(0, y0, 12.6, 39, 0.6, 0.78, 10)
            for t in [-1, 1]:
                rod((19.4 * t, y0, 12.6), (0, y0, 19.14), 0.67, 10)
            rod((0, y0, 12.6), (0, y0, 19.2), 0.57, 10)
place(357, 406, 99, 17.9)
shell(19, 57, 12.6, 4.4, 10, 2)
wall(0, 28.5, door, 0, 11, 10, 7, 0)
wall(90, 9.5, row, [-22, -14, -6, 2, 10, 18], 7, 4, 4)
finish()

begin("Yard")
place(435, 405, 0, 0)
cyl(0, 0, 18, 32, 7.6, 15, 56)
for j in range(48):
    a = j * pi / 24
    b = (j + 1) * pi / 24
    rod((32.34 * cos(a), 32.34 * sin(a), 27.14), (32.34 * cos(b), 32.34 * sin(b), 27.14), 0.46, 11)
    if j % 3 == 0:
        box(32.34 * cos(a), 32.34 * sin(a), 24, 0.52, 0.52, 6.7, 14)
for pts in [
    [(324, 349), (354, 354), (388, 372), (405, 392)],
    [(323, 390), (336, 395)],
    [(384, 400), (404, 400)],
    [(376, 421), (407, 418)],
    [(324, 392), (322, 414), (292, 422)],
]:
    for (u, v), (x, y) in zip(pts, pts[1:]):
        n = math.ceil(math.hypot(u - x, v - y) / 9)
        for j in range(n + 1):
            a = u + (x - u) * j / n
            b = v + (y - v) * j / n
            h = H(a, b)
            p = V((a - 435, 405 - b, h))
            box(p.x, p.y, h + 1.95, 0.42, 0.42, 5.5, 10)
            if j:
                for z in (1.35, 2.7, 4):
                    rod(last + V((0, 0, z)), p + V((0, 0, z)), 0.22, 11)
            last = p
# Poured concrete service walkway and rising pipe
for (u, v), (x, y) in [((385, 405), (401, 404)), ((401, 404), (407, 405))]:
    rod((u - 435, 405 - v, H(u, v) + 1.2), (x - 435, 405 - y, 27.5), 1, 14)
for u, v in [(178, 442), (196, 433), (278, 449), (271, 490), (270, 505)]:
    place(u, v, 4)
    box(0, 0, 2.3, 6.5, 6.2, 5.3, 9)
    box(0, -3.18, 1.75, 3, 0.28, 3.9, 15)
    box(0, 0, 5, 7.1, 7, 0.32, 2)
for j in range(13):
    for i in range(3 + (j % 4 == 0) + (j > 6)):
        u = 176 + i * 6.1 + j * 0.41 + random.uniform(-0.4, 0.4)
        v = 452 + 6.3 * j + random.uniform(-0.4, 0.4)
        place(u, v, 0)
        for k in range(1 + (i == 1 or (i == 2 and j % 4 != 0))):
            z = k * 5.1
            lathe(0, 0, [(z - 0.4, 2.37), (z + 0.4, 2.99), (z + 4.35, 2.99), (z + 5.03, 2.37)], 9, 9)
place(248, 441, 4)
box(0, 0, 2, 16, 10, 4.66, 12)
box(0, 0, 5.35, 16.6, 10.4, 2.25, 9)
for s in [-1, 1]:
    for x in [-5, 5]:
        cyl(x, s * 4.4, -0.3, 1.42, 1.8, 15, 10)
finish()
begin("KitchenGardens")
for a, b, w, l in [(161, 223, 32, 73), (255, 122, 32, 57), (312, 182, 31, 28), (281, 123, 14, 41)]:
    for j in range(int(l / 5)):
        v = b - l / 2 + j * 5 + 2.5
        for i in range(int(w / 4)):
            u = a - w / 2 + i * 4 + 2
            place(u, v)
            box(0, 0, -0.5, 4.07, 5.07, 1.35, 10)
            if i % 3 != 1:
                box(0, 0, 0.46, 2.6, 5.09, 1.15, 13)
                for s in [-1, 1]:
                    box(0.8 * s, 0, 1.05, 1.7, 4.97, 0.51, 13, M.Rotation(-s * 0.45, 3, "Y"))
finish()
(root / "dims.json").write_text(json.dumps(stats))


# Preview from the south lane
def camera(loc, target, scale):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.object
    cam.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    cam.data.clip_end = 2000
    sc.camera = cam


camera((-55, -537, 301), (-174, 74, 19), 490)
bpy.ops.object.light_add(type="SUN", location=(-115, -200, 270))
sun = bpy.context.object
sun.rotation_euler = (0.55, -0.45, -0.2)
sun.data.energy = 2.4
sun.data.angle = 0.17
sc.world = bpy.data.worlds.new("Overcast")
sc.world.color = (0.62, 0.69, 0.79)
sc.render.engine = "CYCLES"
sc.cycles.samples = 3
sc.render.resolution_x = 1400
sc.render.resolution_y = 880
sc.render.resolution_percentage = 100
sc.unit_settings.scale_length = 0.28
bpy.context.preferences.filepaths.save_version = 0
for s in bpy.data.screens:
    for a in s.areas:
        if a.type == "VIEW_3D":
            a.spaces.active.region_3d.view_perspective = "CAMERA"
            a.spaces.active.clip_end = 3000
            a.spaces.active.shading.color_type = "TEXTURE"
bpy.ops.wm.save_as_mainfile(filepath=str(root / "Crossing Dairy.blend"))
g = bpy.data.meshes.new("Grade preview")
g.from_pydata(
    [((x * 5 - 435) * S, (405 - y * 5) * S, float(grid[y, x])) for y in range(140) for x in range(105)],
    [],
    [(i, i + 105, i + 106, i + 1) for i in range(105 * 139) if i % 105 != 104],
)
obj = bpy.data.objects.new("Grade", g)
sc.collection.objects.link(obj)
m = bpy.data.materials.new("Lawn")
m.diffuse_color = (0.16, 0.22, 0.084, 1)
g.materials.append(m)
sc.render.filepath = str(root / "Check.png")
bpy.ops.render.render(write_still=True)
