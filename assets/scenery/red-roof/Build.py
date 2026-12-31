import bpy, math, random, json, struct, base64
import numpy as np
from mathutils import Vector as V, Matrix as M
from math import pi, sin, cos, radians
from pathlib import Path

root = Path(__file__).resolve().parent
random.seed(87)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Red Roof Dairy"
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
tins = []
baseZ = {
    "RedBankBarn": 0,
    "RedSilos": 0,
    "RedHouse": 5,
    "RedShop": 1.2,
    "RedYard": -3.9,
    "RedFeed": -1.95,
    "RedTank": -5.35,
    "RedGarden": 5.6,
}


def begin(name):
    global nm, vs, fs, uvs
    nm = name
    vs = []
    fs = []
    uvs = []


def placeXY(x, y, ang=0, h=0):
    global O, R
    O = V((x, y, h + baseZ.get(nm, 0)))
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
    if m == 6:
        tins.append((O.copy(), R.copy(), list(pts), list(faces)))
        return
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


for source in ["Barn", "Homestead", "Service", "Landscape"]:
    module = root / (source + ".py")
    exec(compile(module.read_text(encoding="utf-8"), str(module), "exec"), globals())
begin("RoseZinc")
for O, R, pts, faces in tins:
    add(pts, faces, 2)
finish()
# Faded metal panels share the zinc roughness and seam normal map.
pink = mat.copy()
pink.name = "Painted zinc | oxide rose"
nodes = pink.node_tree.nodes
bs = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
t = bs.inputs["Base Color"].links[0].from_socket
m = nodes.new("ShaderNodeMixRGB")
m.blend_type = "MULTIPLY"
m.inputs[0].default_value = 1
m.inputs[2].default_value = (1, 0.46, 0.37, 1)
pink.node_tree.links.new(t, m.inputs[1])
pink.node_tree.links.new(m.outputs[0], bs.inputs["Base Color"])
bpy.data.objects["RoseZinc"].data.materials[0] = pink
(root / "dims.json").write_text(json.dumps(stats, indent=2))


# Preview from the south lane
def camera(loc, target, scale):
    bpy.ops.object.camera_add(location=loc)
    cam = bpy.context.object
    cam.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    cam.data.clip_end = 2000
    sc.camera = cam


camera((-376, -390, 409), (202, -35, 10), 610)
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
bpy.ops.wm.save_as_mainfile(filepath=str(root / "Red Roof Dairy.blend"))
