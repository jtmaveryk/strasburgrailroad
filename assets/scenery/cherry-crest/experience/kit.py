"""Cherry Crest Discovery. Front is -Y, local X right, Z up. Dimensions in studs before metre conversion."""

import bpy, bmesh, sys, math, json, os, collections
from math import sin, cos, pi
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.geometry import delaunay_2d_cdt

folder = Path(__file__).resolve().parent
sys.path.insert(0, str(folder))
assert bpy.app.background
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Cherry Crest  |  Farm Experience Center"
sc.unit_settings.system = "METRIC"
materials = {}
manifest = {}


def linear(c):
    c = c / 255
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92


def material(c):
    c = c.lower()
    if c not in materials:
        m = bpy.data.materials.new("Discovery " + c)
        m.diffuse_color = tuple(linear(v) for v in bytes.fromhex(c)) + (1,)
        m.roughness = 0.72
        materials[c] = m
    return materials[c]


def begin():
    global verts, faces, inks
    verts = []
    faces = []
    inks = []


def add(vs, fs, cs):
    off = len(verts)
    verts.extend(map(tuple, vs))
    faces.extend(tuple(i + off for i in f) for f in fs)
    inks.extend([cs] * len(fs) if isinstance(cs, str) else cs)


def finish(name, roblox_material, part_color="ffffff"):
    pal = list(dict.fromkeys(inks))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    assert len(mesh.polygons) == len(inks)
    for c in pal:
        mesh.materials.append(material(c))
    for p, k in zip(mesh.polygons, inks):
        p.material_index = pal.index(k)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if name.endswith("Letters"):
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    err = [e for e in bm.edges if not e.is_manifold]
    if err:
        print(name, "Non-manifold", len(err), [tuple(round(q, 4) for q in e.verts[0].co) for e in err[:5]])
    assert not err, name
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    xyz = [(v.co.x, v.co.z, -v.co.y) for v in mesh.vertices]
    size = [max(t) - min(t) for t in zip(*xyz)]
    centre = [(max(t) + min(t)) / 2 for t in zip(*xyz)]
    # Quantise local vertices to the full signed 16-bit interval.
    scale = min(30000, math.floor(65520 / max(size)))
    q = [tuple(round((a - b) * scale) for a, b in zip(p, centre)) for p in xyz]
    tri = [(*t.vertices, t.material_index) for t in mesh.loop_triangles]
    assert len(tri) < 20000 and len(pal) < 256 and len(q) < 65535
    for a, b, c, k in tri:
        v = (Vector(q[b]) - Vector(q[a])).cross(Vector(q[c]) - Vector(q[a]))
        assert v.length > 0, ("degenerate", a, b, c)
    cm = ["ffffff"] if part_color != "ffffff" else pal
    assert len(cm) == len(pal)
    code = ["".join("%04x" % (i + 32768) for p in q for i in p), "".join("%04x%04x%04x%02x" % t for t in tri)]
    (folder / (name + ".json")).write_text(json.dumps([cm, *code, scale], separators=(",", ":")))
    manifest[name] = dict(
        size=size,
        center=centre,
        triangles=len(tri),
        vertices=len(q),
        material=roblox_material,
        color=part_color,
        palette=pal,
    )
    obj = bpy.data.objects.new(name, mesh)
    sc.collection.objects.link(obj)
    mesh.transform(Matrix.Scale(0.28, 4))
    obj.location = (0, 0, 0)
    obj["StudOffset"] = centre
    obj["RobloxMaterial"] = roblox_material
    print(
        name,
        len(tri),
        "triangles, extents",
        *[round(v, 3) for v in size],
        "centre",
        *[round(v, 3) for v in centre],
    )


import random

random.seed(810)
pick = random.choice
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
timber = ["75432a", "79472c", "75472e", "7f4c30", "75452b", "804a2c", "6d3e26", "875232"]
aged = ["573523", "5c3824", "653e29", "55321f", "63412a"]
red = ["702e22", "6e3025", "773525", "783020", "692c22", "813c2d"]
trim, edge, oak, dark, iron, cream, slate = (
    "945931",
    "4b2a19",
    "70462d",
    "372319",
    "292624",
    "e7d8b8",
    "4b4440",
)


def poly(pts, vec, c):
    n = len(pts)
    v = [Vector(p) for p in pts]
    add(
        v + [p + Vector(vec) for p in v],
        [tuple(reversed(range(n))), tuple(range(n, n * 2))]
        + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)],
        c,
    )


def box(x, y, z, w, d, h, c):
    poly(
        [(x + w * a * 0.5, y + d * b * 0.5, z - h / 2) for a, b in [(-1, -1), (1, -1), (1, 1), (-1, 1)]],
        Z * h,
        c,
    )


def beam(a, b, w, d, c, ref=Y):
    a, b = Vector(a), Vector(b)
    q = (b - a).normalized()
    u = q.cross(ref if abs(q.dot(ref)) < 0.999 else X).normalized()
    v = u.cross(q).normalized()
    poly([a + u * w * i / 2 + v * d * j / 2 for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]], b - a, c)


