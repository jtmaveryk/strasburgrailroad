import bpy, os, math, random, json, base64, struct, sys
import numpy as np
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt
from math import sin, cos, pi

project = Path(__file__).resolve().parent
root = project / "studies"
os.chdir(root)
dest = project.parent / "crossing-dairy"
grid = np.frombuffer(
    base64.b64decode((dest / "survey.b64").read_text()), dtype=[("id", "u1"), ("z", "<i2")]
).reshape(520, 432)
fieldpaths = [
    [
        [193, 2732],
        [213, 2710],
        [375, 2640],
        [533, 2570],
        [703, 2511],
        [827, 2463],
        [907, 2446],
        [955, 2626],
        [987, 2768],
        [1011, 2830],
        [979, 2891],
        [954, 2944],
        [917, 2936],
        [851, 2886],
        [822, 2875],
        [794, 2907],
        [783, 2987],
        [630, 2998],
        [397, 3012],
        [267, 3027],
        [237, 2950],
    ],
    [
        [934, 2437],
        [1235, 2334],
        [1280, 2322],
        [1316, 2334],
        [1337, 2437],
        [1376, 2455],
        [1417, 2623],
        [1436, 2650],
        [1490, 2696],
        [1549, 2818],
        [1594, 2847],
        [1608, 2981],
        [1440, 2995],
        [1304, 3002],
        [1182, 3023],
        [1148, 3018],
        [1118, 2910],
        [1080, 2828],
        [1031, 2818],
        [999, 2710],
    ],
    [
        [292, 3070],
        [398, 3038],
        [551, 3026],
        [617, 3039],
        [630, 3150],
        [666, 3231],
        [857, 3231],
        [992, 3240],
        [1032, 3233],
        [1083, 3449],
        [935, 3498],
        [724, 3562],
        [503, 3648],
        [411, 3701],
        [386, 3662],
        [336, 3392],
    ],
    [
        [1100, 3236],
        [1183, 3228],
        [1217, 3192],
        [1222, 3086],
        [1315, 3054],
        [1455, 3036],
        [1620, 3028],
        [1631, 3209],
        [1612, 3253],
        [1407, 3316],
        [1150, 3406],
    ],
]
names = ["Rail Bend Wheat", "Hedgerow Corn", "Back Lane Corn", "South Drive Wheat"]
selection = [
    {"name": name, "parent": "Dairy Fields", "parts": [["Canopy", "Terrain"], ["Stalks", "Terrain"]]}
    for name in names
]

sc = bpy.context.scene
assert Path(bpy.data.filepath).name == "West Crossing - Closed Edges.blend"
mats = {
    k: bpy.data.objects["E  /  " + k[0] + "  /  " + k[1]].data.materials[0]
    for k in [(n, p) for n in ("Corn", "Wheat") for p in ("Canopy", "Leaves")]
}
for o in list(bpy.data.objects):
    if o.type in ["MESH", "CAMERA"]:
        bpy.data.objects.remove(o, do_unlink=True)
sc.name = "Style D - Crossing Dairy"
up = V((0, 0, 1))
out = {}
tops = {}


