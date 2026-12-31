import bpy,math,os
from mathutils import Vector
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.world=bpy.data.worlds.new('Soft daylight')
scene.world.color=(.425,.49,.59)
scene.render.resolution_x=1840
scene.render.resolution_y=616
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.render.filepath=os.path.abspath('WestFarmPreview.png')
samples=[('WestDormerBarn',-30,math.radians(-32)),('WestGrandmasKitchen',9,math.radians(26)),('WestIslandGambrel',38,math.radians(-34))]
buildings=[(bpy.data.objects[n].location.copy(),x,ang) for n,x,ang in samples]
for ob in scene.objects:
 for center,x,a in buildings:
  if (ob.location-center).length<.1:
   ob.location=(x,0,0)
   ob.rotation_euler.z=a
   break
for mat in bpy.data.materials:
 if len(mat.name)!=6:continue
 col=mat.diffuse_color
 if mat.name not in 'a1714c 996943 95623e 9f6c44 865736 6b462f aa7b51 523524 573020'.split():continue
 mat.use_nodes=True
 nodes=mat.node_tree.nodes
 links=mat.node_tree.links
 tex=nodes.new("ShaderNodeTexCoord")
 mul=nodes.new("ShaderNodeVectorMath")
 mul.operation='MULTIPLY'
 mul.inputs[1].default_value=(3.4,3.4,.23)
 links.new(tex.outputs['Object'],mul.inputs[0])
 noise=nodes.new("ShaderNodeTexNoise")
 noise.inputs['Detail'].default_value=3
 links.new(mul.outputs[0],noise.inputs[0])
 ramp=nodes.new("ShaderNodeValToRGB")
 for item,f in zip(ramp.color_ramp.elements,(.26,1.36)):
  item.color=tuple(v*f for v in col[:3])+(1,)
 links.new(noise.outputs[0],ramp.inputs[0])
 links.new(ramp.outputs[0],nodes.get('Principled BSDF').inputs['Base Color'])
bpy.ops.mesh.primitive_plane_add(size=1000,location=(0,0,0))
floor=bpy.data.materials.new('Studio floor')
floor.diffuse_color=(.44,.458,.443,1)
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(0,-108,35))
cam=bpy.context.object
scene.camera=cam
cam.data.type='ORTHO'
cam.data.ortho_scale=106
cam.rotation_euler=(Vector((0,0,8.5))-cam.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN')
sun=bpy.context.object
sun.data.energy=2.25
sun.data.angle=.18
sun.data.color=(1,.925,.81)
sun.rotation_euler=Vector((.52,.65,-1)).to_track_quat('-Z','Y').to_euler()
bpy.ops.render.render(write_still=True)
