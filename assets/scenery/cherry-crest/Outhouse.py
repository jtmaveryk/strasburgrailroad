import bpy, math, os, json
from mathutils import Vector as V, Matrix
from math import sin, cos, pi

bpy.ops.wm.read_factory_settings(use_empty=True)
items, pivot, *_ = json.load(open("geometry/OuthouseSource.json", encoding="utf-8-sig"))
assert len(items) == 62
points = []
polys = []
tex = []
tags = []


def add(raw, faces, sc, kind="wood", ax=1, ref=None):
    offset = len(points)
    points.extend(V(v) for v in raw)
    ref = list(map(V, ref if ref is not None else raw))
    c = sum(map(V, raw), V()) / len(raw)
    for f in faces:
        a, b, d = [V(raw[i]) for i in f[:3]]
        n = (b - a).cross(d - a)
        if n.dot(a - c) < 0:
            f = f[::-1]
        polys.append(tuple(offset + i for i in f))
        tags.append(kind)
        u, v = [i for i in range(3) if i != ax]

        def span(j):
            return max(ref[i][j] for i in f) - min(ref[i][j] for i in f)

        w = max((u, v), key=span)
        h = ax if span(ax) > 0.001 else (u if w == v else v)
        low = min(ref[i][w] for i in f)
        base = min(ref[i][h] for i in f)
        x0, x1 = 64 * sc + 3, 64 * sc + 61
        if sc == 12:
            x1 = 892
        y0 = 7 + ((sc * 13 + offset * 3) % max(1, int(990 - min(980, span(h) * 125))))
        if kind == "roof":
            y0 = 11
        uv = []
        for i in f:
            t = (ref[i][w] - low) / max(0.00001, span(w))
            l = (ref[i][h] - base) / max(0.00001, span(h))
            uv.append(((x0 + (x1 - x0) * t) / 1024, (y0 + min(986, span(h) * 125) * l) / 1024))
        tex.append(uv)


def box(center, size, slot, kind="wood", axis=1, angle=0):
    s = V(size) * 0.5
    rot = Matrix.Rotation(angle, 3, "X")
    raw = [
        rot @ V((x * s.x, y * s.y, z * s.z)) + V(center) for x in [-1, 1] for y in [-1, 1] for z in [-1, 1]
    ]
    add(
        raw,
        [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]],
        slot,
        kind,
        axis,
        [rot.transposed() @ p for p in raw],
    )


def board(x, z, w, d, bot, top, slot, side=False):
    b = 0.021
    ring = [
        (-w / 2 + b, -d / 2),
        (w / 2 - b, -d / 2),
        (w / 2, -d / 2 + b),
        (w / 2, d / 2 - b),
        (w / 2 - b, d / 2),
        (-w / 2 + b, d / 2),
        (-w / 2, d / 2 - b),
        (-w / 2, -d / 2 + b),
    ]
    raw = [
        (x + a, bot if h == 0 else (7.02 + 0.223623 * (z + c + 0.244) + 0.17 if side else top), z + c)
        for h in range(2)
        for a, c in ring
    ]
    add(
        raw,
        [list(range(8)), list(range(8, 16))] + [[i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i] for i in range(8)],
        slot,
    )


def rod(a, b, r, slot=14, n=10, r2=None):
    z = (V(b) - V(a)).normalized()
    x = z.orthogonal().normalized()
    y = z.cross(x)
    raw = [
        V(p) + (r if j == 0 else r2 or r) * (x * cos(i * 2 * pi / n) + y * sin(i * 2 * pi / n))
        for j, p in enumerate((a, b))
        for i in range(n)
    ]
    add(
        raw,
        [list(range(n)), list(range(n, n * 2))]
        + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)],
        slot,
        "iron",
    )


def bolt(x, y, z):
    rod((x, y, z - 0.025), (x, y, z + 0.025), 0.053, 15, 8, 0.044)
    rod((x, y, z + 0.021), (x, y, z + 0.04), 0.035, 15, 6, 0.029)