def build(idx, model):
    random.seed(639 + idx)
    U = random.uniform
    name = model["name"]
    corn = "Corn" in name
    crop = "Corn" if corn else "Wheat"
    code = "Dairy%02d" % idx
    title = code + " " + model["parent"] + " - " + name
    col = bpy.data.collections.new(title)
    sc.collection.children.link(col)
    h = 10.7 if corn else 5.5
    size = 42 if corn else 133
    main = next(p for p in model["parts"] if p[0] == "Canopy")
    stalk = next(p for p in model["parts"] if p[0] == "Stalks")
    corners = [V((x - 18400, z)) for x, z in fieldpaths[idx - 1]]
    xx, zz = zip(*corners)
    left = int((min(xx) + 18350) // 4) - 4
    right = int((max(xx) + 18350) // 4) + 5
    lo = int((min(zz) - 2098) // 4) - 4
    hi = int((max(zz) - 2098) // 4) + 5
    g = grid["z"][lo:hi, left:right] / 100.0
    nz, nx = g.shape
    cx = -18350 + (left + (nx - 1) / 2) * 4
    cz = 2098 + (lo + (nz - 1) / 2) * 4

    def level(x, z):
        a = (x + 18350) / 4
        b = (z - 2098) / 4
        i, j = int(a), int(b)
        r = grid["z"][j : j + 2, i : i + 2] / 100.0
        assert r.min() > -150, (x, z)
        return ((1 - a + i) * r[0, 0] + (a - i) * r[0, 1]) * (1 - b + j) + (
            (1 - a + i) * r[1, 0] + (a - i) * r[1, 1]
        ) * (b - j)

    def nearEdge(pt):
        return True

    curve = []
    for j, p in enumerate(corners):
        a = corners[j - 1] - p
        b = corners[(j + 1) % len(corners)] - p
        span = min(32, a.length * 0.37, b.length * 0.37)
        for t in np.linspace(0, 1, 5):
            v = p + a.normalized() * (span * (1 - t) ** 2) + b.normalized() * (span * t * t)
            curve.append(v)
    path = []
    for j, p in enumerate(curve):
        q = curve[(j + 1) % len(curve)]
        for t in range(math.ceil((q - p).length / 21)):
            pt = p.lerp(q, t / math.ceil((q - p).length / 21))
            if not path or (pt - path[-1]).length > 2.1:
                path.append(pt)
    path.reverse()
    rays = [
        [level(*p.lerp(path[(i + 1) % len(path)], j / 8)) * 100 for j in range(8)] for i, p in enumerate(path)
    ]
    (dest / ("Boundary%d.json" % idx)).write_text(json.dumps([list(pt) for pt in path]))
    path = [(p.x - cx, p.y - cz) for p in path]
    points = []
    hems = []
    for k, (x, z) in enumerate(path):
        r = np.array(rays[k] + [rays[(k + 1) % len(path)][0]]) / 100.0
        assert np.min(r) > -150

        # Follow the surveyed boundary, inserting extra samples where the grade changes.
        def segment(a, b):
            delta = r[a : b + 1] - np.linspace(r[a], r[b], b - a + 1)
            split = a + int(np.argmax(abs(delta)))
            if max(abs(delta)) > 0.22 and a < split < b:
                segment(a, split)
                segment(split, b)
            else:
                x1, z1 = path[(k + 1) % len(path)]
                points.append(V((-(x + (x1 - x) * a / 8), z + (z1 - z) * a / 8, r[a])))
                hems.append(0.53 - min(delta))

        segment(0, 8)
    n = len(points)

    def area(ps):
        return sum(p.x * q.y - p.y * q.x for p, q in zip(ps, ps[1:] + ps[:1])) / 2

    projected = area(points)
    assert projected > 0
    sides = {}
    for i, v0 in enumerate(points):
        diff = points[(i + 1) % n] - points[i - 1]
        sides[i] = V((-diff.y, diff.x, 0)).normalized()

    def triangulate(pts):
        xy = [v.xy.copy() for v in pts]
        verts, ed, tri, orig, _, _ = delaunay_2d_cdt(xy, [], [list(range(n))], 1, 0.0001)
        assert len(verts) == len(xy), (len(verts), len(xy))
        return [tuple(orig[t][0] for t in face) for face in tri]

    def bvh(pts, fs):
        return BVHTree.FromPolygons(pts, fs, all_triangles=True)

    def sample(m, x, y):
        v = m.ray_cast((x, y, 160), (0, 0, -1))[0]
        return v.z if v is not None else None

    coarse = bvh(points, triangulate(points))
    inside = []
    for j in range(nz):
        for i in range(nx):
            x, y = ((nx - 1) / 2 - i) * 4, (j - (nz - 1) / 2) * 4
            if sample(coarse, x, y) is None:
                continue
            assert g[j, i] > -150, (x, y)
            inside.append(V((x, y, g[j, i])))
            if (i % 6 == 1 and j % 6 == 1) or (
                j % 3 == 1 and i % 3 == 1 and min((p.x - x) ** 2 + (p.y - y) ** 2 for p in points[:n]) < 400
            ):
                if min((p.x - x) ** 2 + (p.y - y) ** 2 for p in points[:n]) > 9:
                    points.append(inside[-1])
    for k in range(9):
        faces = triangulate(points)
        surface = bvh(points, faces)
        add = []
        for pt in inside:
            raw = sample(surface, pt.x, pt.y)
            if raw is not None and abs(raw - pt.z) > (0.48 if corn else 0.23):
                add.append((abs(raw - pt.z), pt))
        if not add:
            break
        for _, pt in sorted(add, key=lambda x: -x[0])[: min(240, max(5, len(add) // 3))]:
            if min((p.x - pt.x) ** 2 + (p.y - pt.y) ** 2 for p in points) > 1:
                points.append(pt)
    faces = triangulate(points)
    Vt = []
    uv = []
    F = list(faces)
    P = []
    Q = []
    T = []

    def wave(x, y):
        if not corn:
            return (
                0.045 * sin(x * 0.17 + y * 0.021)
                + 0.029 * sin(0.097 * y - 0.13 * x)
                + 0.018 * cos(0.34 * y + 0.07 * x)
            )
        return (
            0.035 * sin(0.088 * x + 0.04 * y)
            + 0.029 * sin(0.056 * y - 0.12 * x)
            + 0.093 * cos(x * pi / 16 + y * 0.006)
            + 0.018 * sin(x * 0.49 + y * 0.25)
        )

    for i, pt in enumerate(points):
        x, y, z = pt
        # Local rows follow the lanes, softening the taper at the crossing.
        x, y = 0.967 * y - 0.255 * x, -0.967 * x - 0.255 * y
        frac = (0.325 if corn else 0.374) if i < n else (0.729 if corn else 0.725)
        # Coarse terrain can rise over the low stubble when a distant tile switches LOD.
        wx, wz = cx - pt.x, cz + pt.y
        crest = 0.0 if corn else (0.75 if i < n else 2.6)
        Vt.append(pt + up * (h * 1.2 * (frac + wave(x, y) * 0.65) + crest * 0.48))
        uv.append(((x + 0.45 * sin(y * 0.047)) / size, y / (size * 0.94)))
    # Bridge abrupt grade changes without raising the outer skirt.
    high = np.array([(p.x, p.y, p.z) for p in inside])
    for k in range(n, len(points)):
        pt = points[k]
        dist = np.hypot(high[:, 0] - pt.x, high[:, 1] - pt.y)
        envelope = np.max(high[:, 2] - 0.55 * np.maximum(0, dist - 3))
        Vt[k].z += max(0, envelope - pt.z - 0.25)
    top = bvh(Vt, faces)
    tops[idx] = (cx, cz, top)
    clearance = [sample(top, p.x, p.y) - p.z for p in inside if sample(top, p.x, p.y) != None]
    assert min(clearance) > 0.25, (title, min(clearance))
    rimArea = sum(area([Vt[i] for i in f]) for f in faces)
    assert abs(projected - rimArea) < 0.3

    def card(p, q, a, b, ust, uen, v0=0, v1=1):
        if v1 <= 1:
            v0 = 0.049 + v0 * 0.448
            v1 = 0.002 + v1 * 0.495
        else:
            v0 = 0.503
            v1 = 0.998
        j = len(P)
        P.extend((p, q, b, a))
        T.extend([(ust, v0), (uen, v0), (uen, v1), (ust, v1)])
        Q.append([j, j + 1, j + 2, j + 3])

    planted = 0
    v = points
    for i in range(n):
        j = (i + 1) % n
        # Continuous side wall meets the canopy and extends under the terrain.
        k = len(Vt)
        start, end = V((uv[i][0], uv[i][1])), V((uv[j][0], uv[j][1]))
        along = end - start
        side = V((along.y, -along.x)).normalized()
        for t in [i, j]:
            low = v[t] - up * max(hems[t - 1], hems[t])
            Vt.append(low)
            uv.append(tuple(V(uv[t]) + side * ((Vt[t] - low).length / size)))
        F.append((k, k + 1, j, i))
        d = v[j] - v[i]
        L = d.length
        near = nearEdge(v[i]) or nearEdge(v[j])
        anchor = idx not in [8, 9, 10] and near
        for layer in range(3 if near else 2):
            height = U(0.92, 1.05)

            def ends(t):
                f = [0.008, 0.062, 0.719 if corn else 0.15][layer]
                tip = [
                    -0.027 + 0.014 * sin(t * 19.237),
                    -0.103 + 0.024 * cos(t),
                    0.72 if corn else 0.34 + 0.26 * sin(t * 0.87),
                ][layer]
                bottom = v[t] + sides[t] * h * f - up * (max(hems[t - 1], hems[t]) + 0.35)
                end = (
                    v[t]
                    + sides[t] * h * tip
                    + up
                    * (1.2 * (h * height + U(-0.065, 0.065) * h + (0.36 * layer - 0.18 if not corn else 0)))
                )
                return bottom, end

            p, a = ends(i)
            q, b = ends(j)
            u = U(0, 1)
            rep = U(3.6, 4.35) if corn else U(3.3, 3.8)
            card(p - d * 0.038, q + d * 0.038, a - d * 0.046, b + d * 0.046, u, u + L / (h * rep))
        if not near or L < 2:
            continue
        before = len(P)
        if corn:
            # Leaf tips crossing the inner edge conceal the top seam at high angles.
            r = v[i] + sides[i] * 4.4
            s = v[j] + sides[j] * 4.4
            card(
                r + up * 2.35,
                s + up * 2.35,
                r + up * 9.55 + sides[i] * 6.2,
                s + up * 9.43 + sides[j] * 6.1,
                u,
                u + L / 39,
                0.39,
                1,
            )
        else:
            # Low interrupted sprays on the track and lane sides.
            for off in (0.23, 0.78):
                f = v[i] + d * off
                cross = sides[i].lerp(sides[j], off)
                tangent = d.normalized()
                root = f + cross * (0.03 + 0.39 * cos(f.y * 1.31 + f.x * 0.33)) - up * 0.65
                w = 1.3 + 0.37 * cos(f.x + f.y * 0.417)
                tip = root + up * (3.15 + 0.49 * cos(f.y * 0.68 + f.x * 0.42)) + tangent * 0.39 - cross * 0.52
                var = (i + int(off * 10)) % 8
                card(
                    root - tangent * w * 0.66,
                    root + tangent * w * 0.66,
                    tip - tangent * w,
                    tip + tangent * w,
                    (256 * var + 1) / 2048,
                    (256 * var + 255) / 2048,
                    1,
                    2,
                )
        N = max(1, round(L / ((4.1 if anchor else 6.1) if corn else (3.55 if anchor else 4.10))))
        for z in range(N):
            planted += 1
            t = (z + U(0.15, 0.85)) / N
            inner = sides[i].lerp(sides[j], t).normalized()
            u = V((inner.y, -inner.x, 0))
            p = v[i] + d * t + inner * (U(0.04, 0.145) if corn else U(-0.086, 0.179)) * h - up * 0.20
            p.z = v[i].z + d.z * t - (0.72 if corn else 0.58)
            height = U(0.81, 1.12) * h
            if corn:
                lean = u * U(-0.54, 0.54) + inner * U(-0.56, 0.26)
                a = p + up * height + lean
                rot = U(-0.6, 0.6)
                for side in (0, 1):
                    angle = rot + side * pi / 2
                    b = (cos(angle) * u + sin(angle) * inner) * height * U(0.230, 0.302)
                    var = random.randrange(5) if side == 0 else 5
                    end = a if side == 0 else p.lerp(a, 0.85)
                    card(
                        p - b, p + b, end - b, end + b, (288 * var + 1) / 2048, (288 * var + 287) / 2048, 1, 2
                    )
                # Each leaf has a narrow base, a wide bent shoulder and a tapered tip.
                for side in (0, 1):
                    angle = rot + U(0.57, 1.32) + pi * side
                    axis = cos(angle) * u + sin(angle) * inner
                    transverse = up.cross(axis)
                    frac = U(0.27, 0.45) if side == 0 else U(0.47, 0.69)
                    base = p.lerp(a, frac)
                    mid = base + axis * height * U(0.116, 0.192) + up * height * U(0.079, 0.129)
                    tip = (
                        mid
                        + axis * height * U(0.101, 0.184)
                        - up * height * U(0.034, 0.124)
                        + transverse * U(-0.62, 0.62)
                    )
                    w = (transverse + up * U(-0.42, 0.42)) * height * U(0.022, 0.034)
                    k = len(P)
                    P.extend([base - w * 0.29, base + w * 0.29, mid + w, mid - w, tip])
                    T.extend([(0.899, 0.56), (0.944, 0.56), (0.989, 0.805), (0.859, 0.805), (0.922, 0.987)])
                    Q.extend([(k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 4)])
            else:
                angle = U(-0.85, 0.74)
                height = h * (U(0.854, 1.156) + 0.078 * sin(0.34 * p.x + 0.2 * p.y))
                wind = V((0.27 + 0.16 * sin(p.y * 0.19), -0.14 + 0.18 * cos(0.32 * p.x), 0))
                for side in (0, 1):
                    ang = angle + pi * 0.5 * side
                    axis = cos(ang) * u + sin(ang) * inner
                    w = U(0.216, 0.295) * height
                    root = p + axis * U(-0.19, 0.19)
                    mid = root + up * height * 0.55 + axis * U(-0.12, 0.12) - inner * 0.046 + wind * 0.31
                    tip = (
                        mid
                        + up * height * U(0.412, 0.554)
                        + u * U(-0.30, 0.34)
                        - inner * U(-0.22, 0.34)
                        + wind * 0.69
                    )
                    var = random.randrange(8)
                    l = (256 * var + 1) / 2048
                    r = (256 * var + 255) / 2048
                    k = len(P)
                    if side:
                        card(
                            root - axis * w * 0.85,
                            root + axis * w * 0.85,
                            tip - axis * w * 1.19,
                            tip + axis * w * 1.19,
                            l,
                            r,
                            1,
                            2,
                        )
                        continue
                    for pt, radius, y in [(root, w * 0.7, 0.503), (mid, w, 0.766), (tip, w * 1.23, 0.998)]:
                        P.extend((pt - axis * radius, pt + axis * radius))
                        T.extend(((l, y), (r, y)))
                    Q.extend([(k, k + 1, k + 3, k + 2), (k + 2, k + 3, k + 5, k + 4)])
        for pt in P[before:]:
            rel = pt - v[i]
            t = max(0, min(1, rel.dot(d) / d.length_squared))
            grade = v[i].z + t * d.z
            pt.z += max(0, pt.z - grade) * 0.2
    print(
        title,
        "rim",
        n,
        "terrain checks",
        len(inside),
        "lowest",
        round(min(clearance), 3),
        "plants",
        planted,
        flush=True,
    )
    for part, points, polys, tex in [("Canopy", Vt, F, uv), ("Stalks", P, Q, T)]:
        key = code + part
        mat = mats[crop, "Canopy" if part == "Canopy" else "Leaves"]
        me = bpy.data.meshes.new(key)
        me.from_pydata(points, [], polys)
        me.update()
        me.uv_layers.new(name="Field UV").data.foreach_set(
            "uv", [t for face in polys for ix in face for t in tex[ix]]
        )
        if part == "Canopy":
            for face in me.polygons:
                face.use_smooth = len(face.vertices) == 3
        me.materials.append(mat)
        assert not me.validate()
        obj = bpy.data.objects.new(title + " " + part, me)
        col.objects.link(obj)
        obj.location = (-cx, cz, 0)
        me.calc_loop_triangles()
        assert len(me.loop_triangles) < 20000, (key, len(me.loop_triangles))
        obj["Triangles"] = len(me.loop_triangles)
        obj["Source footprint"] = main[1]
        pos = np.array([[-v.co.x, v.co.z, v.co.y] for v in me.vertices])
        center = (pos.min(0) + pos.max(0)) / 2
        raw = bytearray()
        for x, y, z in pos - center:
            raw.extend(struct.pack("<fff", x, y, z))
        uvdata = me.uv_layers.active.data
        for t in me.loop_triangles:
            assert t.area > 1.0e-8, (key, t.index, t.area)
            for k in t.loops:
                u, vv = uvdata[k].uv
                raw.extend(struct.pack("<Hff", me.loops[k].vertex_index, u, 1 - vv))
        out[key] = dict(
            idx=idx,
            part=part,
            crop=crop,
            n=len(pos),
            t=len(me.loop_triangles),
            xyz=(center + np.array([cx, 0, cz])).tolist(),
            size=np.ptp(pos, axis=0).tolist(),
            area=projected,
            coverage=len(inside),
            clearance=min(clearance),
            rim=n,
            source=main[1] if part == "Canopy" else stalk[1],
        )
        print(key, len(me.loop_triangles), flush=True)
        (dest / (key + ".pack")).write_text(base64.b64encode(raw).decode())


for idx, item in enumerate(selection, 1):
    build(idx, item)
assert len(out) == 8
(dest / "Crops.json").write_text(json.dumps(out, indent=1))
print("Triangles", sum(t["t"] for t in out.values()), flush=True)
bpy.ops.object.camera_add(location=(17485, 2980, 3400))
cam = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 1660
cam.data.clip_end = 6500
cam.name = "Field outlines"
sc.camera = cam
sc.render.resolution_x = 1280
sc.render.resolution_y = 1240
sc.cycles.samples = 3
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type == "VIEW_3D":
            view = a.spaces.active
            view.camera = cam
            view.clip_end = 7000
            view.region_3d.view_location = V((17485, 2980, 0))
            view.region_3d.view_distance = 2000
            view.region_3d.view_perspective = "CAMERA"
sc.render.filepath = "//"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(dest / "Style D - Dairy Fields.blend"))
