from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, json, os, bmesh, math
from mathutils import Vector

d = str(_scratch) + "/"
g = json.load(open(_project / "assets/rolling-stock/PRR-5711-5809/source/pair.gltf"))
g["nodes"][0].update(translation=[0, 0, 0], rotation=[0, 0, 0, 1])
for i, n in enumerate(g["nodes"]):
    n["name"] = "src5711_%04d" % i
json.dump(g, open(d + "local5711.gltf", "w"))
scene = bpy.data.scenes.new("5711 workshop")
bpy.context.window.scene = scene
import contextlib, io

with contextlib.redirect_stdout(io.StringIO()):
    bpy.ops.import_scene.gltf(filepath=d + "local5711.gltf")
import collections

t = collections.Counter()
for o in scene.objects:
    if o.type != "MESH":
        continue
    a = o.data.color_attributes[0]
    t[
        (
            a.domain,
            a.data_type,
            o["Color"],
            len(set(tuple(round(x * 255) for x in v.color[:3]) for v in a.data)),
        )
    ] += 1
print(t)
