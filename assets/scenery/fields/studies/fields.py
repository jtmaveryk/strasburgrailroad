import bpy,os,math,json,random,sys
from mathutils import Vector as V
from math import sin,cos,pi
os.chdir(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='West Crossing  •  Crop studies'
sc.render.engine='CYCLES';sc.cycles.samples=7;sc.cycles.max_bounces=2;sc.cycles.transparent_max_bounces=64;sc.cycles.use_denoising=True
sc.render.resolution_x=1056;sc.render.resolution_y=540;sc.render.resolution_percentage=100
sc.view_settings.view_transform='Standard';sc.view_settings.exposure=-.19
world=sc.world=bpy.data.worlds.new('Sky')
world.use_nodes=True
bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND')
bg.inputs[0].default_value=(.62,.773,.92,1);bg.inputs[1].default_value=.75
bpy.ops.object.light_add(type='SUN',location=(-500,-300,100))
light=bpy.context.object;light.rotation_euler=(.50,-.59,-.03);light.data.energy=3.8;light.data.angle=.17;light.data.color=(1,.92,.78)
bpy.ops.object.camera_add();cam=sc.camera=bpy.context.object;cam.data.clip_end=3000
def shader(name,prefix,tint):
 m=bpy.data.materials.new(name);m.use_nodes=True
 nt=m.node_tree;new=nt.nodes.new;link=nt.links.new
 b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
 b.inputs['Specular'].default_value=.22
 for j,key in enumerate(['Color','Normal','Roughness']):
  file=(name[0]+'_' if j==0 else '')+prefix+'_'+key+'.png'
  t=new('ShaderNodeTexImage');t.image=bpy.data.images.load(os.path.abspath(file),check_existing=True)
  t.location=(-720,300-310*j)
  if j:t.image.colorspace_settings.name='Non-Color'
  if j==0:
   mul=new('ShaderNodeMixRGB');mul.location=(-340,245);mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1;mul.inputs[2].default_value=(*tint,1)
   link(t.outputs[0],mul.inputs[1]);link(mul.outputs[0],b.inputs['Base Color'])
   if 'Edge' in prefix:
    m.blend_method='CLIP';m.alpha_threshold=.45
    step=new('ShaderNodeMath');step.operation='GREATER_THAN';step.inputs[1].default_value=.42;step.location=(-360,10)
    link(t.outputs[1],step.inputs[0]);link(step.outputs[0],b.inputs['Alpha'])
  elif j==1:
   n=new('ShaderNodeNormalMap');n.location=(-315,-300);n.inputs[0].default_value=.79
   link(t.outputs[0],n.inputs[1]);link(n.outputs[0],b.inputs['Normal'])
  else:link(t.outputs[0],b.inputs['Roughness'])
 return m
def make(name,coll,vs,fs,uv,mat,offset):
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs);mesh.update()
 mesh.uv_layers.new(name="Field UV").data.foreach_set("uv",[i for f in fs for idx in f for i in uv[idx]])
 mesh.materials.append(mat)
 ob=bpy.data.objects.new(name,mesh);coll.objects.link(ob);ob.location=offset
 mesh.calc_loop_triangles()
 ob["Triangle count"]=len(mesh.loop_triangles)
 return len(mesh.loop_triangles)
