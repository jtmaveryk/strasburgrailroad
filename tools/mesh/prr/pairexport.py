from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, collections, json, math
from mathutils import Vector

src = bpy.data.scenes["Pennsylvania 5711"]
s = bpy.data.scenes.new("5711 Studio Export")
bpy.context.window.scene = s
d = str(_scratch) + "/"
groups = collections.defaultdict(list)
for o in src.objects:
    if o.type != "MESH" or o.name.startswith(("Drivers", "Numbers", "Neon", "Glass")):
        continue
    mat = o.name.split()[-2].replace("Smoothplastic", "SmoothPlastic").replace("Diamondplate", "DiamondPlate")
    me = o.data
    cols = ["".join("%02x" % round(x * 255) for x in a.color_srgb[:3]) for a in me.color_attributes[0].data]
    for t in me.loop_triangles:
        assert len(set(cols[i] for i in t.vertices)) == 1
        groups[mat + "_" + cols[t.vertices[0]]].append((me, tuple(t.vertices)))
info = {}
for k, faces in groups.items():
    for j in range(0, len(faces), 9500):
        name = "PRR_" + k + "_" + str(j // 9500)
        ids = {}
        V = []
        F = []
        for me, face in faces[j : j + 9500]:
            tri = []
            for i in face:
                if (me, i) not in ids:
                    ids[me, i] = len(V)
                    V.append(me.vertices[i].co.copy())
                tri.append(ids[me, i])
            F.append(tri)
        center = Vector([(min(v[i] for v in V) + max(v[i] for v in V)) / 2 for i in range(3)])
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([v - center for v in V], [], F)
        mesh.update()
        mesh.set_sharp_from_angle(angle=math.radians(35))
        for p in mesh.polygons:
            p.use_smooth = True
        obj = bpy.data.objects.new(name, mesh)
        s.collection.objects.link(obj)
        obj.location = center
        obj.select_set(True)
        info[name] = [
            round(f, 6)
            for f in (
                center.x,
                center.z,
                -center.y,
                *[max(v[i] for v in V) - min(v[i] for v in V) for i in (0, 2, 1)],
            )
        ]
json.dump(info, open(d + "coords5711.json", "w"))
bpy.ops.export_scene.fbx(
    filepath=d + "PRR_5711.fbx",
    use_selection=True,
    object_types={"MESH"},
    global_scale=0.01,
    apply_unit_scale=False,
    axis_forward="-Z",
    axis_up="Y",
    bake_space_transform=True,
    bake_anim=False,
)
bpy.context.window.scene = src
print(len(info))
