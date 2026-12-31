import bpy,math,json,os
from mathutils import Vector
from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
colors=['a55e30','b2723d','704125','d39a59','66765f','435342','a93529','51331d']
mats=[]
for i,c in enumerate(colors):
 m=bpy.data.materials.new('Finish %02d'%i);m.diffuse_color=tuple((j/255)**2.2 for j in bytes.fromhex(c))+(1,);m.roughness=.8;mats.append(m)
def reset():
 global pts,faces,ids
 pts=[];faces=[];ids=[]
def face(f,k):
 faces.append(f);ids.append(k)
def rod(a,b,r,k=0,n=6,d=None):
 a,b=Vector(a),Vector(b);v=(b-a).normalized();u=v.cross(Vector((0,0,1)) if abs(v.z)<.99 else Vector((1,0,0))).normalized();w=v.cross(u);base=len(pts)
 for q in (a,b):
  for i in range(n):
   t=(i+.5)*2*pi/n;f=1.41421356 if n==4 else 1
   pts.append(q+f*(r*cos(t)*u+(d or r)*sin(t)*w))
 for i in range(n):
  j=(i+1)%n;face([base+i,base+j,base+j+n,base+i+n],k)
 face([base+i for i in reversed(range(n))],k);face([base+n+i for i in range(n)],k)
import numpy as np
im=bpy.data.images.load(os.path.abspath('textures/ShowLabels.png'))
a=np.array(im.pixels[:]).reshape(512,1024,4)
arr=np.ones((1024,1024,4));arr[512:]=a
for i,c in enumerate(['705e4d','8b512d','495746','373431','897556','524135','65665c','231e17']):
 arr[:512,i*128:(i+1)*128,:3]=np.clip(np.array(list(bytes.fromhex(c)))/255+np.random.default_rng(i).normal(0,.036,(1,128,1)),0,1)
tex=bpy.data.images.new('Showyard atlas',1024,1024);tex.pixels.foreach_set(arr.astype('float32').ravel());tex.pack()
ma=bpy.data.materials.new('Farm finishes');ma.use_nodes=True
node=ma.node_tree.nodes.new('ShaderNodeTexImage');node.image=tex;node.location=(-600,200);ma.node_tree.links.new(node.outputs[0],ma.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
def B(x,y,z,w,d,h,k=0):
 rod((x-w/2,y,z),(x+w/2,y,z),d/2,k,4,h/2)
def label(x,y,z,w,h,k):
 B(x,y,z,w,.15,h,5)
 i=len(pts)
 for s,t in [(-1,-1),(1,-1),(1,1),(-1,1)]:pts.append(Vector((x+s*w*.5,y-.087,z+t*h*.5)))
 face(list(range(i,i+4)),k)
def save(name,offset=(0,0,0)):
 me=bpy.data.meshes.new(name);me.from_pydata(pts,[],faces);me.update()
 ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);ob.location=offset
 me.materials.append(ma);uv=me.uv_layers.new()
 center=sum((Vector(q) for q in ob.bound_box),Vector())/8
 def xyz(p):return [p.x,p.z,-p.y]
 vs=''.join('%04x'%round(v*1500+32768) for p in pts for v in xyz(p-center))
 for p,k in zip(me.polygons,ids):
  loops=list(p.loop_indices)
  pp=[pts[me.loops[l].vertex_index] for l in loops]
  u=max([q-pp[0] for q in pp[1:2]+pp[-1:]],key=lambda x:x.length).normalized()
  v=p.normal.cross(u)
  def scale(axis):
   s=[q.dot(axis) for q in pp];return [(x-min(s))/max(.0001,max(s)-min(s)) for x in s]
  for j,(l,s,t) in enumerate(zip(loops,scale(v),scale(u))):
   if k>=8:
    x,y,w,h=[(1,1,1022,254),(805,261,214,246),(3,261,788,64)][k-8]
    x+=w*(j in (1,2));y+=h*(j<2)
   else:x=k*128+5+s*116;y=518+478*t
   uv.data[l].uv=(x/1024,1-y/1024)
 me.calc_loop_triangles()
 ts=''.join('%03x%03x%03x'%(me.loops[l].vertex_index,round(uv.data[l].uv.x*2048),round((1-uv.data[l].uv.y)*2048)) for tri in me.loop_triangles for l in tri.loops)
 json.dump([xyz(center),vs,ts],open("geometry/" + name+'.pack','w'));reset()
reset()
# stage
B(0,0,-.26,21,12,.52,5)
for i in range(-10,11):
 B(i,5.82,3.44,.988,.26,10.72,0)
 B(i,-5.98,.59,.988,.26,4.78,0)
 if i%2==0:B(i-.47,-6.123,1.43,.064,.054,3.05,5)
