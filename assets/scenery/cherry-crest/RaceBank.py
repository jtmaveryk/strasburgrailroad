import bpy, json, os, math

src = open("WestYard.py", encoding="utf-8-sig").read()
exec(src[: src.index("library={}")].replace("hillside/'+key", "hillside/finish/'+key"))
bpy.ops.wm.open_mainfile(filepath=os.path.abspath("blender/CherryCrestWestRefined.blend"))
rows = json.load(open("hillside/BankProfiles.json", encoding="utf-8-sig"))
assets = []
coll = bpy.data.collections["West 7"]
previous = [obj for obj in coll.objects if obj.type == "MESH" and obj.data.name == "stands_0"]
assert len(previous) == 3
for obj in previous:
    bpy.data.objects.remove(obj, do_unlink=True)
mats = {}
rgb = []
for n, sec in enumerate(rows):
    k = "HillsideSeats_" + str(n + 1)
    define(k)
    steps = []
    legs = []
    for j, line in enumerate(sec):
        y = j * 3.32
        foot = round(max(t[1] for t in line) + 0.31, 3)
        z = round(max(foot + 1.78, max(t[5] for t in line) + 0.87), 3)
        steps.append([y, z, foot])
        for i in [-1, 0, 1]:
            B(0, y + 0.53 * i, z - 0.125, 21, 0.506, 0.25, ["724b2f", "6c432b", "70482e"][i + 1])
        for i in [-1, 1]:
            B(0, y - 1.4 + i * 0.2575, foot - 0.116, 21, 0.49, 0.232, "543521")
        for ix, x in [(1, -9.19), (2, -3.11), (4, 3.11), (5, 9.19)]:
            h = line[ix]
            for yy, b, t in [(y, min(h[2:5]) - 0.24, z - 0.54), (y - 1.44, min(h[7:]) - 0.22, foot - 0.22)]:
                B(x, yy, (b + t) / 2, 0.39, 0.35, t - b, "4d321f")
                legs.append([x, round(yy, 3), round(b, 3)])
            B(x, y, z - 0.4, 0.43, 1.53, 0.31, "5a3a24")
            B(x, y - 1.44, foot - 0.31, 0.4, 0.84, 0.17, "4e3221")
            for off in [-0.53, 0.53]:
                C(x, y + off, z + 0.003, 0.016, 0.071, "39332c")
            if j == 5:
                B(x, y + 0.86, z + 0.26, 0.29, 0.27, 2.54, "513421")
        if j == 5:
            for u in [0.72, 1.3]:
                B(0, y + 0.65, z + u, 21, 0.18, 0.49, "64402a")
    mesh = meshOf(k, stack)
    key, sha, num = compress(mesh, k)
    obj = bpy.data.objects.new("Country Pig Races | Bank " + str(n + 1), mesh)
    coll.objects.link(obj)
    s = n - 1
    obj.location = V((356, 430, 0)) + mat(-42, 0, 0) @ V((24 * s, 34 - abs(s) * 0.74, 0))
    obj.rotation_euler.z = radians(-42 - 3.5 * s)
    assets.append(dict(key=k, hash=sha, tri=num, levels=steps, legs=legs))
    print(k, num, steps)
json.dump(assets, open("hillside/BankSeats.json", "w"))
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/CherryCrestWestHillside.blend"))
