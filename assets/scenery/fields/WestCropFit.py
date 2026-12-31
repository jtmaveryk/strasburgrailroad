import bpy, os, json, math, struct, base64
import numpy as np
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector

project = Path(__file__).resolve().parent
os.chdir(project / "studies")
assert Path(bpy.data.filepath).name == "West Crossing - Closed Edges.blend"
out = {}
sc = bpy.context.scene
for name in ["Corn", "Wheat"]:
    corn = name == "Corn"
    pts, faces, loc = json.load(open(name + ".json"))
    old = [(-x / 100, y / 100, z / 100) for x, y, z in pts]
    tri = [[i - 1 for i in f] for f in faces]
    plan = BVHTree.FromPolygons([(x, y, 0) for x, y, h in old], tri, all_triangles=True)

    def z0(x, y):
        p, _, idx, _ = plan.find_nearest((x, y, 0))
        a, b, c = [Vector(old[k]) for k in tri[idx]]
        n = (b - a).cross(c - a)
        return a.z - ((p.x - a.x) * n.x + (p.y - a.y) * n.y) / n.z

    grid = np.array(
        [
            [int(s[j : j + 4], 16) for j in range(0, len(s), 4)]
            for s in open(name + "Ground.txt").read().splitlines()
        ]
    )
    H = (grid % 4096) * 0.01

    def level(x, z):
        j = (x + 456) / 4
        i = (z + 292) / 4
        a = int(i)
        b = int(j)
        f = i - a
        g = j - b
        return (1 - f) * ((1 - g) * H[a, b] + g * H[a, b + 1]) + f * (
            (1 - g) * H[a + 1, b] + g * H[a + 1, b + 1]
        )

    bound = {}
    for a, b, c in tri:
        for i, j in [(a, b), (b, c), (c, a)]:
            if (j, i) in bound:
                del bound[j, i]
            else:
                bound[i, j] = 1
    rim = np.array([[-old[i][0], old[i][1]] for i, j in bound])
    xx = np.arange(-456, 457, 4)
    zz = np.arange(-292, 301, 4)

    def smear(a, n):
        return np.convolve(np.pad(a, n, "edge"), np.ones(n * 2 + 1) / (n * 2 + 1), "valid")

    front = []
    back = []
    for j, x in enumerate(xx):
        mask = grid[:, j] // 4096 == 1
        a = zz[mask & (zz < -120)]
        b = zz[mask & (zz > 130)]
        front.append(a[0] if len(a) else -220)
        back.append(b[-1] if len(b) else 210)
    f = smear(np.array(front), 3)
    b = smear(np.array(back), 3)
    ff = []
    bb = []
    for x in xx:
        c = rim[np.abs(rim[:, 0] - x) < 9, 1]
        ff.append(c.min() if len(c) else -215)
        bb.append(c.max() if len(c) else 200)
    # Move the long boundaries smoothly and leave a slim soil margin plus the existing curved turns.
    fshift = smear(np.clip(f + (0.9 if corn else 0.6) - np.array(ff), -14, 4), 3)
    bshift = smear(np.clip(b - 2 - np.array(bb), -10, 10), 4)

    def sat(t):
        return min(1, max(0, t))

    def warp(x, z):
        k = sat(((421 if corn else 436) - abs(x)) / 39)
        dz = np.interp(x, xx, fshift) * sat((-z - 105) / 110) + np.interp(x, xx, bshift) * sat((z - 95) / 95)
        return x, z + dz * k

    # Recheck the actual planting line relative to the new edge and the access road.
    for mode in [0, 1]:
        ds = []
        for x, z in rim:
            if z < -205 and abs(x) < 390:
                a, b0 = warp(x, z) if mode else (x, z)
                ds.append(b0 - np.interp(x, xx, f) + 2)
        print(name, "margin", mode, np.percentile(ds, [0, 50, 100]), flush=True)
    for part in ["Canopy", "Leaves"]:
        ob = bpy.data.objects["E  /  " + name + "  /  " + part]
        me = ob.data
        key = name + ("Crown" if part == "Canopy" else "Edge")
        for v in me.vertices:
            x, y, z = v.co
            u, w = warp(-x, y)
            h = z - z0(x, y)
            v.co = (-u, w, level(u, w) + h - (0.28 if h < 0 else 0))
        me.update()
        assert not me.validate()
        me.calc_loop_triangles()
        assert len(me.loop_triangles) == ob["Triangle count"] < 20000
        if part == "Canopy":
            geo = BVHTree.FromPolygons([v.co for v in me.vertices], [list(f.vertices) for f in me.polygons])
            low = []
            gaps = 0
            for i, j in bound:
                for k in range(10):
                    x, y, _ = Vector(old[i]).lerp(Vector(old[j]), k / 10)
                    u, w = Vector(warp(-old[i][0], old[i][1])).lerp(
                        Vector(warp(-old[j][0], old[j][1])), k / 10
                    )
                    dx, dy = old[j][0] - old[i][0], old[j][1] - old[i][1]
                    d = math.hypot(dx, dy)
                    hit = geo.ray_cast((-u - dy * 0.24 / d, w + dx * 0.24 / d, 100), (0, 0, -1))[0]
                    if hit is None:
                        gaps += 1
                    else:
                        low.append(hit.z - level(u, w))
            print("rim", min(low), "misses", gaps, flush=True)
            assert gaps == 0 and min(low) > 0
            hh = []
            for j, x in enumerate(xx):
                for i, z in enumerate(zz):
                    hit = geo.ray_cast((-x, z, 100), (0, 0, -1))[0]
                    if hit:
                        assert grid[i, j] // 4096 != 2
                        hh.append(hit.z - H[i, j])
            print("top", min(hh), np.median(hh), "underground", sum(h < 0 for h in hh), flush=True)
        ob.name = "Style D  /  " + name + "  /  " + part
        ps = np.array([[-v.co.x, v.co.z, v.co.y] for v in me.vertices])
        center = (ps.min(0) + ps.max(0)) / 2
        raw = bytearray()
        for x, y, z in ps - center:
            raw.extend(struct.pack("<fff", x, y, z))
        uv = me.uv_layers.active.data
        for t in me.loop_triangles:
            for k in t.loops:
                u, v = uv[k].uv
                raw.extend(struct.pack("<Hff", me.loops[k].vertex_index, u, 1 - v))
        mat = ob.data.materials[0]
        tex = [n.image.name for n in mat.node_tree.nodes if n.type == "TEX_IMAGE"]
        assert len(tex) == 3
        out[key] = dict(
            n=len(ps),
            t=len(me.loop_triangles),
            loc=loc,
            center=center.tolist(),
            size=np.ptp(ps, axis=0).tolist(),
            maps=["studies/" + name for name in tex],
        )
        print(key, out[key], flush=True)
        (project / (key + "D.pack")).write_text(base64.b64encode(raw).decode())
(project / "WestCropFit.json").write_text(json.dumps(out))
sc["Style"] = "D / taller, closed edge, West Crossing survey"
sc.camera = bpy.data.objects["04  Lane"]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.camera = sc.camera
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(project / "West Crossing - Terrain Fit.blend"))
sc.cycles.samples = 6
sc.render.filepath = str(project / "WestCropFit.png")
bpy.ops.render.render(write_still=True)