# The old base is retained along the front. Rear board tails follow the grade.
for i in range(8):
    x = (i - 3.5) * 0.55
    board(
        x,
        2.055 if i in (0, 7) else 2.086,
        0.55,
        0.232,
        -0.025,
        7.58 if i in (0, 7) else 7.195,
        (i * 5 + 1) % 10,
    )
    board(x, -2.543, 0.55, 0.224, -0.11 - 0.047 * i, 6.753, (i * 7 + 3) % 10)
    for d in (-1, 1):
        board(
            2.09 * d,
            1.675 - i * 0.55,
            0.221,
            0.55,
            -0.03 - i * (0.063 if d == 1 else 0.021),
            0,
            (3 * i + 3 * d + 1) % 10,
            True,
        )
# shadow reveals and interior backing
box((0, 3.14, 1.909), (4.27, 7.08, 0.087), 10)
box((0, 3.1, -2.411), (4.25, 7.03, 0.082), 10)
for d in (-1, 1):
    box((d * 1.942, 3.15, -0.24), (0.104, 7.08, 4.4), 10)
    board(d * 1.77, 2.224, 0.222, 0.184, -0.03, 7.72, 10)
box((0, 7.548, 2.199), (4.45, 0.719, 0.245), 11, "wood", 0)
for x in (-2.03, -1.77, 1.77, 2.03):
    bolt(x, 7.56, 2.322)
angle = -math.asin(pivot[8])
box((0.0, 7.38, -0.244), (4.704, 0.419, 5.14), 10, "wood", 2, angle)
box((0, 7.57, -0.244), (4.95, 0.15, 5.48), 12, "roof", 2, angle)
for i in range(13):
    box(((i - 6) * 0.39, 7.66, -0.264), (0.051, 0.065, 5.466), 12, "roof", 2, angle)
for side in (-1, 1):
    box((side * 2.431, 7.5, -0.229), (0.078, 0.184, 5.481), 12, "roof", 2, angle)
for y in (1.5, 6.32):
    box((-1.222, y, 2.295), (1.225, 0.182, 0.193), 14, "iron", 0)
    box((-1.73, y, 2.378), (0.211, 0.605, 0.125), 14, "iron")
    rod((-1.632, y - 0.341, 2.422), (-1.632, y + 0.341, 2.422), 0.064, 14, 10)
    for xx in (-1.353, -0.831):
        bolt(xx, y, 2.393)
    for yy in (-0.203, 0.203):
        bolt(-1.74, y + yy, 2.439)
box((1.54, 3.98, 2.299), (0.664, 0.168, 0.197), 14, "iron", 0)
for x in (1.784, 1.46):
    bolt(x, 3.98, 2.4)
box((1.31, 3.976, 2.25), (0.176, 0.57, 0.12), 14, "iron")
for y in (3.782, 4.17):
    rod((1.31, y, 2.303), (1.31, y, 2.529), 0.064)
rod((1.31, 3.722, 2.525), (1.31, 4.232, 2.525), 0.068)


# Blender axes and UVs
def bcoord(p):
    return (p.x, -p.z, p.y)


me = bpy.data.meshes.new("Outhouse | cedar and tin")
me.from_pydata([bcoord(p) for p in points], [], polys)
me.update()
ob = bpy.data.objects.new("Outhouse", me)
bpy.context.collection.objects.link(ob)
layer = me.uv_layers.new(name="Farm atlas")
for face, uv in zip(me.polygons, tex):
    for j, (u, v) in zip(face.loop_indices, uv):
        layer.data[j].uv = (u, v)
me.calc_loop_triangles()


def enc(x):
    return "%04x" % int(round(x))


vs = "".join(enc(t * 3600 + 32768) for p in points for t in p)
ts = "".join(
    "".join(enc(j) for j in tri.vertices)
    + "".join(enc(t * 65535) for j in tri.loops for t in (layer.data[j].uv.x, 1 - layer.data[j].uv.y))
    for tri in me.loop_triangles
)
json.dump([vs, ts], open("geometry/Outhouse.pack", "w"))
print(len(me.vertices), len(me.loop_triangles), len(ts))
import numpy as np

