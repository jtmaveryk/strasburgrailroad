import bpy, os, math, random, json, base64, struct, sys
import numpy as np
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt
from math import sin, cos, pi

project = Path(__file__).resolve().parent.parent.parent
root = project / "fields" / "studies"
os.chdir(root)
dest = Path(__file__).resolve().parent
grid = np.frombuffer(
    base64.b64decode((dest / "Survey.b64").read_text()), dtype=[("id", "u1"), ("z", "<i2")]
).reshape(480, 512)
# Farm coordinates are aligned to Black Horse Road and the road to the store.
outlines = [
    [
        [45, -43],
        [200, -43],
        [318, -51],
        [395, -47],
        [442, -58],
        [547, -46],
        [773, -44],
        [861, -42],
        [1015, -42],
        [1106, -55],
        [1227, -45],
        [1320, -46],
        [1555, -50],
        [1626, -50],
        [1626, -126],
        [1758, -126],
        [1806.0742459396752, -496],
        [49, -496],
        [45, -230],
    ],
    [
        [49, -503],
        [1806.983758700696, -503],
        [1814, -557],
        [1854, -778],
        [1719, -780],
        [1572, -809],
        [1432, -846],
        [1336, -887],
        [1180, -928],
        [1031, -959],
        [894, -990],
        [870, -1030],
        [750, -1030],
        [677, -1005],
        [591, -1012],
        [355, -991],
        [46, -965],
        [46, -785],
    ],
]


def site(u, v):
    return (
        -16986.125 - 0.9961947 * (u - 159) + 0.08715574 * v,
        1937.955 + 0.08715574 * (u - 159) + 0.9961947 * v,
    )


