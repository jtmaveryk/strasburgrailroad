from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, json, os, bmesh, math
from mathutils import Vector

d = str(_scratch) + "/"
g = json.load(open(_project / "assets/rolling-stock/PRR-1361/source/PRR.gltf"))
g["nodes"][0].update(translation=[0, 0, 0], rotation=[0, 0, 0, 1])
for i, n in enumerate(g["nodes"]):
    n["name"] = "src1361_%04d" % i
json.dump(g, open(d + "local.gltf", "w"))
scene = bpy.data.scenes.new("1361 workshop")
bpy.context.window.scene = scene
bpy.ops.import_scene.gltf(filepath=d + "local.gltf")
objs = [o for o in scene.objects if o.type == "MESH"]
print(
    len(objs),
    sum(len(o.data.polygons) for o in objs),
    objs[0].name,
    objs[0].items()[:2] if False else list(objs[0].items())[:4],
    list(objs[0].data.color_attributes.keys()),
)
for o in objs:
    if (o.matrix_world.translation - Vector((-3.064, -0.541, 2.076))).length < 0.01:
        print(o.name, o.dimensions)