yy, xx = np.mgrid[0:1024, 0:1024].astype(float) + 0.5
slot = np.floor(xx / 64).astype(int)
slot[slot == 13] = 12
x = xx - slot * 64
y = yy
pal = np.array(
    [
        [101, 59, 35],
        [103, 55, 29],
        [91, 49, 27],
        [111, 63, 35],
        [105, 57, 30],
        [99, 56, 32],
        [93, 52, 29],
        [105, 61, 36],
        [94, 51, 26],
        [108, 61, 34],
        [72, 36, 22],
        [88, 46, 25],
        [79, 74, 70],
        [79, 74, 70],
        [40, 35, 32],
        [105, 94, 80],
    ],
    float,
)
knot = 240 + ((slot * 273) % 570)
r = np.sqrt((x - (21 + slot * 19 % 26)) ** 2 + ((y - knot) * 0.327) ** 2)
wave = (
    x
    + 1.42 * np.sin(y * 0.013 + slot)
    + 0.89 * np.sin(y * 0.024 + x * 0.145)
    + 0.33 * np.sin(y * 0.043)
    + np.exp(-r * 0.097) * 7 * np.sin(r * 0.29)
)
noise = np.mod(np.sin(np.floor(xx) * 12.9898 + np.floor(yy) * 78.233) * 43758.5453, 1) - 0.5
v = (
    4 * np.sin(wave * 0.59)
    + 3 * np.sin(wave * 1.32)
    + 5 * np.sin(wave * 0.22)
    + np.sin(wave * 0.148 + y * 0.003) * 4
    - 16 * np.maximum(np.cos(wave * 1.85), 0) ** 8
    + noise * 14
    - 38 * np.exp(-r * 0.2)
    - 20 * np.maximum((y - 875) / 150, 0)
)
metal = slot >= 12
v = np.where(metal, noise * 13 + np.sin(xx * 0.16 + yy * 0.023) * 1.6, v)
alb = (pal[slot] + v[:, :, None] * np.array([1, 0.85, 0.64])).clip(0, 255)
rough = np.where(slot == 12, 147, np.where(slot > 12, 114, 203)) - v * 0.8
met = np.where(slot == 12, 142, np.where(slot > 12, 180, 0))
gy, gx = np.gradient(v)
normal = np.stack([-gx * 1.62, gy * 0.69, np.full_like(v, 254) - 128], axis=2) + 128
mat = bpy.data.materials.new("Oiled cedar | weathered standing seam")
mat.use_nodes = True
tree = mat.node_tree
bs = tree.nodes.get("Principled BSDF")
for i, (label, arr) in enumerate(
    [("Base Color", alb), ("Normal", normal), ("Roughness", rough), ("Metallic", met)]
):
    img = bpy.data.images.new("Outhouse " + label, width=1024, height=1024)
    img.colorspace_settings.name = "sRGB" if i == 0 else "Non-Color"
    rgb = np.ones((1024, 1024, 4), np.float32)
    c = arr if arr.ndim == 3 else arr[:, :, None]
    rgb[:, :, :3] = np.flipud(c) / 255
    img.pixels.foreach_set(rgb.ravel())
    img.filepath_raw = os.path.abspath("textures/Outhouse_" + label.replace(" ", "") + ".png")
    img.file_format = "PNG"
    img.save()
    img.pack()
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    node.location = (-760, 300 - i * 310)
    out = node.outputs[0]
    if i == 1:
        norm = tree.nodes.new("ShaderNodeNormalMap")
        norm.location = (-401, -160)
        tree.links.new(out, norm.inputs[1])
        out = norm.outputs[0]
    tree.links.new(out, bs.inputs[label])
me.materials.append(mat)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.region_3d.view_distance = 15
        area.spaces.active.region_3d.view_location = (0, 0, 3.9)
        area.spaces.active.shading.color_type = "TEXTURE"
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/Outhouse.blend"))