fieldpaths = [[site(u, v) for u, v in outline] for outline in outlines]
fieldpaths += [
    [
        [-16841.81630952, 2153.1967294],
        [-16912.49645904, 2171.42627908],
        [-17009.725242499997, 2195.99381254],
        [-17159.14225488, 2232.15396312],
        [-17352.765745959998, 2302.2962744799997],
        [-17540.6360545, 2357.88176986],
        [-17734.047752540002, 2418.97117318],
        [-17855.8702621, 2460.74767638],
        [-17987.6172371, 2492.35043954],
        [-18228.0740717, 2543.5022811],
        [-18270.08856058, 2545.17043278],
        [-18305.88789558, 2422.8249887800002],
        [-18349.78142548, 2311.22589344],
        [-18410.04984928, 2196.04031644],
        [-18433.310046640003, 2113.75445348],
        [-18068.70278644, 2081.85545264],
        [-17837.934239, 2057.65054216],
        [-17510.09902696, 2029.9724984],
        [-17291.11050444, 2008.8058462],
        [-17279.792450859997, 2115.22436762],
        [-17261.811272079998, 2125.69705644],
        [-17197.232928060002, 2118.03954394],
        [-17072.70859056, 2107.1450764399997],
        [-16941.21089016, 2095.64051876],
        [-16845.40188748, 2089.26595712],
    ]
]
names = ["Leacock Road Wheat", "Leacock Rear Corn", "Black Horse Corn"]
selection = [
    {"name": name, "parent": "Leacock Fields", "parts": [["Canopy", "Terrain"], ["Stalks", "Terrain"]]}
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
sc.name = "Style D - Leacock Rows"
up = V((0, 0, 1))
out = {}
tops = {}


def build(idx, model):
    random.seed(639 + idx)
    U = random.uniform
    name = model["name"]
    corn = "Corn" in name
    crop = "Corn" if corn else "Wheat"
    code = ["RoadWheat", "RearCorn", "TrackCorn"][idx - 1]
    title = code + " " + model["parent"] + " - " + name
    col = bpy.data.collections.new(title)
    sc.collection.children.link(col)
    h = 10.7 if corn else 5.5
    size = 42 if corn else 133
    main = next(p for p in model["parts"] if p[0] == "Canopy")
    stalk = next(p for p in model["parts"] if p[0] == "Stalks")
    corners = [V((x, z)) for x, z in fieldpaths[idx - 1]]
    xx, zz = zip(*corners)
    left = int((min(xx) + 18816) // 4) - 4
    right = int((max(xx) + 18816) // 4) + 5
    lo = int((min(zz) - 816) // 4) - 4
    hi = int((max(zz) - 816) // 4) + 5
    g = grid["z"][lo:hi, left:right] / 100.0
    nz, nx = g.shape
    cx = -18816 + (left + (nx - 1) / 2) * 4
    cz = 816 + (lo + (nz - 1) / 2) * 4

    def level(x, z):
        a = (x + 18816) / 4
        b = (z - 816) / 4
        i, j = int(a), int(b)
        r = grid["z"][j : j + 2, i : i + 2] / 100.0
        assert r.min() > -150, (x, z)
        return ((1 - a + i) * r[0, 0] + (a - i) * r[0, 1]) * (1 - b + j) + (
            (1 - a + i) * r[1, 0] + (a - i) * r[1, 1]
        ) * (b - j)

    curve = []
    for j, p in enumerate(corners):
        a = corners[j - 1] - p
        b = corners[(j + 1) % len(corners)] - p
        span = min(38 if idx != 3 else 32, a.length * 0.37, b.length * 0.37)
        for t in np.linspace(0, 1, 5):
            v = p + a.normalized() * (span * (1 - t) ** 2) + b.normalized() * (span * t * t)
            curve.append(v)
    path = []
    for j, p in enumerate(curve):
        q = curve[(j + 1) % len(curve)]
        for t in range(math.ceil((q - p).length / 16)):
            pt = p.lerp(q, t / math.ceil((q - p).length / 16))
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
    # Distance to boundary segments keeps the canopy profile independent of triangle spacing.
    rim = np.array([(p.x, p.y) for p in points])
    dr = np.roll(rim, -1, axis=0) - rim
    dd = np.sum(dr * dr, axis=1)

    def border(p):
        dp = np.array([p.x, p.y]) - rim
        t = np.clip(np.sum(dp * dr, axis=1) / dd, 0, 1)
        return np.sqrt(np.min(np.sum((dp - t[:, None] * dr) ** 2, axis=1)))

    inside = []
    for j in range(nz):
        for i in range(nx):
            x, y = ((nx - 1) / 2 - i) * 4, (j - (nz - 1) / 2) * 4
            if sample(coarse, x, y) is None:
                continue
            assert g[j, i] > -150 and (idx == 3 or grid["id"][lo + j, left + i] in (1, 2)), (x, y, g[j, i])
            inside.append(V((x, y, g[j, i])))
            if (i % 7 == 1 and j % 7 == 1) or (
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
    # Add samples along the rounded shoulder and eliminate skinny triangles at the verge.
    for d in (4.5, 11.5):
        for i, p in enumerate(points[:n]):
            if i and (p - points[i - 1]).length < 3.7:
                continue
            z = p + sides[i] * d
            if sample(coarse, z.x, z.y) is None or border(z) < d * 0.72:
                continue
            if min((a.x - z.x) ** 2 + (a.y - z.y) ** 2 for a in points) > 10:
                z.z = level(cx - z.x, cz + z.y)
                points.append(z)
    faces = triangulate(points)
    Vt = []
    uv = []
    F = list(faces)
    P = []
    Q = []
    T = []
    # Smooth the height profile before adding the rows. A single falloff blends each
    # outer plant band into the top surface, including at the rounded railway bend.
    high = np.array([(p.x, p.y, p.z) for p in inside])

    def ground(x, y):
        i = round((x + 18816) / 4)
        j = round((y - 816) / 4)
        window = grid["z"][j - 4 : j + 5, i - 4 : i + 5].astype(float) * 0.01
        dx = (np.arange(i - 4, i + 5) * 4 - 18816 - x)[None, :]
        dz = (np.arange(j - 4, j + 5) * 4 + 816 - y)[:, None]
        wt = np.exp(-(dx * dx + dz * dz) / 67.0) * (window > -150.0)
        return np.sum(window * wt) / np.sum(wt)

    for i, pt in enumerate(points):
        x, y, z = pt
        x, y = 0.9961947 * y - 0.08715574 * x, -0.9961947 * x - 0.08715574 * y
        wx, wz = cx - pt.x, cz + pt.y
        r = min(1.0, border(pt) / (12 if corn else 9))
        ease = 1 - (1 - r) ** 2
        if corn:
            lift = (
                7.65
                + 1.65 * ease
                + 0.15 * sin(x * 0.088 + y * 0.04)
                + 0.17 * cos(x * pi / 16 + y * 0.006)
                + 0.08 * sin(0.085 * y - 0.031 * x)
            )
        else:
            lift = 4.48 + 1.31 * ease + 0.08 * sin(x * 0.17 + y * 0.021) + 0.065 * sin(0.097 * y - 0.13 * x)
        base = ground(wx, wz)
        base = max(z - (2.15 if corn else 1.1), min(z + 1.85, base))
        Vt.append(V((pt.x, pt.y, base + lift)))
        uv.append(((x + 0.45 * sin(y * 0.047)) / size, y / (size * 0.94)))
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

    # Fold a continuous skirt down below the soil. All corners share their lower vertices.
    v = points
    feet = [v[t] - up * max(hems[t - 1], hems[t]) for t in range(n)]
    k = len(Vt)
    for i in range(n):
        j = (i + 1) % n
        side = V((uv[j][1] - uv[i][1], uv[i][0] - uv[j][0])).normalized()
        low = feet[i] + sides[i] * 0.13 - up * 1.88
        Vt.append(low)
        uv.append(tuple(V(uv[i]) + side * ((Vt[i] - low).length / size)))
        F.append((k + i, k + j, j, i))
    # Connected layers retain the silhouette as the field recedes.
    dist = [0.0]
    for i in range(n):
        dist.append(dist[-1] + (v[(i + 1) % n] - v[i]).length)
    layers = (
        [
            (-1.25, -1.42, 12.23, 39.6),
            (-0.5, -0.04, 12.79, 40.8),
            (1.45, 2.85, 12.42, 38.1),
            (3.6, 6.1, 11.92, 43.2),
        ]
        if corn
        else [(-0.71, -0.84, 7.54, 18.3), (-0.34, 0.34, 7.8, 21.7), (0.55, 2.35, 7.8, 19.25)]
    )
    for layer, (offset, overhang, rise, freq) in enumerate(layers):
        k = len(P)
        for i in range(n + 1):
            t = i % n
            side = sides[t]
            bas = feet[t] + side * offset - up * (0.87 if not corn else 1.23)
            peak = (
                feet[t]
                + side * (overhang + 0.23 * cos(0.823 * t + layer * 2.56))
                + up * (rise + 0.27 * sin(t * 1.22 + layer * 0.9) + 0.24 * cos(t * 1.78 + layer * 1.27))
            )
            # Keep inward foliage tied to local canopy height on banks.
            if layer >= 2:
                height = sample(top, peak.x, peak.y)
                if height is not None:
                    peak.z = (
                        height
                        + ((3.02 if layer == 2 else 2.14) if corn else 1.76)
                        + 0.28 * cos(0.95 * t + layer)
                    )
            P.extend([bas, peak])
            u = dist[i] / freq + 0.37 * layer
            T.extend([(u, 0.049), (u, 0.496)])
            if i < n:
                a = k + 2 * i
                Q.append((a, a + 2, a + 3, a + 1))
    planted = 0
    for i in range(n):
        j = (i + 1) % n
        d = v[j] - v[i]
        L = d.length
        before = len(P)
        N = max(1, round(L / (4.35 if corn else 4.1)))
        for z in range(N):
            planted += 1
            t = (z + U(0.15, 0.85)) / N
            inner = sides[i].lerp(sides[j], t).normalized()
            u = V((inner.y, -inner.x, 0))
            p = v[i] + d * t + inner * U(-1.42, 0.18) - up * 0.72
            height = U(0.91, 1.09) * h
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
                mid = feet[i].lerp(feet[j], t) + inner * U(-0.86, 0.33) - up * 0.38
                peak = mid + up * U(7.04, 8.52) - inner * 0.41 + u * U(-0.51, 0.46)
                angle = U(-1.22, 1.22)
                side = (u * cos(angle) + inner * sin(angle)) * U(0.93, 1.57)
                a = random.randrange(8) / 8 + 0.0006
                card(mid - side * 0.7, mid + side * 0.7, peak - side, peak + side, a, a + 0.1238, 1, 2)
        if corn:
            for pt in P[before:]:
                rel = pt - v[i]
                t = max(0, min(1, rel.dot(d) / d.length_squared))
                grade = v[i].z + t * d.z
                pt.z += max(0, pt.z - grade) * 0.2
    # Turn the upper leaves across the edge instead of stacking more parallel sheets.
    if corn:
        rng = random.Random(445190 + idx)
        for i in range(n):
            j = (i + 1) % n
            d = v[j] - v[i]
            count = max(1, round(d.length / 4.85))
            for pidx in range(count):
                a = (pidx + rng.uniform(0.12, 0.88)) / count
                inward = sides[i].lerp(sides[j], a).normalized()
                tangent = V((inward.y, -inward.x, 0))
                mid = v[i].lerp(v[j], a) + inward * rng.uniform(0.52, 3.87)
                y = sample(top, mid.x, mid.y)
                if y is None:
                    continue
                mid.z = y - 2.33
                ang = rng.uniform(-0.82, 0.82)
                half = (inward * cos(ang) + tangent * sin(ang)) * rng.uniform(1.74, 2.85)
                tip = (
                    mid
                    + inward * rng.uniform(-0.46, 0.86)
                    + tangent * rng.uniform(-0.68, 0.62)
                    + up * rng.uniform(4.4, 6.19)
                )
                slot = rng.randrange(5)
                u0, u1 = (288 * slot + 1) / 2048, (288 * slot + 287) / 2048
                k = len(P)
                P.extend((mid - half, mid + half, tip + half, tip - half))
                T.extend([(u0, 0.736), (u1, 0.736), (u1, 0.998), (u0, 0.998)])
                Q.append([k, k + 1, k + 2, k + 3])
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
        scale = np.array([0.125, 1, 0.125])
        for x, y, z in (pos - center) * scale:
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
            size=(np.ptp(pos, axis=0) * scale).tolist(),
            placedSize=np.ptp(pos, axis=0).tolist(),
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
assert len(out) == 6
(dest / "Crops.json").write_text(json.dumps(out, indent=1))
print("Triangles", sum(t["t"] for t in out.values()), flush=True)
bpy.ops.object.camera_add(location=(17780, 1710, 3400))
cam = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 3170
cam.data.clip_end = 6500
cam.rotation_euler[2] = math.pi - 0.08726646
cam.name = "Field outlines"
sc.camera = cam
sc.render.resolution_x = 1280
sc.render.resolution_y = 740
sc.cycles.samples = 3
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type == "VIEW_3D":
            view = a.spaces.active
            view.camera = cam
            view.clip_end = 7000
            view.region_3d.view_location = V((17780, 1710, 0))
            view.region_3d.view_distance = 2000
            view.region_3d.view_perspective = "CAMERA"
sc.render.filepath = "//"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(dest / "Leacock Rows.blend"))