for s in [-1,1]:
 for i in range(12):
  y=-5.5+i;top=11.35-abs(y)*.392
  B(10.38*s,y,(top-1.96)/2,.28,.987,top+1.96,0)
 B(10.23*s,-6.04,3.62,.48,.54,10.84,5)
 B(s*5,-6.85,9.36,.27,.48,3.21,5)
 B(s*10.21,0,2.92,.36,12,.28,5)
B(0,-6,8.5,21,.65,.68,5);B(0,-6,3.05,21,.74,.21,5)
for i in range(-9,10,3):
 B(i,-6.16,2.64,.25,.16,.66,3)
 rod((i,-6.26,2.78),(i,-6.32,2.78),.058,6)
B(0,5.47,4.36,20.7,.21,.32,5)
save('TimberStage',(0,31,3.85))
for s in [-1,1]:
 def slope(x,w,z,d,k):rod((x,0,z),(x,s*7,z-2.74),w/2,k,4,d/2)
 slope(0,23,11.35,.2,6)
 for j in range(-11,12):slope(j,.055,11.47,.09,3)
 for j in [-1,1]:slope(j*11.46,.19,11.23,.48,4)
 for j in range(-10,11,2):rod((j,s*5.63,8.86),(j,s*6.86,8.38),.11,5,4,.17)
B(0,0,11.51,23.2,.54,.13,3)
save('FoldedRoof',(0,31,3.85))
label(0,0,0,12.6,3.14,8)
save('ChickenBoard',(0,23.92,13.97))
label(0,0,0,2.25,3.76,9)
save('Wayfinder',(33,-20.38,8.35))
# bins
B(0,0,1.56,6.57,2.55,3.48,5)
B(0,1.21,3.92,6.61,.12,1.51,5)
for s in [-1,1]:
 for j in range(5):
  B(3.32*s,-1.04+j*.52,2.22,.13,.51,4.85,1)
 for j in range(4):
  B(3.32*s,0,4.73+j*.22,.13,2.31-j*.62,.23,1)
  rod((0,s*(1.61-.4*j),4.74+.23*j),(0,s*(1.13-.4*j),5.02+.23*j),3.55,2,4,.052)
 B(1.65*s,-1.32,1.58,3.2,.12,3.35,1)
 for j in range(-2,3):B(1.65*s+.633*j,-1.397,1.58,.618,.078,3.3,1)
 for t in [-1,1]:
  B(1.65*s+t*1.46,-1.48,1.58,.228,.12,3.32,5)
  B(1.65*s,-1.48,1.58+t*1.54,3.1,.12,.24,5)
  rod((1.65*s-1.38,-1.5,1.58+t*1.46),(1.65*s+1.38,-1.5,1.58-t*1.46),.06,1,4,.115)
  B(s*2.84,-1.58,1.6+t*1.25,.86,.1,.16,3)
  B(s*3.16,-1.59,1.6+t*1.25,.14,.12,.42,3)
  for j in [2.53,3.16]:rod((j*s,-1.64,1.6+t*1.25),(j*s,-1.7,1.6+t*1.25),.047,6)
B(0,-1.62,1.57,.7,.11,.14,3);B(0,-1.68,1.48,.12,.09,.27,3)
B(0,0,5.71,7.24,.36,.1,2)
B(0,-1.34,3.91,6.73,.13,1.28,2)
for x in [0,2.19]:
 B(x,-1.425,3.93,1.57,.08,.91,7)
 B(x,-1.49,3.46,1.62,.16,.075,6)
rod((-2.2,-1.39,3.91),(-2.2,-1.59,3.91),.34,6,16)
rod((-2.2,-1.59,3.91),(-2.2,-1.61,3.91),.279,7,16)
label(0,-1.51,4.65,6.88,.52,10)
save('SortingStation',(29,-21.8,-.6))
for j in [-1,1]:
 B(0,j*.4,1.69,12,.77,.21,1)
 B(4.65*j,0,1.42,.41,1.68,.32,5)
 for r in [-1,1]:
  rod((4.65*j,r*.33,1.53),(4.65*j,r*.85,-.31),.145,5,4)
  rod((4.65*j,r*.4,1.77),(4.65*j,r*.4,1.807),.05,3)
B(0,0,.65,9.5,.22,.25,5)
save('TrestleSeat',(8,5,.3))
for j in range(16):
 a=j*pi/8
 rod((0,0,0),(0,0,3.55),1.265,5,16)
 break
for z in [.49,1.78,3.14]:rod((0,0,z-.08),(0,0,z+.08),1.31,3,16)
save('ShowCask',(-12,25,1.9))
B(0,0,0,.56,.56,10,4)
save('Lumber')
B(0,0,0,.6,.6,.24,3)
save('Collar')
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("blender/ChickenShow.blend"))
