import bpy, json, os, sys, math
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

os.chdir(Path(__file__).resolve().parent)
sc = bpy.context.scene
assert Path(bpy.data.filepath).name == "West Crossing - Taller.blend"
assert len([i for i in bpy.data.images if i.packed_file]) == 12
original = sc.camera
cameras = {}
for title, pos, target, lens in [
    ("07  Wheat seam", (-421, -185, 61), (-432, -145, 38), 43),
    ("08  Corn seam", (-428, -180, 73), (-413, -127, 40), 45),
    ("09  Wheat vertical", (-432, -145, 88), (-432, -145, 36), 52),
    ("10  Wheat return", (-559, 102, 70), (-502, 171, 38), 44),
]:
    ob = original.copy()
    ob.data = original.data.copy()
    sc.collection.objects.link(ob)
    ob.name = title
    ob.location = pos
    ob.rotation_euler = (V(target) - V(pos)).to_track_quat("-Z", "Y").to_euler()
    ob.data.lens = lens
    cameras[title[:2]] = ob


def render(cam, f, samples=6):
    sc.camera = cam
    sc.cycles.samples = samples
    sc.render.filepath = os.path.abspath(f + ".png")
    bpy.ops.render.render(write_still=True)


if "--" in sys.argv and "before" in sys.argv:
    for index in ["07", "08", "09"]:
        render(cameras[index], "Gap" + index)
