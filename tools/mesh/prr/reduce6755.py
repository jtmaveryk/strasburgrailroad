from pathlib import Path

_project = Path(__file__).resolve().parents[3]
_scratch = _project / "build" / "prr"
_scratch.mkdir(parents=True, exist_ok=True)
import bpy, math

s = bpy.context.scene
for o in s.objects:
    if o.type != "MESH" or len(o.data.polygons) < 2000 or "Drivers" in o.name:
        continue
    bpy.context.view_layer.objects.active = o
    mod = o.modifiers.new("Simplify", "DECIMATE")
    mod.ratio = 0.41
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.set_sharp_from_angle(angle=math.radians(35))
print(sum(len(o.data.loop_triangles) for o in s.objects if o.type == "MESH"))
import bpy, math
from mathutils import Vector

s = bpy.context.scene
s.render.engine = "BLENDER_WORKBENCH"
sh = s.display.shading
sh.light = "STUDIO"
sh.color_type = "VERTEX"
sh.show_cavity = True
sh.cavity_type = "WORLD"
sh.show_specular_highlight = True
s.world = bpy.data.worlds.new("Slate")
s.world.color = (0.22, 0.25, 0.29)
s.view_settings.view_transform = "Standard"
s.view_settings.exposure = 1
ca = bpy.data.cameras.new("Review")
ob = bpy.data.objects.new("Review", ca)
s.collection.objects.link(ob)
s.camera = ob
ca.type = "ORTHO"
ca.ortho_scale = 95
ob.location = (100, 48, 22)
ob.rotation_euler = (-ob.location).to_track_quat("-Z", "Y").to_euler()
s.render.resolution_x = 1300
s.render.resolution_y = 480
s.render.resolution_percentage = 100
s.render.filepath = str(_scratch / "test.png")
bpy.ops.render.render(write_still=True)
