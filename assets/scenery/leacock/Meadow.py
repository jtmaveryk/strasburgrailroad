import bpy, json, struct, base64
from pathlib import Path

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
# Samples of the two facing 48-stud grids, in Roblox coordinates.
heights = {
    "-17664": {
        "0": 31.2,
        "48": 27,
        "96": 22.8,
        "144": 18.6,
        "192": 14.7,
        "240": 11.1,
        "288": 7.1,
        "336": 3.2,
        "384": 2.4,
        "432": 2.4,
        "480": 2.4,
        "528": 2.4,
        "576": 2.4,
        "624": 2.4,
        "672": 2.4,
        "720": 2.4,
        "768": 2.4,
        "816": 2.4,
        "864": 2.4,
        "912": 2.4,
        "-288": 56.4,
        "-240": 52.2,
        "-192": 48,
        "-144": 43.8,
        "-96": 39.6,
        "-48": 35.4,
    },
    "-17616": {
        "0": 30.8,
        "48": 26.6,
        "96": 22.2,
        "144": 18.1,
        "192": 13.9,
        "240": 9.6,
        "288": 5.5,
        "336": 2.4,
        "384": 2.4,
        "432": 2.4,
        "480": 2.4,
        "528": 2.4,
        "576": 2.4,
        "624": 2.4,
        "672": 2.4,
        "720": 2.4,
        "768": 2.4,
        "816": 2.4,
        "864": 2.4,
        "912": 2.4,
        "960": 2.4,
        "-288": 56,
        "-240": 51.8,
        "-192": 47.6,
        "-144": 43.4,
        "-96": 39.2,
        "-48": 35,
    },
}
verts = []
faces = []
border = {}


def ix(x, z):
    if z == 970:
        y = 1.55
    elif z == -295:
        y = float(heights[str(x)]["-288"]) - 0.45
    elif x in (-17712, -17568) or z == 960:
        y = 2.4
    else:
        y = heights[str(x)][str(z)]
    p = (x, y, z)
    if p not in verts:
        verts.append(p)
    return verts.index(p)


def tile(x, z, end):
    a, b, c, d = ix(x, z), ix(x, end), ix(x + 48, end), ix(x + 48, z)
    faces.extend([(a, b, c), (a, c, d)])
    for i, j in [(a, b), (b, c), (c, d), (d, a)]:
        if (j, i) in border:
            del border[j, i]
        else:
            border[i, j] = True


tile(-17664, -295, -288)
for z in range(-288, 960, 48):
    tile(-17664, z, z + 48)
tile(-17712, 912, 960)
for x in (-17712, -17664, -17616):
    tile(x, 960, 970)


def skirt(i):
    x, y, z = verts[i]
    v = (x, y - 32, z)
    if v not in verts:
        verts.append(v)
    return verts.index(v)


for i, j in border:
    a, b = skirt(i), skirt(j)
    faces.extend([(j, i, a), (j, a, b)])


def uv(i):
    x, y, z = verts[i]
    return 0.5 + (x + 18000) / 11040, (z + 1536) / 10944


key = "MeadowLink"
m = bpy.data.meshes.new(key)
m.from_pydata([(x, -z, y) for x, y, z in verts], [], faces)
m.update()
ob = bpy.data.objects.new(key, m)
bpy.context.collection.objects.link(ob)
ob.color = (0.128, 0.351, 0.213, 1)
layer = m.uv_layers.new()
for l in m.loops:
    u, v = uv(l.vertex_index)
    layer.data[l.index].uv = (u, 1 - v)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Outer Meadow.blend"))
center = [(min(q) + max(q)) / 2 for q in zip(*verts)]
d = dict(size=[max(q) - min(q) for q in zip(*verts)], xyz=center, n=len(verts), t=len(faces), crop="Meadow")
data = b"".join(struct.pack("<fff", *[v - c for v, c in zip(p, center)]) for p in verts)
data += b"".join(struct.pack("<Hff", i, *uv(i)) for f in faces for i in f)
(out / (key + ".pack")).write_bytes(base64.b64encode(data))
(out / "Meadow.json").write_text(json.dumps({key: d}))
print(d)
