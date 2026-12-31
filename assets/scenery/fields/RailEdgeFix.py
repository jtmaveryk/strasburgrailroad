"""Run in the matching Style D source file with Blender --background --python RailEdgeFix.py -- 1 (or 5)."""

from pathlib import Path
import bpy, sys, json
from mathutils import Vector

field = int(sys.argv[-1])
task = {
    1: (
        "BuildCrossingNineFinal.py",
        "CrossingNine",
        1,
        "SouthCornOne",
        "Style D - Crossing Nine Final.blend",
    ),
    5: ("BuildSouthRail.py", "SouthRail", 4, "MotelCorn", "Style D - South Rail.blend"),
}
script, batch, idx, key, source = task[field]
project = Path(__file__).resolve().parent
root = project / "studies"
assert Path(bpy.data.filepath).name == source
prefix = batch + ("%02d" % idx)
mats = {
    ("Corn", label): bpy.data.meshes[prefix + part].materials[0]
    for label, part in [("Canopy", "Canopy"), ("Leaves", "Stalks")]
}
# Reuse original survey, UV layout, generator and seeds. Only the revised rim file and export target differ.
src = (project / script).read_text(encoding="utf-8-sig")
src = src.split("for idx,item in enumerate(selection,1):build(idx,item)")[0]
src = "\n".join(s for s in src.splitlines() if not s.startswith(("assert Path(bpy.data.filepath)", "mats=")))
a = "code='" + batch + "%02d'%idx"
b = "'" + batch + "Rim%d.json'%idx"
assert a in src and b in src
src = src.replace(a, "code='" + key + "'").replace(b, "'" + key + "Rim.json'")
exec(compile(src, script, "exec"), globals())
build(idx, selection[idx - 1])
assert len(out) == 2
sc.name = "South Corn" + str(field) + " | Rail edge"
(root / (key + "Spec.json")).write_text(json.dumps(out, indent=1))
x, h, z = out[key + "Canopy"]["xyz"]
for col in list(bpy.data.collections):
    if not col.children and not col.objects:
        bpy.data.collections.remove(col)
bpy.ops.object.camera_add(location=(-x, z, 1320))
cam = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 1180
cam.data.clip_end = 4000
cam.name = "Crop plan"
sc.camera = cam
sc.render.resolution_x = 1540
sc.render.resolution_y = 1100
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active
            view.camera = cam
            view.clip_end = 4000
            view.region_3d.view_location = Vector((-x, z, h))
            view.region_3d.view_distance = 970
            view.region_3d.view_perspective = "CAMERA"
sc.render.filepath = "//"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root / (key + ".blend")))
