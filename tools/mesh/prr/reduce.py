import bpy, math

s = bpy.context.scene
for o in s.objects:
    if o.type != "MESH" or len(o.data.polygons) < 3000 or "Drivers" in o.name:
        continue
    bpy.context.view_layer.objects.active = o
    mod = o.modifiers.new("Simplify", "DECIMATE")
    mod.ratio = 0.56
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.set_sharp_from_angle(angle=math.radians(35))
print(sum(len(o.data.loop_triangles) for o in s.objects if o.type == "MESH"))
bpy.ops.render.render(write_still=True)
