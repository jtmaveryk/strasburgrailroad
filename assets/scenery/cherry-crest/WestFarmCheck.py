import bpy, os, math
from mathutils import Vector

s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 2
s.cycles.use_denoising = False
s.world = bpy.data.worlds.new("Day")
s.world.color = (0.6, 0.61, 0.65)
s.render.resolution_x = 840
s.render.resolution_y = 490
s.render.resolution_percentage = 100
s.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
s.camera = cam
cam.data.type = "ORTHO"
bpy.ops.object.light_add(type="SUN", location=(20, -28, 40))
sun = bpy.context.object
sun.data.energy = 1.9
for i, (name, d, loc) in enumerate(
    [
        ("WestDormerBarn", 50, (32, -53, 18)),
        ("WestGrandmasKitchen", 45, (-33, -51, 15)),
        ("WestIslandGambrel", 28, (34, -59, 11)),
        ("WestGrandmasKitchen", 44, (18, 51, 18)),
    ]
):
    m = bpy.data.objects[name]
    for ob in s.objects:
        if ob.type == "MESH":
            ob.hide_render = (ob.location - m.location).length > 0.1
    cam.data.ortho_scale = d
    vec = m.rotation_euler.to_matrix() @ Vector(loc)
    cam.location = m.location + Vector((0, 0, 9 if i == 0 else 7.4)) + vec
    cam.rotation_euler = (-vec).to_track_quat("-Z", "Y").to_euler()
    sun.rotation_euler = (
        (-(m.rotation_euler.to_matrix() @ Vector((-24, (-21 if i != 3 else 21), 35))))
        .to_track_quat("-Z", "Y")
        .to_euler()
    )
    s.render.filepath = os.path.abspath("WestCheck%d.png" % i)
    bpy.ops.render.render(write_still=True)
