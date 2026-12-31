import bpy, math, os
from mathutils import Vector

sc = bpy.context.scene
sc.world = bpy.data.worlds.new("Overcast")
sc.world.use_nodes = True
sc.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.56, 0.66, 0.77, 1)
sc.render.engine = "CYCLES"
sc.cycles.samples = 6
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 3
sc.render.resolution_x = 720
sc.render.resolution_y = 834
sc.render.resolution_percentage = 100
sc.view_settings.view_transform = "Standard"
bpy.ops.mesh.primitive_plane_add(size=1000, location=(0, 0, 0))
m = bpy.data.materials.new("Warm grey")
m.diffuse_color = (0.312, 0.298, 0.258, 1)
bpy.context.object.data.materials.append(m)


def aim(o, at=(0, 0, 3.95)):
    o.rotation_euler = (Vector(at) - o.location).to_track_quat("-Z", "Y").to_euler()


bpy.ops.object.camera_add(location=(-9, -16, 9.35))
sc.camera = bpy.context.object
aim(sc.camera)
sc.camera.data.lens = 54
for loc, en, sz, col in [((-6, -7, 14), 1650, 7, (1, 0.90, 0.8)), ((6, 3, 10), 1100, 5, (0.88, 0.92, 1))]:
    bpy.ops.object.light_add(type="AREA", location=loc)
    l = bpy.context.object
    l.data.energy = en
    l.data.size = sz
    l.data.color = col
    aim(l)
sc.render.filepath = os.path.abspath("OuthousePreview.png")
bpy.ops.render.render(write_still=True)
