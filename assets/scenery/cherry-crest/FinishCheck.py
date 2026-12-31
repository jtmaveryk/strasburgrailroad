import bpy, collections, json, os, glob

for f in ["BarnAndGrill.blend", "CherryCrestWest.blend"]:
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath("blender/" + f))
    print(f, [(i.name, i.size[:]) for i in bpy.data.images if i.size.x > 0])
    names = set()
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.data.name in names:
            continue
        names.add(ob.data.name)
        m = ob.data
        if f.startswith("Barn"):
            uv = m.uv_layers.active
            print(
                ob.name,
                [a.name for a in m.materials],
                sorted(
                    collections.Counter(
                        (int(uv.data[p.loop_start].uv[0] * 8), int(uv.data[p.loop_start].uv[1] * 8))
                        for p in m.polygons
                    ).items(),
                    key=lambda v: -v[1],
                )[:8]
                if uv
                else "",
            )
        elif " | " in ob.name and m.name.endswith(("_0", "_1", "_2")):
            print(
                m.name,
                [
                    (m.materials[i].name, n)
                    for i, n in collections.Counter(p.material_index for p in m.polygons).most_common()
                ][:12],
            )
