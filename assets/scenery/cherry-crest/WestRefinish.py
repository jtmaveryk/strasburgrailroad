import json, math, os, bpy, bmesh, hashlib, collections
from math import *
from mathutils import Vector as V

_font_dir = os.path.join(
    os.environ.get("STRASBURG_FONTS", os.path.join(os.environ.get("WINDIR", ""), "Fonts")), ""
)


os.makedirs("hillside/finish", exist_ok=True)
# Use the source generator's geometry and pack convention, keeping the first edition intact.
src = open("WestYard.py", encoding="utf-8-sig").read()
exec(src[: src.index("library={}")].replace("hillside/'+key", "hillside/finish/'+key"))
job = []


def packob(name, me, meta):
    me.calc_loop_triangles()
    _, hash, n = compress(me, name)
    job.append(dict(key=name, hash=hash, tri=n, **meta))


names = {}
for j in range(1, 9):
    data = json.load(open("hillside/Hill%d.json" % j))
    for target, rows in data["parts"].items():
        for r in rows:
            if r[0] == "S":
                names[target + "|" + r[-1]] = (r[5], r[7])
wood = {
    "wood",
    "oak",
    "cedar",
    "pine",
    "post",
    "walnut",
    "honey",
    "fresh",
    "78452a",
    "834926",
    "86502f",
    "905c37",
    "905039",
}
bpy.ops.wm.open_mainfile(filepath=os.path.abspath("blender/CherryCrestWest.blend"))


def aged(k):
    return "".join("%02x" % round(x * y) for x, y in zip(bytes.fromhex(col(k)), (0.74, 0.75, 0.76)))


lookup = json.load(open("hillside/palette.json"))
for k in wood:
    m = bpy.data.materials.get(k)
    if m:
        m.diffuse_color = (*[(v / 255) ** 2.2 for v in bytes.fromhex(aged(k))], 1)
