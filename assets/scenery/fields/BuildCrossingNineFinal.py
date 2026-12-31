import bpy,os,math,random,json,base64,struct,sys
import numpy as np
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt
from math import sin,cos,pi
project=Path(__file__).resolve().parent
root=project/'studies'
os.chdir(root)
selection=json.load(open('CrossingNineOriginal.json'))['fields']
sc=bpy.context.scene
assert Path(bpy.data.filepath).name=='West Crossing - Closed Edges.blend'
mats={k:bpy.data.objects['E  /  '+k[0]+'  /  '+k[1]].data.materials[0] for k in [(n,p) for n in ('Corn','Wheat') for p in ('Canopy','Leaves')]}
for o in list(bpy.data.objects):
 if o.type in ['MESH','CAMERA']:bpy.data.objects.remove(o,do_unlink=True)
sc.name='Style D - Crossing Nine'
up=V((0,0,1))
out={}
def build(idx,model):
 random.seed(698+idx)
 U=random.uniform
 name=model['name']
 corn='Corn' in name
 crop='Corn' if corn else 'Wheat'
 code='CrossingNine%02d'%idx
 title=code+' '+model['parent']+' - '+name
 col=bpy.data.collections.new(title);sc.collection.children.link(col)
 h=10.7 if corn else 4.6
 size=32 if corn else 88
 main=next(p for p in model['parts'] if p[0]=='Canopy')
 stalk=next(p for p in model['parts'] if p[0]=='Stalks')
 cx,_,cz=main[3][:3]
 g=np.array(json.load(open('CrossingNineShape%d.json'%idx))['g'])/100.
 nz,nx=g.shape
 for z,x in zip(*np.where(g<-150)):
  d,xx=np.where(g>-150)
  k=np.argmin((d-z)**2+(xx-x)**2)
  g[z,x]=g[d[k],xx[k]]
 def level(x,y):
  a=max(0,min(nx-1.0001,(nx-1)/2-x/8))
  b=max(0,min(nz-1.0001,(nz-1)/2+y/8))
  i,j=int(a),int(b)
  return ((1-a+i)*g[j,i]+(a-i)*g[j,i+1])*(1-b+j)+((1-a+i)*g[j+1,i]+(a-i)*g[j+1,i+1])*(b-j)
 def nearEdge(pt):
  z=pt.y+cz
  if abs(z)<148 or (idx in (1,4) and cx-pt.x>-7140) or (idx in (7,8) and cx-pt.x<-9820):return True
  return abs(z-stalk[3][2])<stalk[2][2]/2+25
 path,rays=json.load(open('CrossingNineRim%d.json'%idx))
 points=[];hems=[]
 for k,(x,z) in enumerate(path):
  r=np.array(rays[k]+[rays[(k+1)%len(path)][0]])/100.
  assert np.min(r)>-150
  # Follow the revised perimeter, inserting extra samples where the grade changes.
  def segment(a,b):
   delta=r[a:b+1]-np.linspace(r[a],r[b],b-a+1)
   split=a+int(np.argmax(abs(delta)))
   if max(abs(delta))>.32 and a<split<b:
    segment(a,split);segment(split,b)
   else:
    x1,z1=path[(k+1)%len(path)]
    points.append(V((-(x+(x1-x)*a/8),z+(z1-z)*a/8,r[a])))
    hems.append(.53-min(delta))
  segment(0,8)
 n=len(points)
 def area(ps):return sum(p.x*q.y-p.y*q.x for p,q in zip(ps,ps[1:]+ps[:1]))/2
 projected=area(points)
 assert projected>0
 sides={}
 for i,v0 in enumerate(points):
  diff=points[(i+1)%n]-points[i-1];sides[i]=V((-diff.y,diff.x,0)).normalized()
 def triangulate(pts):
  xy=[v.xy.copy() for v in pts]
  verts,ed,tri,orig,_,_=delaunay_2d_cdt(xy,[],[list(range(n))],1,.0001)
  assert len(verts)==len(xy),(len(verts),len(xy))
  return [tuple(orig[t][0] for t in face) for face in tri]
 def bvh(pts,fs):return BVHTree.FromPolygons(pts,fs,all_triangles=True)
 def sample(m,x,y):
  v=m.ray_cast((x,y,160),(0,0,-1))[0]
  return v.z if v is not None else None
 coarse=bvh(points,triangulate(points))
 inside=[]
 for j in range(nz):
  for i in range(nx):
   x,y=((nx-1)/2-i)*8,(j-(nz-1)/2)*8
   if sample(coarse,x,y) is None:continue
   inside.append(V((x,y,g[j,i])))
   if i%4==1 and j%4==1:
    if min((p.x-x)**2+(p.y-y)**2 for p in points[:n])>9:points.append(inside[-1])
 for k in range(6):
  faces=triangulate(points)
  surface=bvh(points,faces)
  add=[]
  for pt in inside:
   raw=sample(surface,pt.x,pt.y)
   if raw is not None and abs(raw-pt.z)>(.63 if corn else .36):
    add.append((abs(raw-pt.z),pt))
  if not add:break
  for _,pt in sorted(add,key=lambda x:-x[0])[:min(120,max(4,len(add)//3))]:
   if min((p.x-pt.x)**2+(p.y-pt.y)**2 for p in points)>1:points.append(pt)
 faces=triangulate(points)
 Vt=[];uv=[];F=list(faces);P=[];Q=[];T=[]
 def wave(x,y):
  if not corn:return .045*sin(x*.17+y*.021)+.029*sin(.097*y-.13*x)+.018*cos(.34*y+.07*x)
  return .035*sin(.088*x+.04*y)+.029*sin(.056*y-.12*x)+.093*cos(x*pi/16+y*.006)+.018*sin(x*.49+y*.25)
 for i,pt in enumerate(points):
  x,y,z=pt
  frac=(.325 if corn else .374) if i<n else (.729 if corn else .725)
  Vt.append(pt+up*h*1.2*(frac+wave(x,y)))
  uv.append(((x+.45*sin(y*.047))/size,y/(size*.94)))
 top=bvh(Vt,faces)
 clearance=[sample(top,p.x,p.y)-p.z for p in inside if sample(top,p.x,p.y)!=None]
 assert min(clearance)>.25,(title,min(clearance))
 rimArea=sum(area([Vt[i] for i in f]) for f in faces)
 assert abs(projected-rimArea)<.1
 def card(p,q,a,b,ust,uen,v0=0,v1=1):
  if v1<=1:v0=.002+v0*.495;v1=.002+v1*.495
  else:v0=.503;v1=.998
  j=len(P);P.extend((p,q,b,a));T.extend([(ust,v0),(uen,v0),(uen,v1),(ust,v1)]);Q.append([j,j+1,j+2,j+3])
 planted=0
 v=points
 for i in range(n):
  j=(i+1)%n
  # Continuous side wall meets the canopy and extends under the terrain.
  k=len(Vt)
  start,end=V((uv[i][0],uv[i][1])),V((uv[j][0],uv[j][1]))
  along=end-start
  side=V((along.y,-along.x)).normalized()
  for t in [i,j]:
   low=v[t]-up*max(hems[t-1],hems[t])
   Vt.append(low);uv.append(tuple(V(uv[t])+side*((Vt[t]-low).length/size)))
  F.append((k,k+1,j,i))
  d=v[j]-v[i];L=d.length
  near=nearEdge(v[i]) or nearEdge(v[j])
  anchor=near
  for layer in range(3 if near else 2):
   height=U(.92,1.05)
   def ends(t):
    f=[.008,.062,.719 if corn else .15][layer]
    tip=[-.027+.014*sin(t*19.237),-.103+.024*cos(t),.72 if corn else .34+.26*sin(t*.87)][layer]
    bottom=v[t]+sides[t]*h*f-up*(max(hems[t-1],hems[t])+.22)
    end=v[t]+sides[t]*h*tip+up*(1.2*(h*height+U(-.065,.065)*h+(.36*layer-.18 if not corn else 0)))
    return bottom,end
   p,a=ends(i);q,b=ends(j)
   u=U(0,1)
   rep=U(3.6,4.35) if corn else U(3.3,3.8)
   card(p-d*.038,q+d*.038,a-d*.046,b+d*.046,u,u+L/(h*rep))
  if not near or L<2:continue
  before=len(P)
  if corn:
   # Leaf tips crossing the inner edge conceal the top seam at high angles.
   r=v[i]+sides[i]*4.4
   s=v[j]+sides[j]*4.4
   card(r+up*2.35,s+up*2.35,r+up*9.55+sides[i]*6.2,s+up*9.43+sides[j]*6.1,u,u+L/39,.39,1)
  else:
   # Low interrupted sprays on the track and lane sides.
   for off in (.23,.78):
    f=v[i]+d*off
    cross=sides[i].lerp(sides[j],off)
    tangent=d.normalized()
    root=f+cross*(.03+.39*cos(f.y*1.31+f.x*.33))-up*.16
    w=1.3+.37*cos(f.x+f.y*.417)
    tip=root+up*(2.7+.48*cos(f.y*.68+f.x*.42))+tangent*.39-cross*.52
    var=(i+int(off*10))%8
    card(root-tangent*w*.66,root+tangent*w*.66,tip-tangent*w,tip+tangent*w,(256*var+1)/2048,(256*var+255)/2048,1,2)
  N=max(1,round(L/((3.88 if anchor else 6.1) if corn else (2.37 if anchor else 4.10))))
  for z in range(N):
   planted+=1
   t=(z+U(.15,.85))/N
   inner=sides[i].lerp(sides[j],t).normalized();u=V((inner.y,-inner.x,0))
   p=v[i]+d*t+inner*(U(.04,.145) if corn else U(-.086,.179))*h-up*.20
   p.z=v[i].z+d.z*t-(.58 if corn else .26)
   height=U(.81,1.12)*h
   if corn:
    lean=u*U(-.54,.54)+inner*U(-.56,.26)
    a=p+up*height+lean
    rot=U(-.6,.6)
    for side in (0,1):
     angle=rot+side*pi/2
     b=(cos(angle)*u+sin(angle)*inner)*height*U(.230,.302)
     var=random.randrange(5) if side==0 else 5
     end=a if side==0 else p.lerp(a,.85)
     card(p-b,p+b,end-b,end+b,(288*var+1)/2048,(288*var+287)/2048,1,2)
    # Each leaf has a narrow base, a wide bent shoulder and a tapered tip.
    for side in (0,1):
     angle=rot+U(.57,1.32)+pi*side
     axis=cos(angle)*u+sin(angle)*inner
     transverse=up.cross(axis)
     frac=U(.27,.45) if side==0 else U(.47,.69)
     base=p.lerp(a,frac)
     mid=base+axis*height*U(.116,.192)+up*height*U(.079,.129)
     tip=mid+axis*height*U(.101,.184)-up*height*U(.034,.124)+transverse*U(-.62,.62)
     w=(transverse+up*U(-.42,.42))*height*U(.022,.034)
     k=len(P);P.extend([base-w*.29,base+w*.29,mid+w,mid-w,tip])
     T.extend([(.899,.56),(.944,.56),(.989,.805),(.859,.805),(.922,.987)])
     Q.extend([(k,k+1,k+2,k+3),(k+3,k+2,k+4)])
   else:
    angle=U(-.85,.74)
    height=h*(U(.854,1.156)+.078*sin(.34*p.x+.2*p.y))
    wind=V((.27+.16*sin(p.y*.19),-.14+.18*cos(.32*p.x),0))
    for side in (0,1):
     ang=angle+pi*.5*side
     axis=cos(ang)*u+sin(ang)*inner;w=U(.216,.295)*height
     root=p+axis*U(-.19,.19)
     mid=root+up*height*.55+axis*U(-.12,.12)-inner*.046+wind*.31
     tip=mid+up*height*U(.412,.554)+u*U(-.30,.34)-inner*U(-.22,.34)+wind*.69
     var=random.randrange(8)
     l=(256*var+1)/2048;r=(256*var+255)/2048
     k=len(P)
     if side:
      card(root-axis*w*.85,root+axis*w*.85,tip-axis*w*1.19,tip+axis*w*1.19,l,r,1,2)
      continue
     for pt,radius,y in [(root,w*.7,.503),(mid,w,.766),(tip,w*1.23,.998)]:
      P.extend((pt-axis*radius,pt+axis*radius));T.extend(((l,y),(r,y)))
     Q.extend([(k,k+1,k+3,k+2),(k+2,k+3,k+5,k+4)])
  for pt in P[before:]:
   rel=pt-v[i];t=max(0,min(1,rel.dot(d)/d.length_squared))
   grade=v[i].z+t*d.z
   pt.z+=max(0,pt.z-grade)*.2
 # Broken skyline, anchored to the actual triangulated canopy.
 for pt in inside:
  if U(0,1)>.041:continue
  x,y=pt.x,pt.y
  orient=U(-.65,.65)
  r=V((cos(orient),sin(orient),0))*U(3.8,6.2)
  zs=[sample(top,x+r.x*k,y+r.y*k) for k in [-1,0,1]]
  if None in zs:continue
  p=V((x,y,min(zs)-.32*h))
  q=V((x-.082*h,y,zs[1]+h*U(.21,.36)))
  u=U(0,1)
  card(p-r,p+r,q-r,q+r,u,u+2*r.length/(h*(4.1 if corn else 3.55)),.29 if corn else .24,1)
 if idx in (2,9):
  # Round off the exposed banks in the field interior. Keep the perimeter and leaves unchanged.
  high=np.array([(p.x,p.y,p.z) for p in inside])
  for k in range(n,len(points)):
   pt=points[k]
   if not 112<pt.x<272:continue
   dist=np.hypot(high[:,0]-pt.x,high[:,1]-pt.y)
   envelope=np.max(high[:,2]-.35*np.maximum(0,dist-11))
   Vt[k].z+=max(0,envelope-pt.z-.25)
  top=bvh(Vt,faces)
  clearance=[sample(top,p.x,p.y)-p.z for p in inside if sample(top,p.x,p.y)!=None]
  assert min(clearance)>.25
 print(title,'rim',n,'terrain checks',len(inside),'lowest',round(min(clearance),3),'plants',planted,flush=True)
 for part,points,polys,tex in [('Canopy',Vt,F,uv),('Stalks',P,Q,T)]:
  key=code+part+("Bank" if idx in (2,9) and part=="Canopy" else "")
  mat=mats[crop,'Canopy' if part=='Canopy' else 'Leaves']
  me=bpy.data.meshes.new(key)
  me.from_pydata(points,[],polys);me.update()
  me.uv_layers.new(name='Field UV').data.foreach_set('uv',[t for face in polys for ix in face for t in tex[ix]])
  me.materials.append(mat)
  assert not me.validate()
  obj=bpy.data.objects.new(title+' '+part,me)
  col.objects.link(obj);obj.location=(-cx,cz,0)
  me.calc_loop_triangles()
  assert len(me.loop_triangles)<20000,(key,len(me.loop_triangles))
  obj['Triangles']=len(me.loop_triangles);obj['Source footprint']=main[1]
  pos=np.array([[-v.co.x,v.co.z,v.co.y] for v in me.vertices])
  center=(pos.min(0)+pos.max(0))/2
  raw=bytearray()
  for x,y,z in pos-center:raw.extend(struct.pack('<fff',x,y,z))
  uvdata=me.uv_layers.active.data
  for t in me.loop_triangles:
   assert t.area>1.e-8,(key,t.index,t.area)
   for k in t.loops:
    u,vv=uvdata[k].uv
    raw.extend(struct.pack('<Hff',me.loops[k].vertex_index,u,1-vv))
  out[key]=dict(idx=idx,part=part,crop=crop,n=len(pos),t=len(me.loop_triangles),xyz=(center+np.array([cx,0,cz])).tolist(),size=np.ptp(pos,axis=0).tolist(),area=projected,coverage=len(inside),clearance=min(clearance),rim=n,source=main[1] if part=="Canopy" else stalk[1])
  print(key,len(me.loop_triangles),flush=True)
  (project/'studies'/(key+'.pack')).write_text(base64.b64encode(raw).decode())
for idx,item in enumerate(selection,1):build(idx,item)
assert len(out)==18
(root/'CrossingNineFinalSpecs.json').write_text(json.dumps(out,indent=1))
print('Triangles',sum(t['t'] for t in out.values()),flush=True)
bpy.ops.object.camera_add(location=(8466,0,3400))
cam=bpy.context.object
cam.data.type='ORTHO';cam.data.ortho_scale=3230;cam.data.clip_end=6500
cam.name='Field outlines';sc.camera=cam
sc.render.resolution_x=1600;sc.render.resolution_y=1040;sc.cycles.samples=3
for screen in bpy.data.screens:
 for a in screen.areas:
  if a.type=='VIEW_3D':
   view=a.spaces.active;view.camera=cam;view.clip_end=7000;view.region_3d.view_location=V((8466,0,0));view.region_3d.view_distance=2000;view.region_3d.view_perspective='CAMERA'
sc.render.filepath='//'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(project/'Style D - Crossing Nine Final.blend'))
sc.render.filepath=str(root/'CrossingNineFront.png')
bpy.ops.render.render(write_still=True)