tri = 0
for name in ("Wheat", "Corn"):
    corn = name == "Corn"
    h = 10.7 if corn else 4.6
    size = 32 if corn else 88
    pts, raw, _ = json.load(open(name + ".json"))
    ground = [V((-x / 100, y / 100, z / 100)) for x, y, z in pts]
    outline = {}
    for f in raw:
        a, b, c = [j - 1 for j in f]
        if (ground[b] - ground[a]).cross(ground[c] - ground[a]).z < 0:
            continue
        for i, j in ((a, b), (b, c), (c, a)):
            if (j, i) in outline:
                del outline[j, i]
            else:
                outline[i, j] = 1
    nxt = dict(outline.keys())
    loop = [next(iter(nxt))]
    while nxt[loop[-1]] != loop[0]:
        loop.append(nxt[loop[-1]])
    assert len(loop) == len(outline)
    inward = {}
    for k, i in enumerate(loop):
        d = ground[nxt[i]] - ground[loop[k - 1]]
        inward[i] = V((-d.y, d.x, 0)).normalized()
    canopy = bpy.data.objects["E  /  " + name + "  /  Canopy"].data
    leaves = bpy.data.objects["E  /  " + name + "  /  Leaves"].data
    walls = [f for f in canopy.polygons if len(f.vertices) == 4]
    assert len(walls) == len(loop)
    # Keep continuous surface through to the field boundary.
    adjusted = set()
    for i, face in zip(loop, walls):
        j = nxt[i]
        for r, (k, vi) in enumerate(zip([i, j, j, i], face.vertices)):
            if vi in adjusted:
                continue
            adjusted.add(vi)
            a = canopy.vertices[vi].co
            g = ground[k]
            ref = (0.41 if corn else 0.71) if r < 2 else (0.355 if corn else 0.65)
            assert ((a - g).xy - inward[k].xy * h * ref).length < 0.002
            if r < 2:
                a.xy = g.xy + inward[k].xy * (0.29 * h)
                a.z = min(a.z, g.z - 0.63)
            else:
                a.xy = g.xy + inward[k].xy * (0.006 * h)
                a.z -= h * (0.095 if corn else 0.071)
    # Update the top UVs to retain stable world pitch. Run the narrow side UVs down the slope.
    uv = canopy.uv_layers.active.data
    for poly in canopy.polygons:
        for li in poly.loop_indices:
            vi = canopy.loops[li].vertex_index
            if vi in adjusted:
                x, y, z = canopy.vertices[vi].co
                uv[li].uv = ((x + math.sin(y * 0.047) * 0.45) / size, y / (size * 0.94))
    for face in walls:
        ids = face.loop_indices
        u, v = [uv[ids[k]].uv.copy() for k in [3, 2]]
        a, b, c, d = [canopy.vertices[i].co for i in face.vertices]
        right = V((v.y - u.y, u.x - v.x)).normalized()
        uv[ids[0]].uv = u + right * (d - a).length / size
        uv[ids[1]].uv = v + right * (c - b).length / size
    # Reposition only the long perimeter panels. Individual plants and tips stay unchanged.
    panels = {}
    for face in leaves.polygons:
        if len(face.vertices) != 4:
            continue
        a, b, c, d = [leaves.vertices[i].co for i in face.vertices]
        if (b - a).length < 7 or min(d.z - a.z, c.z - b.z) < 0.76 * h:
            continue
        panels[face.index] = (a, b, c, d)
    hits = 0
    used = set()
    for i in loop:
        j = nxt[i]
        g = ground[i]
        delta = ground[j] - g
        near = g.y < -178 or ((g.x < -345 if corn else g.x > 345) and g.y < 138)
        ds = (
            ([0.153, 0.345, 0.719] if near else [0.13, 0.425])
            if corn
            else ([0.236, 0.505, 1.04] if near else [0.23, 0.625])
        )
        for n, dist in enumerate(ds):
            p = g + inward[i] * dist * h - delta * 0.035
            q = ground[j] + inward[j] * dist * h + delta * 0.035
            found = [
                k
                for k, (a, b, c, d) in panels.items()
                if (a.xy - p.xy).length < 0.003 and (b.xy - q.xy).length < 0.003
            ]
            assert len(found) == 1, (name, i, n, len(found))
            idx = found[0]
            assert idx not in used
            used.add(idx)
            a, b, c, d = panels[idx]
            if n == 0:
                for bottom, top, k, step in [(a, d, i, -1), (b, c, j, 1)]:
                    bottom.xy = ground[k].xy + delta.xy * step * 0.038 + inward[k].xy * h * 0.008
                    jitter = -0.027 + 0.014 * math.sin(k * 19.237)
                    top.xy = ground[k].xy + delta.xy * step * 0.046 + inward[k].xy * h * jitter
            elif n == 1:
                for bottom, top, k, step in [(a, d, i, -1), (b, c, j, 1)]:
                    bottom.xy = ground[k].xy + delta.xy * step * 0.035 + inward[k].xy * h * 0.062
                    top.xy = (
                        ground[k].xy
                        + delta.xy * step * 0.045
                        + inward[k].xy * h * (-0.103 + 0.024 * math.cos(k))
                    )
            elif not corn:
                for bottom, top, k in [(a, d, i), (b, c, j)]:
                    bottom.xy -= inward[k].xy * (0.89 * h)
                    top.xy -= inward[k].xy * (5.9 + 1.23 * math.cos(0.87 * k))
            hits += 1
    for mesh in (leaves, canopy):
        mesh.update()
        assert not mesh.validate()
        mesh.calc_loop_triangles()
        tri += len(mesh.loop_triangles)
    # Sample the complete perimeter from the outer stalks inwards.
    surface = BVHTree.FromPolygons(
        [v.co for v in canopy.vertices], [list(f.vertices) for f in canopy.polygons]
    )
    failures = []
    ntest = 0
    for i in loop:
        j = nxt[i]
        for sub in range(12):
            t = (sub + 0.5) / 12
            base = ground[i].lerp(ground[j], t)
            direction = inward[i].lerp(inward[j], t)
            for offset in [0.007, 0.01, 0.02, 0.035, 0.05, 0.08, 0.12, 0.2, 0.35, 0.5, 0.72, 1, 1.3]:
                point = base + direction * (h * offset)
                hit = surface.ray_cast(point + V((0, 0, 40)), (0, 0, -1))[0]
                ntest += 1
                if hit is None or hit.z < base.z - 0.15:
                    failures.append((i, t, offset))
    print(
        name,
        "edge panels",
        hits,
        "perimeter samples",
        ntest,
        "misses",
        len(failures),
        failures[:3],
        flush=True,
    )
    assert not failures
assert tri == 12557
sc.camera = cameras["07"]
sc.cycles.samples = 12
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.camera = sc.camera
            view.region_3d.view_location = V((-432, -145, 38))
            view.region_3d.view_distance = 45
            view.region_3d.view_perspective = "CAMERA"
            view.region_3d.view_camera_zoom = 10
sc.render.filepath = "//"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("West Crossing - Closed Edges.blend"))
for index in ["09", "07", "08", "10"]:
    render(cameras[index], "Closed" + index)
render(bpy.data.objects["01  Wheat detail"], "ClosedWheat", 9)
render(bpy.data.objects["03  Corn detail"], "ClosedCorn", 9)
render(bpy.data.objects["05  Overhead"], "ClosedOverview", 9)