for mesh in list(bpy.data.meshes):
    name = mesh.name
    if not os.path.isfile("hillside/" + name + ".pack") or name in [
        "stack_0",
        "highland0_0",
        "highland1_0",
        "tractor_0",
    ]:
        continue
    used = {mesh.materials[p.material_index].name for p in mesh.polygons}
    if not (wood & used):
        continue
    colors1, vs, fs, sc, old = json.load(open("hillside/" + name + ".pack"))
    assert len(colors1) <= len(lookup)
    for i, k in enumerate(lookup[: len(colors1)]):
        if k in wood:
            colors1[i] = aged(k)
    digest = hashlib.sha1((vs + fs + str(colors1)).encode()).hexdigest()[:10]
    name2 = "Aged_" + name
    json.dump(
        [colors1, vs, fs, sc, digest], open("hillside/finish/" + name2 + ".pack", "w"), separators=(",", ":")
    )
    job.append(dict(key=name2, hash=digest, tri=len(fs) // 14, part=name, old=old))
# Replace placeholder letter faces on the Blender copy below.
mats = {}
rgb = []
font = bpy.data.fonts.load(_font_dir + "impact.ttf")


def raised(s, x, z, w, h, y):
    f = bpy.data.curves.new("Letterpress", "FONT")
    f.body = s
    f.font = font
    f.resolution_u = 3
    f.extrude = 0.025
    f.space_character = 1.065
    obj = bpy.data.objects.new("type", f)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    m = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    vv = [v.co for v in m.vertices]
    x0 = min(v.x for v in vv)
    x1 = max(v.x for v in vv)
    z0 = min(v.y for v in vv)
    z1 = max(v.y for v in vv)
    loc = [
        (x + w * ((v.x - x0) / (x1 - x0) - 0.5), y - v.z * 1.75, z + h * ((v.y - z0) / (z1 - z0) - 0.5))
        for v in vv
    ]
    add(
        loc,
        [p.vertices[:] for p in m.polygons],
        ["fff0ce" if p.normal.z > 0.6 else "603121" for p in m.polygons],
    )
    bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.meshes.remove(m)
    bpy.data.curves.remove(f)


def plaque(n, name, w, h):
    global vt, faces, idx
    vt = []
    faces = []
    idx = []
    navy = name in ["Restrooms", "Women", "Men"]
    logo = not navy and name not in ["APPLE", "BLASTERS"] and n != "raceBarn"

    def box(x, y, z, w, d, h, k):
        geo(["B", k, x, y, z, w, d, h, 0, 0, 0, ""])

    box(0, 0.012, 0, w, 0.17, h, "5e3120")
    box(0, -0.085, 0, w - 0.018, 0.043, h - 0.018, "e6d4ab")
    inset = h * 0.046
    count = round(w / (h * 0.42))
    inks = ["892220", "922321", "8c1f1d", "942521", "8d201e"] if not navy else ["203451", "223a57"]
    for i in range(count):
        delta = (w - 2 * inset) / count
        box((i - (count - 1) / 2) * delta, -0.117, 0, delta - 0.009, 0.03, h - 2 * inset, inks[i % len(inks)])
    for side in [-1, 1]:
        for j in [-1, 1]:
            tube(
                (side * (w / 2 - 0.11 * h), -0.125, j * h * 0.337),
                (side * (w / 2 - 0.11 * h), -0.166, j * h * 0.337),
                0.052 * h,
                "c3ab80",
                0,
            )
    lead = 0.89 * h if logo else 0
    if logo:
        cx = -w / 2 + h * 0.55

        def badge(points, ink, y):
            pts = [(cx + a * h, y, b * h) for a, b in points]
            add(pts, [tuple(range(len(pts)))], ink)

        def ellipse(x, z, rx, rz, tilt, ink, y):
            badge(
                [
                    (x + rx * cos(i * pi / 10) + tilt * sin(i * pi / 10), z + rz * sin(i * pi / 10))
                    for i in range(20)
                ],
                ink,
                y,
            )

        ellipse(0, 0.035, 0.142, 0.318, -0.072, "4d2418", -0.15)
        ellipse(0, 0.033, 0.122, 0.294, -0.072, "ffc540", -0.157)
        for i in [-1, 1]:
            for j in range(3):
                ellipse(i * 0.055 - 0.02 * j, 0.012 + 0.066 * j, 0.017, 0.022, 0, "d7891e", -0.163)
        badge(
            [(-0.04, -0.30), (-0.06, -0.11), (-0.30, 0.02), (-0.16, -0.24), (0.06, -0.365)], "498448", -0.17
        )
        badge(
            [(0.025, -0.36), (-0.03, -0.13), (0.235, 0.13), (0.19, -0.116), (0.092, -0.245)], "79a544", -0.178
        )
        badge([(-0.06, -0.08), (0.18, 0.02), (0.036, -0.19)], "96b84a", -0.184)
    w1 = w - 0.44 * h - lead
    title = {"CONK THE CROW": "Conk the Crow"}.get(name, name)
    raised(title, lead * 0.5, 0, min(w1, len(title) * h * 0.63), 0.653 * h, -0.174)
    mesh = bpy.data.meshes.new("Painted | " + name)
    mesh.from_pydata(vt, [], faces)
    mesh.update()
    for ma in mats.values():
        mesh.materials.append(ma)
    for p, k in zip(mesh.polygons, idx):
        p.material_index = k
    return mesh


pl = {}
for i, (id, (w, h)) in enumerate(names.items()):
    n, name = id.split("|")
    if name == "Restrooms":
        h = 1.88
    mesh = pl[id] = plaque(n, name, w, h)
    packob("Painted_%02d" % i, mesh, dict(sign=name, source=n, w=w, h=h))
json.dump(job, open("hillside/finish/work.json", "w"), indent=1)
print(len(job), sum(p["tri"] for p in job))
for r in job:
    print(r["key"], r["tri"])


# Assemble finished lettering and move the arena as a unit to its west path frontage.
def race_loc(x, y, z):
    return V((356, 430, 0)) + mat(-33, 0, 0) @ V((x - 399, y - 415, z))


old = [o for o in bpy.context.scene.objects if o.type == "FONT" and o.parent]
boards = set(o.parent for o in old)
print("Old signs", len(old), len(boards))
for o in old + list(boards):
    bpy.data.objects.remove(o, do_unlink=True)
for o in bpy.data.collections["West 7"].objects:
    if o.name.startswith("Country Pig Races |"):
        o.location = race_loc(*o.location)
        o.rotation_euler.z -= radians(33)
num = 0
for i in range(1, 9):
    data = json.load(open("hillside/Hill%d.json" % i))
    coll = bpy.data.collections["West " + str(i)]
    for label, key, x, y, a, h in data["sites"]:
        if label == "Country Pig Races":
            x, y, h = race_loc(x, y, h)
            a -= 33
        for row in data["parts"][key]:
            if row[0] != "S":
                continue
            mesh = pl[key + "|" + row[-1]]
            obj = bpy.data.objects.new(row[-1] + " | Enamel", mesh)
            coll.objects.link(obj)
            rel = V(row[2:5])
            if row[-1] == "Restrooms":
                rel += V((0, -1.28, -0.98))
            if row[-1] in ["Men", "Women"]:
                rel.z -= 0.29
            obj.location = V((x, y, h)) + mat(a, 0, 0) @ rel
            obj.rotation_euler.z = radians(a + row[8])
            num += 1
        if key == "wash":
            for xx in (-4.35, 4.35):
                bpy.ops.mesh.primitive_cube_add(
                    size=1, location=V((x, y, h)) + mat(a, 0, 0) @ V((xx, -18.81, 8.55))
                )
                o = bpy.context.object
                o.name = "Marquee bracket"
                o.scale = (0.32, 1.45, 0.37)
                o.rotation_euler.z = radians(a)
                o.data.materials.append(bpy.data.materials["wood"])
                for c in list(o.users_collection):
                    c.objects.unlink(o)
                coll.objects.link(o)
print("Finished signs", num)
assert num == len(boards) == 31
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/CherryCrestWestRefined.blend"))