def field(crop,style,col):
 random.seed(106+style);U=random.uniform
 corn=crop=='Corn'
 pts,faces,loc=json.load(open(crop+'.json'));v=[V((-x/100,y/100,z/100)) for x,y,z in pts]
 dx=loc[0]+11736.41992;dz=loc[1]-1344.31287
 offset=(-dx*.8660254+dz*.5,dx*.5+dz*.8660254,0)
 title='ABC'[style]+'  /  '+crop+'  /  '
 tint=([(1,1,1),(.76,.91,.84),(1.41,.91,.67)] if corn else [(1,1,1),(.94,.92,.87),(1.12,1.14,1.23)])[style]
 top=shader(title+'Canopy',crop+'Crown',(1,1,1))
 edge=shader(title+'Fringe',crop+'Edge',(1,1,1))
 h=([9.5,10.7,10][style] if corn else [4.15,4.6,4.5][style])
 border={};F=[]
 for face in faces:
  a,b,c=[x-1 for x in face]
  if (v[b]-v[a]).cross(v[c]-v[a]).z<0:continue
  F.append((a,b,c))
  for i,j in [(a,b),(b,c),(c,a)]:
   if (j,i) in border:del border[j,i]
   else:border[i,j]=1
 assert len(border)<190,len(border)
 nxt=dict(border.keys());loop=[next(iter(nxt))]
 while nxt[loop[-1]]!=loop[0]:loop.append(nxt[loop[-1]])
 assert len(loop)==len(border)
 sides={};up=V((0,0,1))
 for n,i in enumerate(loop):
  d=v[nxt[i]]-v[loop[n-1]];sides[i]=up.cross(d).normalized()
 def wave(x,y):
  return .035*sin(.088*x+.04*y)+.029*sin(.056*y-.12*x)+[.025,.093,.057][style]*cos(x*pi/16+y*.006)+.018*sin(x*.49+y*.25)
 uv=[];Vt=[];P=[];Q=[];T=[]
 size=([38,32,40] if corn else [83,88,79])[style]
 for i,(x,y,z) in enumerate(v):
  pos=v[i]+sides.get(i,V((0,0,0)))*h*.49
  pos.z+=h*((.31 if i in sides else [.737,.729,.71][style])+wave(x,y))
  Vt.append(pos);uv.append(((x+sin(y*.047)*.45)/size,y/(size*.94)))
 def card(p,q,a,b,ust,uen,v0=0,v1=1):
  j=len(P);P.extend((p,q,b,a));T.extend([(ust,v0),(uen,v0),(uen,v1),(ust,v1)]);Q.append([j,j+1,j+2,j+3])
 for i in loop:
  j=nxt[i];m=len(Vt)
  for k in [i,j]:
   a=v[k]+sides[k]*h*.355-up*.85
   Vt.append(a);uv.append((uv[k][0]+.05,uv[k][1]+.08))
  F.append((m,m+1,j,i))
  d=(v[j]-v[i]);L=d.length;front=(v[i].y<-155 or (abs(v[i].x)>370 and v[i].y<60))
  count=[2,4,4][style] if front else [1,2,2][style]
  for layer in range(count):
   distance=[.09,.226,.395,.69][layer]*h
   p=v[i]+sides[i]*distance;q=v[j]+sides[j]*distance
   if style:p+=sides[i]*U(-.058,.058)*h;q+=sides[j]*U(-.058,.058)*h
   f=U(.86,1.02)+.045*layer
   a=p+up*h*f+sides[i]*U(-.11,.11)*h;b=q+up*h*(f+U(-.09,.09))+sides[j]*U(-.11,.11)*h
   u=U(0,1)
   card(p-d*.036-up*.48,q+d*.036-up*.48,a-d*.045,b+d*.045,u,u+L/(h*U(3.55,4.5)))
  if front and style==2:
   for z in range(3):
    p=v[i]+d*(z+.5)/3+sides[i]*U(.15,.36)*h;length=U(.55,.8)*h
    diag=(d.normalized()*U(-.75,.75)+sides[i]).normalized()*length*.5
    a=p+up*U(.88,1.18)*h+V((-.15*h,.035*h,0))
    u=U(0,1)
    card(p-diag-up*.35,p+diag-up*.35,a-diag,a+diag,u,u+length/(h*4))
  if front and style==1 and corn:
   p=v[i]+d*.47+sides[i]*.24*h
   r=sides[i]*h*.24+d*.09
   card(p-r-up*.4,p+r-up*.4,p-r+up*h,p+r+up*h,.14,.29)
 # scattered lines of emerging foliage above the canopy
 if style:
  for i,(x,y,z) in enumerate(v):
   if i in sides:continue
   if style==1:
    if cos(x*pi/16+y*.006)<-.2 and y>-180:continue
    orient=U(-.29,.29)
   else:
    if y>-165 and U(0,1)<.66:continue
    orient=U(-1.4,1.4)
   r=V((cos(orient),sin(orient),0))*U(6.3,9.1)
   p=Vt[i]+V((U(-2,2),U(-5,5),-.34*h));q=p+up*h*U(.49,.66)+V((-h*.13,0,0))
   u=U(0,1)
   card(p-r,p+r,q-r,q+r,u,u+2*r.length/(h*4.1),.38,1)
 a=make(title+'Canopy',col,Vt,F,uv,top,offset)
 b=make(title+'Leaves',col,P,Q,T,edge,offset)
 return [a,b,a+b]
