"""Cherry Crest Farm Tour. Front is -Y, local X right, Z up. Dimensions in studs before metre conversion."""
import bpy, bmesh, sys, math, json, os, collections
from math import sin, cos, pi
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.geometry import delaunay_2d_cdt

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)

folder = Path(__file__).resolve().parent
sys.path.insert(0, str(folder.parent.parent))
assert bpy.app.background
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.name = "Cherry Crest  |  Farm Tour Wagon Ride"
sc.unit_settings.system = "METRIC"
materials = {}
manifest = {}


def linear(c):
    c = c / 255
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92


def material(c):
    c = c.lower()
    if c not in materials:
        m = bpy.data.materials.new("Farm Tour " + c)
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


def box(x, y, z, w, d, h, ink, b=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(w, d, h), verts=bm.verts[:])
    if b > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect="EDGES", profile=0.5)
    bm.verts.index_update()
    add(
        [p.co + Vector((x, y, z)) for p in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces], ink
    )
    bm.free()


def shaft(x, y, z, r, length, ink, vert=False, n=10):
    vs = []
    fs = []
    for sign in [-1, 1]:
        for i in range(n):
            a = 2 * i * pi / n
            u, v, w = r * cos(a), r * sin(a), sign * length / 2
            vs.append((x + u, y + v, z + w) if vert else (x + u, y - w, z + v))
    fs.extend([tuple(reversed(range(n))), tuple(range(n, n * 2))])
    for i in range(n):
        j = (i + 1) % n
        fs.append((i, j, j + n, i + n))
    add(vs, fs, ink)


def link(x, y, z, w, h, r, side, ink):
    vs = []
    fs = []
    n, m = 12, 5
    for i in range(n):
        a = i * 2 * pi / n
        up = Vector((cos(a) / w, 0, sin(a) / h)).normalized()
        for j in range(m):
            b = j * 2 * pi / m
            u = w * cos(a) + r * cos(b) * up.x
            v = r * sin(b)
            vs.append((x + (-v if side else u), y + (u if side else v), z + h * sin(a) + r * cos(b) * up.z))
    for i in range(n):
        for j in range(m):
            p = i * m
            q = (i + 1) % n * m
            k = (j + 1) % m
            fs.append((p + j, p + k, q + k, q + j))
    add(vs, fs, ink)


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
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.00001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    err = [e for e in bm.edges if not e.is_manifold]
    if err:
        print(name, "Non-manifold", len(err), [tuple(round(q, 4) for q in e.verts[0].co) for e in err[:5]])
    assert not err
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    xyz = [(-v.co.x, v.co.z, v.co.y) for v in mesh.vertices]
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


begin()
oak = "5d503a"
# Two mortised uprights, the track-side foot reaches slightly further down the bank.
box(0, 0, 3.065, 20.92, 0.815, 0.765, oak, 0.042)
for x, bottom in [(-7.55, -17.10), (7.55, -17.92)]:
    top = 2.69
    box(x, 0, (top + bottom) / 2, 0.745, 0.765, top - bottom, oak, 0.033)
finish("TourFrame", "Wood", oak)
begin()
box(0, 0.045, 0, 14.07, 0.145, 3.62, "6c1a18", 0.009)
reds = ["922122", "881d1d", "972421", "8e1f1f", "8d201d", "9a2523", "8a201f"]
for i in range(16):
    box((i - 7.5) * 14.05 / 16, -0.069, 0, 14.05 / 16 - 0.006, 0.097, 3.62, reds[i % 7], 0.012)
for t in (-1, 1):
    box(0, 0, t * 1.857, 14.24, 0.273, 0.096, "d9caac", 0.012)
    box(t * 7.072, 0, 0, 0.096, 0.273, 3.62, "cfc2a7", 0.012)
# Reuse the Barnyard planks asset at the height and width of the Farm Tour panel.
verts = [(x * 12.868 / 14.24, y * 1.03663, z * 4.124 / 3.81) for x, y, z in verts]
finish("PaintedPlanks", "Wood")
begin()
for x in (-7.55, 7.55):
    for s in (-1, 1):
        shaft(x, s * 0.418, 3.065, 0.119, 0.035, "352e24", n=14)
        shaft(x, s * 0.45, 3.065, 0.074, 0.058, "786e5f", n=6)
    box(x, 0, 3.486, 0.82, 0.83, 0.088, "625745", 0.016)
    shaft(x, 0, 3.553, 0.134, 0.095, "41392e", True, 8)