def tube(a, b, r, c, n=9, r2=None):
    a, b = Vector(a), Vector(b)
    q = (b - a).normalized()
    u = q.cross(Z if abs(q.z) < 0.99 else Y).normalized()
    v = q.cross(u)
    D = [u * cos(2 * pi * i / n) + v * sin(2 * pi * i / n) for i in range(n)]
    add(
        [a + p * r for p in D] + [b + p * (r if r2 == None else r2) for p in D],
        [tuple(range(n)), tuple(reversed(range(n, n * 2)))]
        + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)],
        c,
    )


def oval(x, y, z, w, d, h, c, n=9, k=5):
    vs = [(x, y, z + h / 2), (x, y, z - h / 2)]
    fs = []
    for i in range(1, k):
        t = pi * i / k
        for j in range(n):
            a = j * 2 * pi / n
            vs.append((x + w / 2 * sin(t) * cos(a), y + d / 2 * sin(t) * sin(a), z + h / 2 * cos(t)))
            a0 = 2 + (i - 1) * n + j
            a1 = 2 + (i - 1) * n + (j + 1) % n
            if i == 1:
                fs.append((0, a0, a1))
            else:
                fs.append((a0 - n, a0, a1, a1 - n))
            if i == k - 1:
                fs.append((a0, 1, a1))
    add(vs, fs, c)


def place(start, x=0, y=0, z=0, rot=0, scale=1):
    M = Matrix.Rotation(rot, 3, "Z")
    for i in range(start, len(verts)):
        verts[i] = tuple(M @ Vector(verts[i]) * scale + Vector((x, y, z)))


def door(x, y, z, w, h):
    box(x, y, z + h / 2, w, 0.16, h, dark)
    for i in range(9):
        box(x + (i - 4) * w / 9, y - 0.10, z + h / 2, w / 9 - 0.028, 0.1, h, pick(aged))
    for t in [-1, 1]:
        box(x + t * (w / 2 - 0.14), y - 0.2, z + h / 2, 0.28, 0.16, h, trim)
        box(x, y - 0.2, z + h / 2 + t * (h / 2 - 0.17), w, 0.17, 0.34, trim)
        beam(
            (x - w / 2 + 0.19, y - 0.29, z + h / 2 + t * (h / 2 - 0.27)),
            (x + w / 2 - 0.19, y - 0.29, z + h / 2 - t * (h / 2 - 0.27)),
            0.25,
            0.1,
            oak,
        )
        box(x - 0.32 * w, y - 0.37, z + h / 2 + t * (h / 2 - 0.48), w * 0.37, 0.09, 0.13, iron)
    box(x + 0.33 * w, y - 0.34, z + 0.45 * h, 0.13, 0.19, 0.58, iron)


def window(x, y, z, w, h):
    box(x, y, z, w, 0.15, h, "171c1d")
    for s in [-1, 1]:
        box(x + s * w / 2, y - 0.07, z, 0.17, 0.27, h + 0.25, trim)
        box(x, y - 0.07, z + s * h / 2, w + 0.3, 0.29, 0.17, trim)
        box(x + s * w / 6, y - 0.1, z, 0.08, 0.09, h, "b59061")
    box(x, y - 0.1, z, w, 0.09, 0.09, "b59061")


def gambrel(w, L, e, k, r, dx, roof, standing=True):
    for s in [-1, 1]:
        pts = [(0, r), (s * w * dx, k), (s * w / 2, e)] if dx else [(0, r), (s * w / 2, e)]
        for (x, z), (u, h) in zip(pts, pts[1:]):
            beam((x, 0, z), (u, 0, h), 0.24, L, roof)
            for f in [-1, 1]:
                beam((x, f * L / 2, z - 0.12), (u, f * L / 2, h - 0.12), 0.55, 0.22, edge)
            if standing:
                n = round(L / 1.38)
                for i in range(n + 1):
                    a = L * (i / n - 0.5)
                    beam((x, a, z + 0.15), (u, a, h + 0.15), 0.13, 0.082, "665950")
            else:
                for i in range(1, int(math.hypot(x - u, h - z) / 0.67)):
                    t = i / int(math.hypot(x - u, h - z) / 0.67)
                    box(x + (u - x) * t, 0, z + (h - z) * t + 0.126, 0.11, L, 0.088, "4b3529")
        box(s * w * 0.5, 0, e - 0.18, 0.29, L, 0.52, edge)
    box(0, 0, r + 0.11, 0.65, L + 0.2, 0.3, roof)


def save():
    (folder / "manifest.json").write_text(json.dumps(manifest, indent=2))
    bpy.context.preferences.filepaths.save_version = 0
    for a in bpy.context.screen.areas:
        if a.type == "VIEW_3D":
            a.spaces.active.shading.color_type = "MATERIAL"
            a.spaces.active.overlay.show_overlays = False
            a.spaces.active.region_3d.view_distance = 70
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / "Farm Experience Center.blend"))
