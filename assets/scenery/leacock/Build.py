import bpy, math, random, json, struct, base64
import numpy as np
from mathutils import Vector as V, Matrix as M
from math import pi, sin, cos, radians
from pathlib import Path

root = Path(__file__).resolve().parent
random.seed(87)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Leacock | Crossing Lane"
pal = "b7aa8e b7a88e 503932 392d2b a78869 cfcabc 19242b 2c3030 48453e 735949 624533 979797 256887 34452b 813d38 212325".split()
mat = bpy.data.materials.new("Leacock | painted boards and zinc")
mat.use_nodes = True
nt = mat.node_tree
shader = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
pix = np.ones((4, 1024, 1024, 4), dtype=np.float32)
y, x = np.mgrid[0:256, 0:256]
rng = np.random.default_rng(88)
for i, k in enumerate(pal):
    roof = False
    j = (x - 8) % (24 if roof else 16)
    tone = (
        rng.normal(0, 3, x.shape)
        + rng.normal(0, 3, (1, 256))
        + np.sin(x * 1.8 + y * 0.017) * 4
        + np.sin(x * 0.09 + y * 0.045) * 3
    )
    dx = 0 * x
    dy = 0 * x
    if i in [0, 1, 10]:
        j = (y if i == 1 else x) % 12
        tone += np.select([j == 0, j == 1], [-42, 17], 0)
        dx = np.select([j == 0, j == 1], [40, -38], 0)
    elif i in [2, 3, 4]:
        tone += np.where((y % 16 == 0) | ((x + y // 16 * 16) % 32 == 0), -23, 0)
        dy = np.select([y % 16 == 0, y % 16 == 1], [31, -28], 0)
    p = pix[:, i // 4 * 256 : i // 4 * 256 + 256, i % 4 * 256 : i % 4 * 256 + 256, :3]
    p[0] = (np.array(list(bytes.fromhex(k))) + tone[:, :, None]) / 255
    p[1] = np.stack((128 + dx, 128 + dy, 252 + 0 * x), axis=-1) / 255
    p[2] = (
        [180, 183, 220, 214, 211, 158, 55, 125, 192, 171, 208, 129, 72, 232, 180, 152][i]
        - tone[:, :, None] * 0.54
    ) / 255
    p[3] = [0, 0, 0, 0, 0, 2, 29, 63, 0, 0, 0, 150, 18, 0, 0, 30][i] / 255
for i, lab in enumerate(["Base Color", "Normal", "Roughness", "Metallic"]):
    im = bpy.data.images.new("Leacock " + lab, width=1024, height=1024, alpha=False)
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
stats = {}


def begin(name):
    global nm, vs, fs, uvs
    nm = name
    vs = []
    fs = []
    uvs = []


def place(x, y, a=0, h=0):
    global O, R
    O = V((x, y, h))
    R = M.Rotation(radians(a), 3, "Z")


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
    if m in [0, 1, 2, 3, 4, 10]:
        for f in faces:
            p = [V(pts[j]) for j in f]
            a, b = p[1] - p[0], p[-1] - p[0]
            if len(f) != 4 or (p[0] + a + b - p[2]).length > 0.001 or min(a.length, b.length) < 2:
                raw(p, [tuple(range(len(p)))], m)
                continue
            l = 15 if m == 4 else 20
            nx, ny = math.ceil(a.length / l), math.ceil(b.length / l)
            for ix in range(nx):
                for iy in range(ny):
                    raw(
                        [
                            p[0] + a * ((ix + s) / nx) + b * ((iy + t) / ny)
                            for s, t in [(0, 0), (1, 0), (1, 1), (0, 1)]
                        ],
                        [(0, 1, 2, 3)],
                        m,
                    )
    else:
        raw(pts, faces, m)


def raw(pts, faces, m):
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
        tx = min(238, w * (15 if m == 4 else 11))
        ty = min(238, h * (14 if m in [1, 4] else 11))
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


# Dimensions in studs, front curb at y=16 and yard datum at 15.25
def roof(w, d, e, r, mat=2, over=1.05):
    a = math.atan2(r, w * 0.5)
    l = (w * 0.5 + over) / cos(a)
    for sign in (-1, 1):
        rot = M.Rotation(sign * a, 3, "Y")
        x = sign * (w * 0.5 + over) * 0.5
        z = e + r - l * sin(a) * 0.5
        box(x, 0, z, l + 0.08, d + over * 2, 0.42, mat, rot)
        for y in [-d / 2 - over, d / 2 + over]:
            box(x, y, z - 0.23, l + 0.07, 0.24, 0.76, 5, rot)
        box(x * 2, 0, e - over * math.tan(a) - 0.23, 0.42, d + over * 2 + 0.22, 0.58, 5)
    box(0, 0, e + r + 0.19, 0.68, d + over * 2 + 0.26, 0.25, mat)


def house(x, y, w, d, e, r, a=0, side=0, base=4.6, mat=2, low=-5):
    place(x, y, a)
    box(0, 0, (base + low) / 2, w + 0.14, d + 0.14, base - low, 4)
    if base > 0:
        box(0, 0, base, w + 0.42, d + 0.42, 0.28, 9)
    add(
        [
            (u, v, z)
            for v in [-d / 2, d / 2]
            for u, z in [(-w / 2, base), (w / 2, base), (w / 2, e), (0, e + r), (-w / 2, e)]
        ],
        [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, i + 5, (i + 1) % 5 + 5, (i + 1) % 5) for i in range(5)],
        side,
    )
    for i in [-1, 1]:
        for j in [-1, 1]:
            box(w / 2 * i, d / 2 * j, (e + base) / 2, 0.47, 0.47, e - base, 5)
    roof(w, d, e, r, mat)


def win(x, z, w=3.9, h=6, style=0):
    box(x, -0.135, z, w + 0.52, 0.35, h + 0.56, 5)
    box(x, -0.33, z, w, 0.09, h, 6)
    box(x, -0.415, z, w, 0.115, 0.19, 5)
    box(x, -0.26, z - h / 2 - 0.22, w + 0.83, 0.74, 0.25, 5)
    if style in (1, 3):
        for s in (-1, 1):
            box(x + s * (w / 2 + 0.97), -0.19, z, 1.43, 0.33, h + 0.37, 7)
            for q in (-1, 1):
                box(x + s * (w / 2 + 0.97), -0.4, z + q * h * 0.234, 1.13, 0.12, h * 0.409, 15)
    if style >= 2:
        for s in (-1, 1):
            box(x + s * (w / 6), -0.418, z, 0.08, 0.1, h, 5)
            box(x, -0.42, z + s * (h / 4), w, 0.1, 0.09, 5)


def door(x, z=0, w=4, h=8, m=10, glass=True):
    box(x, -0.16, z + h / 2, w + 0.64, 0.4, h + 0.52, 5)
    box(x, -0.42, z + h * 0.5, w, 0.19, h, m)
    if glass:
        box(x, -0.55, z + h * 0.645, w * 0.81, 0.1, h * 0.53, 6)
        box(x, -0.56, z + h * 0.183, w * 0.81, 0.105, h * 0.26, 8)
    box(x + w * 0.37, -0.69, z + h * 0.44, 0.16, 0.28, 0.64, 11)
    box(x, -0.42, z + 0.09, w + 0.7, 1.15, 0.21, 8)


def windows(xs, z, w=3.9, h=6, style=0):
    for x in xs:
        win(x, z, w, h, style)


def chimney(x, y, h):
    place(x, y)
    box(0, 0, (h - 3) / 2, 3.2, 3.3, h + 3, 4)
    box(0, 0, h, 3.53, 3.68, 0.62, 8)
    for s in [-1, 1]:
        box(s * 0.69, 0, h + 0.85, 0.94, 1.28, 1.2, 9)


def ac(x, z):
    box(x, -1.1, z, 3, 1.65, 1.82, 5)
    box(x, -1.975, z, 2.56, 0.16, 1.44, 8)
    for j in range(7):
        box(x, -2.08, z - 0.6 + j * 0.2, 2.48, 0.11, 0.055, 11)


def rail(a, b, y, z, rise=0):
    n = max(1, round((b - a) / 7))
    for i in range(n + 1):
        x = a + (b - a) * i / n
        box(x, y, z + rise * i / n + 1.97, 0.43, 0.43, 4.1, 5)
        box(x, y, z + rise * i / n + 4.02, 0.61, 0.61, 0.29, 5)
    for h in [0.58, 3.68]:
        rod((a, y, z + h), (b, y, z + rise + h), 0.29, 5)
    n = max(1, round((b - a) / 0.87))
    for i in range(1, n):
        box(a + (b - a) * i / n, y, z + rise * i / n + 2.1, 0.16, 0.17, 3.08, 5)


def porch(x, y, a, w, h, n):
    place(x, y, a)
    box(0, 2.8, (h - 4) * 0.5, w, 5.8, h + 4, 1)
    box(0, 2.8, h - 0.12, w + 0.3, 6, 0.29, 5)
    for i in range(n):
        v = h - (i + 1) * h / n
        box(0, -i * 1.07 - 0.57, (v - 3) / 2, 6.6, 1.11, v + 3, 9)
        box(0, -i * 1.07 - 0.58, v, 6.74, 1.16, 0.15, 5)
    rail(-w / 2, -3.3, 0, h)
    rail(3.3, w / 2, 0, h)
    for s in (-1, 1):
        place(x, y, a)
        base = O.copy()
        rot = R.copy()
        for xx, depth, z, dz in [(s * w / 2, 5.5, h, 0), (s * 3.34, -n * 1.07, h, -h)]:
            global dummy
            p = base + rot @ V((xx, 0, 0))
            place(p.x, p.y, a + (90 if depth > 0 else -90))
            rail(0, abs(depth), 0, z, dz)


begin("Homestead")
house(121, 67, 29, 48, 24, 7, 90, 1, 10.35, 2)
place(97, 67, -90)
windows([-8, 8], 5.5, 3.45, 5)
windows([-8, 8], 16.6, 3.6, 6.8)
windows([-5, 5], 24.8, 2.3, 2.6)
chimney(95.8, 67, 31.8)
place(121, 52.5)
win(-18, 19.45, 3.6, 5.85)
place(121, 81.5, 180)
windows([-17, -7, 5, 17], 21.24, 3.5, 3.89)
house(154.5, 65, 22, 22, 22.6, 6, 90, 1, 10.35)
place(154.5, 54)
windows([-4.55, 0, 4.55, 9.1], 17.05, 3.66, 6.6)
win(3, 6.1)
place(165.5, 65, 90)
windows([-4.4, 5], 16.9)
windows([-4.4, 5], 6.5)
place(154.5, 76, 180)
windows([-6, 0, 6], 16.9)
house(129, 45.5, 37, 26, 15.9, 6, 0, 1, 7.8)
place(129, 32.5)
windows([-9.3, 0, 9.3], 11.5, 3.86, 6.25, 1)
ac(9.3, 9.4)
place(147.5, 45.5, 90)
door(-5.65, 4.3)
win(1.5, 10.8, 3.6, 5, 1)
place(104, 52.5)
door(-0.25, 4.3)
win(4, 10.1, 2.7, 5.4)
place(104, 49.6)
box(0, 0, 14.85, 13.9, 7.9, 0.62, 2, M.Rotation(0.14, 3, "X"))
for s in [-1, 1]:
    box(6 * s, -3, 9.4, 0.43, 0.43, 10.3, 5)
porch(104, 46.7, 0, 12, 4.3, 6)
porch(153.3, 42.2, 90, 12.9, 4.3, 6)
place(129, 29)
rail(-5, 10, 0, 0.71)
box(2.5, 1.7, -0.7, 15.4, 3.65, 2.2, 8)
# Screened veranda
place(121, 87.1)
box(0, 0, 2.85, 38, 11.6, 8.5, 4)
box(0, 0, 11.27, 37.9, 11.5, 8.6, 6)
for i in range(9):
    box(-18.9 + 4.725 * i, 5.81, 11.22, 0.34, 0.4, 9.2, 5)
for s in [-1, 1]:
    for q in [-5.5, 0, 5.5]:
        box(s * 19, q, 11.23, 0.35, 0.35, 9, 5)
for z in [7.1, 15.62]:
    box(0, 0, z, 38.6, 12, 0.45, 5)
add(
    [(x, y, 15.8) for x, y in [(-20, -6.7), (20, -6.7), (20, 6.7), (-20, 6.7)]]
    + [(-13, 0, 19.6), (13, 0, 19.6)],
    [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4), (3, 2, 1, 0)],
    3,
)
place(129, 26.8)
box(2, 2.8, -0.54, 16.7, 5.7, 2.5, 8)
finish()

begin("LeacockStore")
# Long shop, lower side entrance and cross-gabled service wing
house(264, 74, 46, 104, 20.4, 11.4, 0, 0, 4.25, 2)
house(290, 77, 18, 112, 15.3, 5.7, 0, 0, 4.15, 2)
place(290, 21)
windows([-2.2, 2.2], 8.15, 3.78, 6.3, 2)
place(264, 22)
win(0, 22.3, 4, 6, 2)
ac(0, 20)
box(0, -0.18, 19.4, 45, 0.32, 0.23, 0)
# Low garage apron
place(260.9, 27.8)
box(0, 0, 4.8, 39.7, 14.1, 14, 4)
box(0, -0.3, 13.32, 40.4, 15.2, 0.5, 2, M.Rotation(0.18, 3, "X"))
box(0, -7.8, 11.78, 40.5, 0.4, 0.55, 5)
place(260.9, 20.75)
for x in [-12.8, 0, 12.8]:
    box(x, -0.24, 5.26, 12, 0.45, 10.72, 5)
    box(x, -0.54, 5.15, 11.37, 0.24, 10.35, 0)
    for z in [2.4, 4.9, 7.4]:
        box(x, -0.705, z, 11.35, 0.11, 0.115, 9)
    for j in range(4):
        box(x + (j - 1.5) * 2.65, -0.72, 8.58, 2.36, 0.135, 1.49, 6)
place(240.75, 39, -90)
for x in [-8.7, 0.1, 8.9]:
    win(x, 6.3, 7.35, 6, 2)
place(286, 20)
box(0, -2, 11.3, 18, 5.6, 0.36, 2, M.Rotation(0.14, 3, "X"))
box(-7, -4.38, 5.4, 0.4, 0.4, 11, 5)
place(299, 21, 90)
windows([10, 24, 31, 75, 81], 7.7, 3.96, 6, 2)
box(44, -0.25, 5.32, 8.6, 0.58, 10.8, 5)
for u in [42, 46]:
    box(u, -0.62, 5.16, 3.96, 0.24, 10.12, 15)
    box(u, -0.78, 5.58, 3.55, 0.15, 8.83, 6)
    box(u + (0.0 if u == 42 else -0.1), -0.9, 4.52, 3.56, 0.15, 0.19, 7)
    box(u + (1.54 if u == 42 else -1.54), -1.08, 4.53, 0.13, 0.18, 2.1, 11)
for u in [38.5, 49.5]:
    box(u, -0.39, 9.65, 0.59, 0.72, 1.73, 7)
    box(u, -0.82, 9.66, 0.4, 0.21, 1, 5)
door(97, 0.1, 8, 10, 1, False)
for x in [4, 17, 36, 50, 71, 90, 105]:
    cyl(x, -2.32, -1, 0.34, 5.83, 15, 10)
    cyl(x, -2.32, 4.8, 0.36, 0.14, 7, 10)
place(264, 126, 180)
windows([-12, -3, 6, 15], 11.3, 3.8, 5.9, 2)
win(0, 23.7, 3.1, 4.6)
place(241, 106, -90)
windows([-12, -1], 11.6, 4, 5.8)
# Shingled covered wing with three dormers
house(215, 77, 39, 64, 14, 13.7, 90, 0, 5.3, 2)
place(183, 77, -90)
windows([-11, 11], 8.3, 3, 5)
chimney(182, 76, 28.1)
place(215, 57.5)
box(0, -0.25, 5.7, 63.1, 0.49, 12.6, 10)
place(215, 57)
windows([-24, -14, 13, 23], 6.1, 6.5, 5.65, 2)
door(0, 0, 5.3, 9, 10)
place(215, 53.75)
box(0, 0, 12.41, 65.2, 10.4, 0.44, 2, M.Rotation(0.254, 3, "X"))
box(0, -5.1, 10.98, 65.5, 0.55, 0.65, 5)
box(0, -4.63, 10.42, 64.6, 0.71, 0.68, 10)
for u in [-31, -11, 11, 31]:
    box(u, -4.63, 5.23, 0.76, 0.76, 10.5, 10)
    box(u, -4.63, 0.54, 1, 1, 1.17, 4)
    for sign in [-1, 1]:
        if abs(u + sign * 3) < 31:
            rod((u, -4.63, 7.6), (u + sign * 3, -4.63, 10.4), 0.47, 10)
for u, wd in [(194, 7.6), (215, 14), (236, 7.6)]:
    house(u, 62, wd, 12.6, 20.5 if u != 215 else 21.7, 3.96 if u != 215 else 5, 0, 0, 12.8, 2, 11.5)
    place(u, 55.7)
    if u != 215:
        win(0, 17.4, 4, 5.2, 2)
    else:
        box(0, -0.29, 17, 10.6, 0.62, 9.41, 5)
        for j in [-1, 1]:
            box(j * 2.47, -0.73, 17, 4.82, 0.32, 8.74, 10)
            for sign in [-1, 1]:
                rod(
                    (j * 2.47 - 2.2, -0.95, 17 - sign * 4.15),
                    (j * 2.47 + 2.2, -0.95, 17 + sign * 4.15),
                    0.22,
                    9,
                )
place(211, 96.5, 180)
windows([-19, -10, 8, 18], 10.1, 3.63, 5.35)
door(0, 5.96, 4, 6.63)
box(0, -3, 5.72, 12, 6, 0.5, 9)
for i in [-5.5, 5.5]:
    box(i, -5, 2.9, 0.56, 0.56, 5.6, 5)
for i in range(2):
    box(0, -6.58 - i, 5.26 - 0.4 * i, 6.5, 1.2, 0.63, 9)
for u, v in [(264, 47), (264, 104), (213, 77)]:
    place(u, v)
    z = 31.5 if u == 264 else 27.5
    cyl(0, 0, z - 1, 0.43, 4, 11)
    cyl(0, 0, z + 2.85, 0.75, 0.35, 7)
place(211, 96.5, 180)
for s in [-1, 1]:
    rod((s * 3.2, -6, 9.14), (s * 3.2, -8, 8.23), 0.25, 5)
    box(s * 3.2, -7.91, 6.35, 0.31, 0.31, 3.82, 5)
    box(s * 3.2, -6, 7.53, 0.31, 0.31, 3.38, 5)
    box(s * 5.7, -6, 7.53, 0.31, 0.31, 3.38, 5)
    rod((s * 3.2, -6, 9.14), (s * 5.7, -6, 9.14), 0.26, 5)
    rod((s * 5.7, -6, 9.14), (s * 5.7, 0, 9.14), 0.26, 5)
finish()

begin("Garden")
house(188, 133, 9.4, 12, 13.2, 3.4, 90, 1, 6, 2, 3)
place(188, 128.3)
door(0, 5.75, 6.5, 6.85, 5, False)
box(0, -0.65, 9.12, 0.13, 0.14, 6.71, 8)
place(219, 130, 90)
cyl(0, 0, -1, 10.8, 10.55, 9, 40)
cyl(0, 0, 9.5, 11, 0.46, 5, 40)
cyl(0, 0, 9.91, 10.44, 0.12, 12, 40)
for j in range(20):
    a = pi * j / 10
    box(10.78 * cos(a), 10.78 * sin(a), 5.3, 0.45, 0.43, 8.73, 8)
for u in [-1, 1]:
    rod((u * 1.3, -13, 2), (u * 1.3, -10.3, 11.9), 0.18, 11)
for j in range(7):
    box(0, -12.43 + 0.34 * j, 4 + j * 1.24, 2.84, 0.24, 0.19, 11)
# garden box and white deck
place(196, 112)
box(0, 0, 5.04, 12.34, 6.4, 2.96, 9)
for u in [-3, 3]:
    box(u, 0, 6.5, 5.55, 5.8, 0.65, 13)
place(219, 112)
box(0, 0, 5.04, 12.34, 6.4, 2.96, 9)
for u in [-3, 3]:
    box(u, 0, 6.5, 5.55, 5.8, 0.65, 13)
# heat pumps
for x, y in [(277, 18.9), (301.1, 31), (152, 78.2)]:
    place(x, y)
    box(0, 0, 1.4, 3.5, 3.5, 3.5, 8)
    cyl(0, 0, 3.17, 1.4, 0.17, 7)
    for j in range(6):
        box(0, -1.8, 0.53 + j * 0.4, 3.4, 0.12, 0.12, 11)
# pool-side service trailer and refuse bin
place(308, 111)
box(0, 0, 6.8, 12, 23, 10.4, 8)
for z in [1.6, 11.95]:
    box(0, 0, z, 12.46, 23.29, 0.6, 11)
for i in [-1, 1]:
    for j in [-1, 1]:
        box(i * 6, j * 11.41, 6.73, 0.32, 0.34, 10.4, 11)
    for j in [1, 5]:
        box(i * 6.1, j, 2.05, 1.5, 3.27, 4.1, 15)
rod((-5, -11, 2), (0, -17, 2), 0.55, 11)
rod((5, -11, 2), (0, -17, 2), 0.55, 11)
place(324, 79)
box(0, 0, 2.35, 9.8, 6.1, 5.33, 13)
box(0, 0, 5.12, 10.35, 6.6, 0.67, 15, M.Rotation(0.1, 3, "X"))
for x in range(-4, 5):
    box(x, 0, 5.56, 0.26, 6.37, 0.24, 7, M.Rotation(0.1, 3, "X"))
for x in [-5, 5]:
    box(x, 0, 3.3, 0.65, 5.8, 0.78, 8)
finish()
begin("PicketFence")


def picket(x, y, d, a, z1, z2):
    place(x, y, a)
    n = round(d / 9)
    for j in range(n + 1):
        x = d * j / n
        h = z1 + (z2 - z1) * j / n
        box(x, 0, h + 1.54, 0.61, 0.61, 6.75, 5)
        box(x, 0, h + 4.96, 0.78, 0.78, 0.25, 5)
        lathe(x, 0, [(h + 5, 0.37), (h + 5.48, 0.05)], 5, 4)
    for dz in [0.88, 3.56]:
        rod((0, 0, z1 + dz), (d, 0, z2 + dz), 0.31, 5)
    for j in range(round(d / 0.73)):
        t = (j + 0.5) / round(d / 0.73)
        x = d * t
        h = z1 + (z2 - z1) * t
        box(x, -0.24, h + 1.74, 0.49, 0.24, 4.68, 5)
        box(x, -0.24, h + 4.03, 0.34, 0.24, 0.34, 5, M.Rotation(pi / 4, 3, "Y"))


picket(95, 81, 29, 90, 1.45, 5.59)
picket(95, 110, 33, 90, 5.59, 6.4)
picket(95, 81, 10, 0, 1.51, 1.51)
picket(165.5, 69, 17.5, 0, 0.44, 0.44)
picket(192, 118, 43, 0, 5.74, 5.74)
finish()
begin("PastureRails")


def fence(x, y, d, a, lo, hi):
    place(x, y, a)
    n = round(d / 11)
    for j in range(n + 1):
        h = lo + (hi - lo) * j / n
        box(d * j / n, 0, h + 1, 0.67, 0.68, 7.3, 5)
        box(d * j / n, 0, h + 4.62, 0.77, 0.77, 0.27, 5)
    for z in [0.86, 2.02, 3.18, 4.27]:
        rod((0, 0, lo + z), (d, 0, hi + z), 0.35, 5)


fence(277, 144, 166, 0, 6.63, 6.63)
fence(443, 144, 53, -90, 6.63, 5.6)
place(24, 143)
box(127, 0, 3.6, 254, 0.85, 12, 5)
box(127, 0, 9.65, 254.4, 1.05, 0.28, 5)
for i in range(27):
    box(9.77 * i, 0, 4, 0.98, 1, 11.67, 5)
# Retaining wall and chain-link mesh
place(316, 86)
box(64, 0, 1.81, 128, 1.09, 9.72, 5)
box(64, 0, 6.74, 128, 1.28, 0.32, 5)
box(127.65, -25, 0.6, 1.1, 51, 12.2, 5)
box(-0.1, 18, 2.15, 0.94, 37, 10.6, 5)
for j in range(14):
    cyl(j * 9.82, 0, 6.7, 0.14, 5.5, 11, 8)
for z in [7, 12.12]:
    box(64, 0, z, 128, 0.21, 0.21, 11)
for s in [-1, 1]:
    for j in range(-4, 114):
        x = j * 1.15
        if x >= 127.7 or x + 5 < 0:
            continue
        a = max(0, -x)
        b = min(5, 127.7 - x)
        if b - a > 0.05:
            rod((x + a, 0, 9.55 + s * (a - 2.5)), (x + b, 0, 9.55 + s * (b - 2.5)), 0.046, 11)
box(64, -0.7, 3.66, 128, 0.13, 0.13, 8)
for j in range(13):
    box(4 + 9.9 * j, -0.75, 3.72, 0.74, 0.42, 0.85, 7)
finish()
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type == "VIEW_3D":
            a.spaces.active.region_3d.view_location = V((236, 73, 9))
            a.spaces.active.region_3d.view_distance = 365
            a.spaces.active.shading.color_type = "TEXTURE"
(root / "dims.json").write_text(json.dumps(stats, indent=1))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root / "Leacock.blend"))