for x in (-5.16, 0, 5.16):
    shaft(x, 0, 2.661, 0.112, 0.076, "534b41", True)
    shaft(x, 0, 2.585, 0.04, 0.117, "54544f", True)
    link(x, 0, 2.472, 0.089, 0.107, 0.028, False, "585959")
    link(x, 0, 2.317, 0.083, 0.111, 0.028, True, "858279")
    shaft(x, 0, 2.166, 0.04, 0.15, "494944", True)
    box(x, 0, 2.105, 0.14, 0.36, 0.087, "827f73", 0.011)
    for s in (-1, 1):
        box(x, s * 0.158, 1.964, 0.133, 0.049, 0.294, "78776c", 0.012)
        shaft(x, s * 0.193, 1.89, 0.045, 0.037, "403c35", n=8)
for x in (-6.22, 6.22):
    for z in (-1.842, 1.842):
        for s in (-1, 1):
            shaft(x, s * 0.145, z, 0.042, 0.043, "786d57", n=10)
finish("TourHardware", "Metal")

begin()
font = bpy.data.fonts.load(_font_dir + "comicbd.ttf")


def line(text, cx, baseline, width, cap, spacing):
    curve = bpy.data.curves.new("Painted type", "FONT")
    curve.body = text
    curve.font = font
    curve.extrude = 0.012
    curve.resolution_u = 4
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
            -0.141 - v.co.z * 4.65,
            baseline + v.co.y * cap / upper,
        )
        for v in m.vertices
    ]
    add(
        vs,
        [p.vertices[:] for p in m.polygons],
        ["e9dfc9" if p.normal.z > 0.60 else "5b221b" for p in m.polygons],
    )
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(m)
    bpy.data.curves.remove(curve)


line("Farm Tour", 1.41, 0.395, 9.05, 1.215, 1.14)
line("Wagon Ride", 1.32, -1.11, 7.99, 1.14, 1.08)
bpy.data.fonts.remove(font)
# Resolve the paint layers into a single tessellation and close the back.
# This prevents coincident coloured polygons flickering from a moving train.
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
finish("TourRelief", "SmoothPlastic")
# The same relief mesh is instanced on the reverse in Studio, with the Y axis there
# corresponding to Z in Blender. Keep both copies linked for future changes.
back = sc.objects["TourRelief"].copy()
back.name = "TourReliefBack"
sc.collection.objects.link(back)
back.rotation_euler = (0, 0, pi)
front = manifest["TourRelief"]
back["StudOffset"] = [-front["center"][0], front["center"][1], -front["center"][2]]
(folder / "manifest.json").write_text(json.dumps(manifest, indent=2))
bpy.context.view_layer.update()
for a in bpy.context.screen.areas:
    if a.type == "VIEW_3D":
        s = a.spaces.active
        s.shading.type = "SOLID"
        s.shading.color_type = "MATERIAL"
        s.overlay.show_overlays = False
        s.region_3d.view_rotation = Matrix.Rotation(pi / 2, 3, "X").to_quaternion()
        s.region_3d.view_location = (0, 0, -2.14)
        s.region_3d.view_distance = 11
        s.region_3d.view_perspective = "ORTHO"
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "FLAT"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_specular_highlight = False
sc.display.shading.background_type = "WORLD"
sc.world = bpy.data.worlds.new("Backdrop")
sc.world.color = (0.19, 0.29, 0.39)
sc.render.resolution_x = 1450
sc.render.resolution_y = 510
sc.render.resolution_percentage = 100
sc.render.filepath = str(folder / "Face.png")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "Farm Tour Wagon Ride.blend"))
cam = bpy.data.cameras.new("Preview")
ob = bpy.data.objects.new("Preview", cam)
sc.collection.objects.link(ob)
sc.camera = ob
cam.type = "ORTHO"
cam.ortho_scale = 4.12
ob.location = (0, -12, 0)
ob.rotation_euler = (pi / 2, 0, 0)
bpy.ops.render.render(write_still=True)


cam.ortho_scale = 6.65
ob.location = (0, -12, -1.955)
sc.render.resolution_x = 860
sc.render.resolution_y = 856
sc.render.filepath = str(folder / "Frame.png")
bpy.ops.render.render(write_still=True)