# Stand-in ground and lane solely for the comparison cameras
bpy.ops.mesh.primitive_grid_add(x_subdivisions=215,y_subdivisions=12,size=2100,location=(-430,0,0))
ground=bpy.context.object;ground.name="Preview lane  •  exclude from export"
terrain=[]
for crop,offset in [('Corn',0),('Wheat',-863.99)]:
 for x,y,z in json.load(open(crop+'.json'))[0]:
  if abs(y)<1100:terrain.append((offset-x/100,z/100))
for vert in ground.data.vertices:
 x=vert.co.x-430
 vert.co.z=min(terrain,key=lambda pair:abs(pair[0]-x))[1]-.08
m=bpy.data.materials.new('Farm lane');m.use_nodes=True;ground.data.materials.append(m)
nt=m.node_tree;new=nt.nodes.new;link=nt.links.new
b=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED');b.inputs["Roughness"].default_value=.94
t=new('ShaderNodeTexCoord');n=new('ShaderNodeTexNoise');n.inputs[2].default_value=2.8;n.inputs[3].default_value=5
link(t.outputs['Object'],n.inputs[0]);r=new('ShaderNodeValToRGB');link(n.outputs[0],r.inputs[0])
r.color_ramp.elements[0].color=(.03,.023,.017,1);r.color_ramp.elements[1].color=(.245,.206,.161,1)
r.color_ramp.elements[0].position=.26;r.color_ramp.elements[1].position=.79
link(r.outputs[0],b.inputs['Base Color'])
cameras=[((-416,-303,50.8),(-427,-211,39),41),((-369,-351,122),(-435,-194,36),35),((-422,-232,41.2),(-412,-205,40),38),((-423,-255,39.8),(-450,-220,38.1),45)]
def aim(i):
 pos,tar,lens=cameras[i];cam.location=pos;cam.data.lens=lens;cam.rotation_euler=(V(tar)-V(pos)).to_track_quat('-Z','Y').to_euler()
cols=[];stats={}
for j,title in enumerate(['A   •   Early summer','B   •   Planted rows','C   •   Late harvest']):
 col=bpy.data.collections.new(title);sc.collection.children.link(col);cols.append(col)
 stats[title]={k:field(k,j,col) for k in ['Corn','Wheat']}
print(stats,flush=True);json.dump(stats,open('counts.json','w'),indent=2)
def show(i):
 for j,c in enumerate(cols):c.hide_viewport=c.hide_render=i!=j
show(1);aim(0)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   s=area.spaces.active;s.clip_end=3500;s.region_3d.view_perspective='CAMERA';s.overlay.show_overlays=False;s.shading.type='MATERIAL'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('West Crossing.blend'))
for i in (1,0,2):
 show(i)
 for view in (0,1,2,3):
  aim(view);sc.render.filepath=os.path.abspath("ABC"[i]+str(view)+'.png')
  bpy.ops.render.render(write_still=True)
