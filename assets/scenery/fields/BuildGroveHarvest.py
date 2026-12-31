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
selection = json.load(open("GroveOriginal.json"))["fields"]
sc = bpy.context.scene
assert Path(bpy.data.filepath).name == "West Crossing - Closed Edges.blend"
mats = {
    k: bpy.data.objects["E  /  " + k[0] + "  /  " + k[1]].data.materials[0]
    for k in [(n, p) for n in ("Corn", "Wheat") for p in ("Canopy", "Leaves")]
}
for o in list(bpy.data.objects):
    if o.type in ["MESH", "CAMERA"]:
        bpy.data.objects.remove(o, do_unlink=True)
sc.name = "Style D - Grove Harvest"
up = V((0, 0, 1))
out = {}
tops = {}


def build(idx, model):
    random.seed(237 + idx)
    U = random.uniform
    name = model["name"]
    corn = "Corn" in name
    crop = "Corn" if corn else "Wheat"
    code = "Grove%02d" % idx
    title = code + " " + model["parent"] + " - " + name
    col = bpy.data.collections.new(title)
    sc.collection.children.link(col)
    h = 4.85 if corn else 2.38
    size = 42 if corn else 133
    main = next(p for p in model["parts"] if p[0] == "Canopy")
    stalk = next(p for p in model["parts"] if p[0] == "Stalks")
    cx, _, cz = main[3][:3]
    g = np.array(json.load(open("GroveShape%d.json" % idx))["g"]) / 100.0
    nz, nx = g.shape
    for z, x in zip(*np.where(g < -150)):
        d, xx = np.where(g > -150)
        k = np.argmin((d - z) ** 2 + (xx - x) ** 2)
        g[z, x] = g[d[k], xx[k]]

    def level(x, y):
        a = max(0, min(nx - 1.0001, (nx - 1) / 2 - x / 8))
        b = max(0, min(nz - 1.0001, (nz - 1) / 2 + y / 8))
        i, j = int(a), int(b)
        return ((1 - a + i) * g[j, i] + (a - i) * g[j, i + 1]) * (1 - b + j) + (
            (1 - a + i) * g[j + 1, i] + (a - i) * g[j + 1, i + 1]
        ) * (b - j)

    def nearEdge(pt):
        x, z = cx - pt.x, cz + pt.y
        return z > 1980 or x > -14040 or z < 1085

    path, rays = json.load(open("GroveRim%d.json" % idx))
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
            x, y = ((nx - 1) / 2 - i) * 8, (j - (nz - 1) / 2) * 8
            if sample(coarse, x, y) is None:
                continue
            inside.append(V((x, y, g[j, i])))
            if (i % 4 == 1 and j % 4 == 1) or (idx == 1 and y > 160 and j % 2 == 1 and i % 2 == 1):
                if min((p.x - x) ** 2 + (p.y - y) ** 2 for p in points[:n]) > 9:
                    points.append(inside[-1])
    for k in range(6):
        faces = triangulate(points)
        surface = bvh(points, faces)
        add = []
        for pt in inside:
            raw = sample(surface, pt.x, pt.y)
            if raw is not None and abs(raw - pt.z) > (0.48 if corn else 0.23):
                add.append((abs(raw - pt.z), pt))
        if not add:
            break
        for _, pt in sorted(add, key=lambda x: -x[0])[: min(120, max(4, len(add) // 3))]:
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
        x, y = y, -x  # Rows follow the straight track.
        frac = (0.325 if corn else 0.374) if i < n else (0.729 if corn else 0.725)
        # Coarse terrain can rise over the low stubble when a distant tile switches LOD.
        wx, wz = cx - pt.x, cz + pt.y
        crest = 0.0
        if not corn:
            near_far_end = max(0, min(1, (-wx - 14830) / 260))
            if idx == 1:
                crest = (0.58 + 2.35 * near_far_end) * max(0, min(1, (2000 - wz) / 100))
                if i < n:
                    crest *= 0.83 if wz < 1710 else 0.22
            else:
                crest = 1.0 + 1.84 * max(0, min(1, (-wx - 14500) / 390))
                if i < n:
                    crest *= 0.68 if wx < -15500 else 0.20
        Vt.append(pt + up * (h * 1.2 * (frac + wave(x, y) * 0.65) + crest))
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
    assert abs(projected - rimArea) < 0.1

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
                bottom = v[t] + sides[t] * h * f - up * (max(hems[t - 1], hems[t]) + 0.16)
                end = (
                    v[t]
                    + sides[t] * h * tip
                    + up
                    * (1.2 * (h * height + U(-0.065, 0.065) * h + (0.16 * layer - 0.08 if not corn else 0)))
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
                r + up * 4.45 + sides[i] * 2.8,
                s + up * 4.39 + sides[j] * 2.8,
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
                tip = root + up * (1.14 + 0.21 * cos(f.y * 0.68 + f.x * 0.42)) + tangent * 0.39 - cross * 0.52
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
        N = max(1, round(L / ((3.88 if anchor else 6.1) if corn else (3.35 if anchor else 4.10))))
        for z in range(N):
            planted += 1
            t = (z + U(0.15, 0.85)) / N
            inner = sides[i].lerp(sides[j], t).normalized()
            u = V((inner.y, -inner.x, 0))
            p = v[i] + d * t + inner * (U(0.04, 0.145) if corn else U(-0.086, 0.179)) * h - up * 0.20
            p.z = v[i].z + d.z * t - (0.52 if corn else 0.38)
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
        key = code + part + ("Rise" if part == "Canopy" and idx != 2 else "")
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
        (project / "studies" / (key + ".pack")).write_text(base64.b64encode(raw).decode())


for idx, item in enumerate(selection, 1):
    build(idx, item)


# One reusable, bevelled roll shared by the cut fields
def make_bale():
    pts = []
    loops = []
    tex = []
    N = 14

    def ring(x, r):
        ids = []
        for k in range(N):
            a = k * 2 * pi / N
            ids.append(len(pts))
            pts.append((x, r * cos(a), r * sin(a)))
        return ids

    def face(f, uv):
        loops.append(f)
        tex.extend(uv)

    def uv(i):
        x, y, z = pts[i]
        return (0.53 + y * 0.053, 0.48 + z * 0.053)

    bands = [(-4.3, 3.76), (-4.08, 3.98), (0, 4.01), (4.08, 3.98), (4.3, 3.76)]
    rs = [ring(x, r) for x, r in bands]
    for j, (a, b) in enumerate(zip(rs, rs[1:])):
        for k in range(N):
            m = (k + 1) % N
            l, r = 0.4 + bands[j][0] * 0.054, 0.4 + bands[j + 1][0] * 0.054
            face([a[k], a[m], b[m], b[k]], [(l, k / N), (l, (k + 1) / N), (r, (k + 1) / N), (r, k / N)])
    for side, outer in [(-1, rs[0]), (1, rs[-1])]:
        for x, r in [(4.35, 2.62), (4.23, 2.49), (4.36, 2.33), (4.3, 0.83)]:
            inner = ring(x * side, r)
            for k in range(N):
                m = (k + 1) % N
                f = [outer[k], outer[m], inner[m], inner[k]][::side]
                face(f, [uv(i) for i in f])
            outer = inner
        c = len(pts)
        pts.append((4.15 * side, 0, 0))
        for k in range(N):
            f = [outer[k], outer[(k + 1) % N], c][::side]
            face(f, [uv(i) for i in f])
    me = bpy.data.meshes.new("GroveRoll")
    me.from_pydata(pts, [], loops)
    me.update()
    me.uv_layers.new(name="Baled straw").data.foreach_set("uv", [v for p in tex for v in p])
    me.materials.append(mats["Wheat", "Canopy"])
    assert not me.validate()
    me.calc_loop_triangles()
    pos = np.array([[-x, z, y] for x, y, z in pts])
    raw = bytearray()
    for v in pos:
        raw.extend(struct.pack("<fff", *v))
    for t in me.loop_triangles:
        for k in t.loops:
            u, v = tex[k]
            raw.extend(struct.pack("<Hff", me.loops[k].vertex_index, u, 1 - v))
    out["GroveRoll"] = dict(
        idx=0,
        part="Roll",
        crop="Wheat",
        n=len(pos),
        t=len(me.loop_triangles),
        xyz=[0, 0, 0],
        size=np.ptp(pos, axis=0).tolist(),
        rim=0,
    )
    (root / "GroveRoll.pack").write_text(base64.b64encode(raw).decode())
    col = bpy.data.collections.new("Windrows - round bales")
    sc.collection.children.link(col)
    for i, (field, x, z, angle, y, _, nx, ny, nz) in enumerate(json.load(open("GroveBales.json"))):
        obj = bpy.data.objects.new("Round bale %02d" % (i + 1), me)
        col.objects.link(obj)
        cx, cz, mesh = tops[field]
        surf = mesh.ray_cast((cx - x, z - cz, 100), (0, 0, -1))[0]
        obj.location = (-x, z, surf.z + 3.55)
        obj.rotation_euler.z = angle


make_bale()
assert len(out) == 7
(root / "GroveSpecs.json").write_text(json.dumps(out, indent=1))
print("Triangles", sum(t["t"] for t in out.values()), flush=True)
bpy.ops.object.camera_add(location=(14830, 1535, 3400))
cam = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2010
cam.data.clip_end = 6500
cam.name = "Field outlines"
sc.camera = cam
sc.render.resolution_x = 1280
sc.render.resolution_y = 746
sc.cycles.samples = 3
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type == "VIEW_3D":
            view = a.spaces.active
            view.camera = cam
            view.clip_end = 7000
            view.region_3d.view_location = V((14830, 1535, 0))
            view.region_3d.view_distance = 2000
            view.region_3d.view_perspective = "CAMERA"
sc.render.filepath = "//"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(project / "Style D - Grove Harvest.blend"))
sc.render.filepath = str(root / "GroveFront.png")
bpy.ops.render.render(write_still=True)
