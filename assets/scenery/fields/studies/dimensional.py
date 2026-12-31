from pathlib import Path
from mathutils.geometry import delaunay_2d_cdt

src = Path(__file__).with_name("fields.py").read_text(encoding="utf8")
head = src[: src.index("  count=[2,4,4]")]
head = head.replace("title='ABC'[style]", "title='D'").replace(
    "  t=new('ShaderNodeTexImage')",
    "  file=('D_'+prefix+'_'+key+'.png') if 'Edge' in prefix else file.replace('D_','B_')\n  t=new('ShaderNodeTexImage')",
)
head = head.replace(
    " def card(",
    """ # Preserve the curved outlines, a full inner ring and a sparser terrain grid.
 ring=set(k for face in F if any(j in sides for j in face) for k in face)-set(loop)
 ids=loop+sorted(ring)+[j for j in range(len(v)) if j not in sides and j not in ring and (j*71)%149<22]
 pts2=[Vt[k].xy for k in ids]
 verts,ed,tri,orig,_,_=delaunay_2d_cdt(pts2,[],[list(range(len(loop)))],1,.0001)
 assert len(verts)==len(pts2)
 F=[tuple(ids[orig[t][0]] for t in face) for face in tri]
 assert len(F)==2*len(ids)-len(loop)-2
 planted=0
 def card(""",
)
head = head.replace(
    "  j=len(P);P.extend",
    "  if v1<=1:v0=.002+v0*.495;v1=.002+v1*.495\n  else:v0=.503;v1=.998\n  j=len(P);P.extend",
)
head = head.replace("h*.49", "h*.41").replace("h*.355", "h*.36")
exec(
    head
    + """
  # Track frontage and the two sides that meet the farm lane
  lane=(v[i].x < -345 if corn else v[i].x>345)
  near=v[i].y<-178 or (lane and v[i].y<138)
  anchor=v[i].y<-195 or (lane and v[i].y<63)
  for layer in range(3 if near else 2):
   dist=([.184,.337,.66] if near else [.14,.47])[layer]*h
   p=v[i]+sides[i]*dist;q=v[j]+sides[j]*dist
   a=p+up*h*U(.85,1.065)+sides[i]*h*U(-.09,.09)
   b=q+up*h*U(.86,1.067)+sides[j]*h*U(-.09,.09)
   u=U(0,1)
   card(p-d*.035-up*.46,q+d*.035-up*.46,a-d*.04,b+d*.04,u,u+L/(h*U(3.6,4.35)))
  if not near:continue
  N=max(1,round(L/((3.88 if anchor else 5.55) if corn else (2.37 if anchor else 3.22))))
  for z in range(N):
   planted+=1
   t=(z+U(.15,.85))/N
   inner=sides[i].lerp(sides[j],t).normalized();u=V((inner.y,-inner.x,0))
   p=v[i]+d*t+inner*U(.04,.145)*h-up*.20
   height=U(.81,1.12)*h
   if corn:
    lean=u*U(-.54,.54)+inner*U(-.56,.26)
    a=p+up*height+lean
    rot=U(-.6,.6)
    for side in (0,1):
     angle=rot+side*pi/2
     b=(cos(angle)*u+sin(angle)*inner)*height*U(.246,.324)
     var=random.randrange(5) if side==0 else 5
     card(p-b,p+b,a-b,a+b,(288*var+1)/2048,(288*var+287)/2048,1,2)
    # Each leaf has a narrow base, a wide bent shoulder and a tapered tip.
    for side in (0,1):
     angle=rot+U(.57,1.32)+pi*side
     axis=cos(angle)*u+sin(angle)*inner
     transverse=up.cross(axis)
     frac=U(.27,.45) if side==0 else U(.47,.69)
     base=p.lerp(a,frac)
     mid=base+axis*height*U(.116,.192)+up*height*U(.091,.159)
     tip=mid+axis*height*U(.101,.184)-up*height*U(.046,.179)+transverse*U(-.62,.62)
     w=(transverse+up*U(-.42,.42))*height*U(.028,.043)
     k=len(P);P.extend([base-w*.29,base+w*.29,mid+w,mid-w,tip])
     T.extend([(.899,.56),(.944,.56),(.989,.805),(.859,.805),(.922,.987)])
     Q.extend([(k,k+1,k+2,k+3),(k+3,k+2,k+4)])
   else:
    angle=U(-.77,.77)
    for side in (0,1):
     ang=angle+pi*.5*side
     axis=cos(ang)*u+sin(ang)*inner;w=U(.20,.31)*height
     root=p+axis*U(-.19,.19)
     mid=root+up*height*.55+axis*U(-.17,.12)-inner*.18
     tip=mid+up*height*U(.38,.63)+u*U(-.13,.65)-inner*U(-.2,.47)
     var=random.randrange(8)
     l=(256*var+1)/2048;r=(256*var+255)/2048
     k=len(P)
     if side:
      card(root-axis*w*.85,root+axis*w*.85,tip-axis*w*1.19,tip+axis*w*1.19,l,r,1,2)
      continue
     for pt,radius,y in [(root,w*.7,.503),(mid,w,.766),(tip,w*1.23,.998)]:
      P.extend((pt-axis*radius,pt+axis*radius));T.extend(((l,y),(r,y)))
     Q.extend([(k,k+1,k+3,k+2),(k+2,k+3,k+5,k+4)])
 # Interior crowns retain a broken skyline.
 for k,pt in enumerate(v):
  if k in sides:continue
  if U(0,1)>(.66 if pt.y<-157 else .25):continue
  orient=U(-.65,.65)
  r=V((cos(orient),sin(orient),0))*U(6.9,10.1)
  p=Vt[k]+V((U(-1.3,1.3),U(-2,2),-.44*h))
  q=p+up*h*U(.55,.73)+V((-.082*h,0,0))
  u=U(0,1)
  card(p-r,p+r,q-r,q+r,u,u+2*r.length/(h*4.1),.29,1)
 used=sorted(set(i for face in F for i in face));ids={k:i for i,k in enumerate(used)}
 F=[tuple(ids[i] for i in face) for face in F]
 Vt=[Vt[i] for i in used];uv=[uv[i] for i in used]
 a=make(title+'Canopy',col,Vt,F,uv,top,offset)
 b=make(title+'Leaves',col,P,Q,T,edge,offset)
 return [a,b,a+b,planted]
"""
)
exec(src[src.index("# Stand-in ground") : src.index("cols=[]")])
col = bpy.data.collections.new("D   •   Dimensional rows")
sc.collection.children.link(col)
stats = {k: field(k, 1, col) for k in ["Corn", "Wheat"]}
print(stats, flush=True)
json.dump(stats, open("Dcounts.json", "w"))
for ob in col.objects:
    assert not ob.data.validate()
assert len(col.objects) == 4
aim(2)
exec(src[src.index("for screen in") : src.index("bpy.ops.wm.save_as_mainfile")])
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("Dimensional Rows.blend"))
for view in [2, 3, 0, 1]:
    aim(view)
    sc.render.filepath = os.path.abspath("D" + str(view) + ".png")
    bpy.ops.render.render(write_still=True)
