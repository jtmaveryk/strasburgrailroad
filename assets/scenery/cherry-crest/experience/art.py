import os

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)



def line(text, cx, baseline, width, cap, spacing, ink="e9dfc9", depth=-0.141, ft="comicbd"):
    font = bpy.data.fonts.load(_font_dir + ft + ".ttf", check_existing=True)
    curve = bpy.data.curves.new("Painted type", "FONT")
    curve.body = text
    curve.font = font
    curve.extrude = 0.012
    curve.resolution_u = 3
    curve.space_character = spacing
    curve.shear = 0.045
    obj = bpy.data.objects.new("typeset", curve)
    sc.collection.objects.link(obj)
    bpy.context.view_layer.update()
    m = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    lo = min(v.co.x for v in m.vertices)
    hi = max(v.co.x for v in m.vertices)
    upper = max(v.co.y for v in m.vertices)
    vs = [
        (
            cx + width * ((v.co.x - lo) / (hi - lo) - 0.5),
            depth - v.co.z * 4.65,
            baseline + v.co.y * cap / upper,
        )
        for v in m.vertices
    ]
    add(vs, [p.vertices[:] for p in m.polygons], [ink if p.normal.z > 0.60 else "5b221b" for p in m.polygons])
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(m)
    bpy.data.curves.remove(curve)


begin()
line("Farm Experience", 1.36, 0.448, 9.56, 1.12, 1.065)
line("Center", 1.28, -1.36, 5.21, 1.24, 1.13)
sys.path.insert(0, str(folder.parent))
import corn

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


corn.draw(path)
points, edges, tris, _, __, orig = delaunay_2d_cdt(coords, [], polys, 0, 0.032, True)
print("tri", len(points), len(tris), len(set(k for f in orig for k in f)))
used = [(f, paint[max(ids)]) for f, ids in zip(tris, orig) if ids]
ix = {j: i for i, j in enumerate(sorted({k for f, c in used for k in f}))}
vs = []
fs = []
cs = []
edge = {}
n = len(ix)
for y in [-0.201, -0.087]:
    for j in ix:
        u, v = points[j]
        vs.append((-4.644 + (u - 80) * 0.0199, y, 0.115 + (90 + v) * 0.01884))
for t, color in used:
    f = tuple(ix[i] for i in t)
    fs.extend([f, tuple(i + n for i in reversed(f))])
    cs.extend([color, "35231a"])
    for a, b in zip(f, f[1:] + f[:1]):
        if (b, a) in edge:
            del edge[b, a]
        else:
            edge[a, b] = 1
for a, b in edge:
    fs.append((a, a + n, b + n, b))
    cs.append("39241a")
add(vs, fs, cs)

finish("ExperienceLetters", "SmoothPlastic")
edge = "4b2a19"
begin()
# Two-faced lane monument, framed crest, infill, basket of red flowers and capped piers
for q in [-1, 1]:
    box(q * 8.88, 0, 7.61, 1.43, 1.53, 16.9, "4e3121")
    box(q * 8.88, 0, 15.76, 1.8, 1.86, 0.32, "6a442b")
    box(q * 8.88, 0, 16.07, 2, 2, 0.34, "34261e")
    box(q * 8.88, 0, 16.35, 1.55, 1.65, 0.21, "533828")
for w, lo, hi, dep, c in [
    (6.22, 3.69, 16.32, 0.94, "312722"),
    (5.96, 3.97, 16.05, 1.03, "ae8050"),
    (5.7, 4.25, 15.75, 1.12, "efdfbc"),
]:
    poly(
        [
            (-w, -dep / 2, lo + 3.4),
            (0, -dep / 2, lo),
            (w, -dep / 2, lo + 3.4),
            (w, -dep / 2, hi - 3.4),
            (0, -dep / 2, hi),
            (-w, -dep / 2, hi - 3.4),
        ],
        Y * dep,
        c,
    )
box(0, 0, 10.30, 16.8, 0.72, 5.46, "e7d7ba")
for w, h, d, c in [
    (13.58, 4.11, 1.25, "262623"),
    (13.18, 3.73, 1.34, "c2975b"),
    (12.92, 3.51, 1.43, "892326"),
]:
    p = w / 2
    q = h / 2
    t = 0.29
    poly(
        [
            (x, -d / 2, 10.09 + z)
            for x, z in [
                (-p + t, -q),
                (p - t, -q),
                (p, -q + t),
                (p, q - t),
                (p - t, q),
                (-p + t, q),
                (-p, q - t),
                (-p, -q + t),
            ]
        ],
        Y * d,
        c,
    )
box(0, 0, 3.24, 16.67, 0.61, 1.81, edge)
box(0, 0, 3.24, 16.32, 0.69, 1.52, "e9dbbb")
for s in [-1, 1]:
    i = len(verts)
    poly(
        [
            (-1.51, -0.58, 12.05),
            (1.51, -0.58, 12.05),
            (1.51, -0.58, 13.64),
            (0, -0.58, 14.65),
            (-1.51, -0.58, 13.64),
        ],
        -Y * 0.1,
        "2a2922",
    )
    box(0, -0.69, 12.58, 1.19, 0.11, 1.04, "e3cea2")
    box(0, -0.756, 12.53, 0.88, 0.04, 0.78, "3c2822")
    for r in [-1, 1]:
        box(3.02 * r, -0.635, 12.45, 1.98, 0.13, 0.44, "34332a")
        box(2.68 * r, -0.633, 12.87, 0.85, 0.13, 0.67, "34332a")
        for x in [2.49, 3.68]:
            tube((x * r, -0.69, 12.14), (x * r, -0.78, 12.14), 0.347 if x < 3 else 0.235, "302921", 10)
    box(0, -0.616, 6.67, 5.37, 0.077, 0.10, "65492e")
    place(i, rot=0 if s == 1 else pi)
finish("LaneCrest", "Wood")
begin()
line("Cherry Crest", 0, 9.29, 11.82, 1.95, 1.01, "fff0cd", -0.735, "segoescb")
line("ADVENTURE FARM", 0, 7.02, 9.32, 0.95, 1.11, "2d2824", -0.597, "impact")
line("1996", 0, 5.34, 2.62, 0.80, 1.16, "392c23", -0.59, "arialbd")
line("ADVENTURE  •  CROPS  •  CATTLE  •  POULTRY", 0, 2.92, 15.31, 0.693, 1.10, "302b26", -0.381, "impact")
finish("CrestLetters", "SmoothPlastic")
begin()
# Clipped curved stone surround in staggered courses
for k in range(3):
    for j in range(40):
        a = (j + (k % 2) * 0.5) * pi / 20
        b = a + 0.154
        r = 17.62 if k < 2 else 17.88

        def pt(v, d):
            return ((r - d) * cos(v), (6.96 - d) * sin(v), -0.78 + k * 0.83)

        poly(
            [pt(a, 0), pt(b, 0), pt(b, 1.18), pt(a, 1.18)],
            Z * 0.81,
            pick(
                ["7b6046", "7f624c", "6c5743", "86694f", "8d755e"]
                if k < 2
                else ["ad9172", "af9478", "a78d73"]
            ),
        )
tube((0, 0, -1), (0, 0, 1.32), 1, "44372b", 40)
for i, (x, y, z) in enumerate(verts):
    if i >= 40 * 3 * 8:
        verts[i] = (x * 16.99, y * 6.27, z)
finish("StoneBorder", "Slate")
