-- Rail Drive 765 detail meshes. All stations are in studs from the locomotive origin.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and e:GetAttribute("RailDrive") and not game:GetService("RunService"):IsRunning())
local V=Vector3.new local offset=V(-600,0,-23.34495)
local function scan(p,m)
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local vs,known,links,groups={},{},{},{}
 for _,id in m:GetVertices() do
  local u=m:GetPosition(id)
  local k=known[u] or id
  known[u]=k
  vs[id]=cf*(u*sc)
  links[id]=k
 end
 local function root(i) while links[i]~=i do i=links[i] end return i end
 local faces=m:GetFaces()
 for _,f in faces do local v=m:GetFaceVertices(f) local a=root(v[1]) links[root(v[2])]=a links[root(v[3])]=a end
 local list={}
 for _,f in faces do
  local vv=m:GetFaceVertices(f)
  local a=root(vv[1]) local g=groups[a]
  if not g then g={lo=vs[a],hi=vs[a],faces={},verts={}} groups[a]=g table.insert(list,g) end
  table.insert(g.faces,f)
  for _,id in vv do local u=vs[id] g.lo=g.lo:Min(u) g.hi=g.hi:Max(u) g.verts[id]=true end
 end
 return list,vs
end


local function revise(n)
 local p=e["NKP_"..n]
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local groups=scan(p,m)
 if n=="RightLines" then
  assert(#groups==186 and p.MeshId=="rbxassetid://126987581703182&version=1")
  local black=m:AddUV(Vector2.new(.069,.334))
  for _,i in {23,24,49,51,100} do
   local g=groups[i]
   assert(((g.hi+g.lo)*.5-V(-26.212,11,6.422)).Magnitude<.3)
   for _,f in g.faces do m:SetFaceUVs(f,{black,black,black}) end
  end
 else
  assert(#groups==57 and p.MeshId=="rbxassetid://116629138845345")
  for _,i in {10,11,12,13,52,54} do
   local g=groups[i]
   assert(math.abs((g.hi+g.lo).X*.5+28.061)<.003)
   for _,f in g.faces do m:RemoveFace(f) end
  end
 end
 m:RemoveUnused()
 assert((p.MeshSize-m:GetSize()).Magnitude<.001)
 return m,p.CFrame,p.Size
end
local function details(name)
 local m=assert(A:CreateEditableMesh())
 local colors={}
 local iron,pipe,edge,steel,dark,red="24262a","171a1e","393c41","666763","0e1114","922f24"
 local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
 local function P(x,y,z) return V(-x,y,z) end
 local function vertex(p) return m:AddVertex(p*.28) end
 local white=m:AddUV(Vector2.new(.989,.989))
 local function face(a,b,c,tint,n1,n2,n3)
  local f=m:AddTriangle(a,b,c)
  local k=colors[tint] or m:AddColor(Color3.fromHex(tint),1)
  colors[tint]=k
  m:SetFaceColors(f,{k,k,k})
  if not n1 then
   local n=(m:GetPosition(b)-m:GetPosition(a)):Cross(m:GetPosition(c)-m:GetPosition(a)).Unit
   n1=m:AddNormal(n) n2=n1 n3=n1
  end
  m:SetFaceNormals(f,{n1,n2,n3})
  m:SetFaceUVs(f,{white,white,white})
  return f
 end
 local function quad(a,b,c,d,col)
  face(a,b,c,col) face(c,d,a,col)
 end
 local function block(p,s,col,rotation)
  local cf=CFrame.new(p)*(rotation or CFrame.identity)
  local pts={}
  for _,z in {-1,1} do for _,xy in {{-1,-1},{1,-1},{1,1},{-1,1}} do
   table.insert(pts,vertex(cf*(V(xy[1],xy[2],z)*s*.5)))
  end end
  quad(pts[4],pts[3],pts[2],pts[1],col)
  quad(pts[5],pts[6],pts[7],pts[8],col)
  for i=1,4 do local j=i%4+1 quad(pts[i],pts[j],pts[j+4],pts[i+4],col) end
 end
 local function sweep(pts,r,col,n,open)
  local axis,prev,pn
  for i,p in pts do
   local d=(pts[math.min(i+1,#pts)]-pts[math.max(i-1,1)]).Unit
   if i>1 and i<#pts then d=((p-pts[i-1]).Unit+(pts[i+1]-p).Unit).Unit end
   axis=axis or (if math.abs(d.Y)>.9 then X else Y)
   axis=(axis-d*d:Dot(axis)).Unit
   local second=d:Cross(axis)
   local ring,ns={},{}
   for k=1,n do
    local angle=2*math.pi*k/n
    local normal=axis*math.cos(angle)+second*math.sin(angle)
    ring[k]=vertex(p+normal*r)
    ns[k]=m:AddNormal(normal)
   end
   if prev then
    for k=1,n do
     local j=k%n+1
     if n<=6 then quad(prev[k],prev[j],ring[j],ring[k],col) else
      face(prev[k],prev[j],ring[j],col,pn[k],pn[j],ns[j])
      face(ring[j],ring[k],prev[k],col,ns[j],ns[k],pn[k])
     end
    end
   end
   if not open then
    for k=2,n-1 do
     if i==1 then face(ring[1],ring[k+1],ring[k],col)
     elseif i==#pts then face(ring[1],ring[k],ring[k+1],col) end
    end
   end
   prev,pn=ring,ns
  end
 end
 local function rod(p,d,len,r,col,n)
  sweep({p-d.Unit*(len*.5),p+d.Unit*(len*.5)},r,col,n or 12)
 end
 local function run(r,col,bend,points,n)
  local path={points[1]}
  for i=2,#points-1 do
   local a,b,c=points[i-1],points[i],points[i+1]
   local l=math.min(bend,(b-a).Magnitude*.45,(c-b).Magnitude*.45)
   local start=b+(a-b).Unit*l
   local finish=b+(c-b).Unit*l
   for j=0,4 do local t=j/4 table.insert(path,start:Lerp(b,t):Lerp(b:Lerp(finish,t),t)) end
  end
  table.insert(path,points[#points])
  sweep(path,r,col,n or 10)
 end

 local function hoop(c,u,v,r,wire,col,count)
  local path={}
  for i=0,count do local a=2*math.pi*i/count table.insert(path,c+(u*math.cos(a)+v*math.sin(a))*r) end
  sweep(path,wire,col,8,true)
 end
 if name=="Plates" then
  local function cast(s,height,w,h,style,cy,tw,th)
   local diamond=style=="Lima"
   local center=P(28.061,height,s*math.sqrt(5.198^2-(height-15.787)^2))
   local normal=V(0,height-15.787,center.Z).Unit
   local right=X*s
   local up=normal:Cross(right)
   local function at(x,y,z) return center+right*x+up*y+normal*z end
   local rim=if diamond then "c28e46" elseif style=="Trust" then "696964" else "544c3c"
   local function section(inset,d)
    local a,b=w/2-inset,h/2-inset
    local points={}
    local function pt(x,y) table.insert(points,vertex(at(x,y,d))) end
    if diamond then
     local poly={Vector2.new(a,0),Vector2.new(0,b),Vector2.new(-a,0),Vector2.new(0,-b)}
     for i,q in poly do
      local l=q:Lerp(poly[(i+2)%4+1],.058)
      local r=q:Lerp(poly[i%4+1],.058)
      for j=0,5 do local t=j/5 local v=l:Lerp(q,t):Lerp(q:Lerp(r,t),t) pt(v.X,v.Y) end
     end
    else
     local rad=.062-inset*.7
     for j=0,3 do
      for k=0,6 do
       local r=(j+k/6)*math.pi*.5
       pt((if j==0 or j==3 then 1 else -1)*(a-rad)+math.cos(r)*rad,(if j<2 then 1 else -1)*(b-rad)+math.sin(r)*rad)
      end
     end
    end
    return points
   end
   local function connect(prev,cur,color)
    for i=1,#cur do local j=i%#cur+1 quad(prev[i],prev[j],cur[j],cur[i],color) end
   end
   local back=section(0,-.052)
   local lip=section(0,.056)
   local line=section(.009,.068)
   local inside=section(if diamond then .035 else .017,.068)
   local field=section(if diamond then .04 else .021,.055)
   connect(back,lip,"18181a")
   connect(lip,line,if diamond then "876337" else "393738")
   connect(line,inside,rim)
   connect(inside,field,if diamond then "704724" else "141416")
   local function uv(id)
    local q=m:GetPosition(id)/.28-center
    return m:AddUV(Vector2.new(512+q:Dot(right)*tw/w,cy-q:Dot(up)*th/h)/1024)
   end
   local mid=vertex(at(0,0,.055))
   for i,a in field do
    local b=field[i%#field+1]
    local f=face(mid,a,b,"ffffff")
    m:SetFaceUVs(f,{uv(mid),uv(a),uv(b)})
   end
   for i=2,#back-1 do face(back[1],back[i+1],back[i],dark) end
   local function stud(x,y)
    local p=at(x,y,.065)
    rod(p,normal,.018,.041,"272526",14)
    rod(p+normal*.012,normal,.015,.037,if diamond then "a9885f" else "73716b",14)
    rod(p+normal*.029,normal,.032,.031,"78756c",6)
    rod(p+normal*.047,normal,.006,.024,"87847b",6)
   end
   if diamond then
    for _,sign in {-1,1} do stud(sign*(w/2-.099),0) stud(0,sign*(h/2-.069)) end
   else
    for _,sign in {-1,1} do stud(sign*(w/2-.073),0) end
   end
   if style=="Heater" then
    local c=at(0,h/2+.029,.062)
    rod(c,normal,.034,.068,iron,24)
    hoop(c+normal*.022,right,up,.056,.006,"927348",24)
    for i=-2,2 do

     rod(c+right*(i*.017)+normal*.024,up,(.066-.009*math.abs(i)),.0055,"be9858",6)
    end
   end
  end
  for _,side in {-1,1} do
   cast(side,15.746,2.024,1.102,"Lima",276,986,524)
   cast(side,16.512,1.866,.384,"Trust",656,955,192)
  end
  cast(1,14.875,1.929,.413,"Heater",887,955,224)
 else
  -- Keep the existing whistle port and working angle of the steam jet.
  local port=e["GUI Drive"].Whistle.Position-offset
  local axis=V(-290,129,0).Unit
  local vertical=V(129,290,0).Unit
  local out=-Z
  local function point(d,h,z) return port+axis*d+vertical*(h or 0)+out*(z or 0) end
  local function spoke(a) return vertical*math.cos(a)+out*math.sin(a) end
  local grey,cast,lip,oxide="534f48","343439","78756b","6d412c"
  local function cylinder(x,l,r,col,k) rod(point(x),axis,l,r,col,k or 28) end
  local function bolt(p,dir,r)
   rod(p,dir,r*.54,r*1.26,"302e2d")
   rod(p+dir*r*.54,dir,r*.76,r,lip,6)
   rod(p+dir*r*.978,dir,r*.16,r*.61,"464441",10)
  end
  -- Flanged saddle, packed shutoff spindle and scalloped handwheel.
  local base=P(42.928,21.094,-2.846)
  local function seat(z,len,r,col,k) rod(base+out*z,out,len,r,col,k or 24) end
  seat(-.476,.39,.248,cast)
  seat(-.395,.118,.401,iron)
  seat(-.33,.035,.375,grey)
  for i=0,5 do local a=i*math.pi/3+.31 bolt(base-out*.291+(X*math.cos(a)+Y*math.sin(a))*.316,out,.049) end
  seat(-.01,.614,.239,"3e4041")
  seat(.26,.088,.253,grey)
  seat(.344,.137,.177,"5c564b",6)
  seat(.427,.083,.134,lip,12)
  seat(.525,.212,.072,cast)
  local hub=base+out*.641
  seat(.645,.144,.11,iron,12)
  bolt(hub+out*.082,out,.06)
  local ring={}
  for k=0,72 do
   local a=k*math.pi/36
   local v=X*math.cos(a)+Y*math.sin(a)
   table.insert(ring,hub+v*(.309+.010*math.cos(18*a)))
   if k%12==0 and k<72 then sweep({hub+v*.062,hub+v*.18-out*.026,hub+v*.307},.026,cast,8) end
   if k%4==0 and k<72 then rod(hub+v*.315,out,.095,.030,"4f4e49",8) end
  end
  sweep(ring,.033,"37373a",8,true)
  -- Bell bowl casting, six internal chime partitions, and oxidized lip.
  local neck=point(-.32)
  rod((base+neck)/2,neck-base,(base-neck).Magnitude,.166,grey)
  cylinder(-.419,.255,.184,cast,12)
  cylinder(-.279,.169,.247,"49484a")
  cylinder(-.171,.126,.304,grey)
  cylinder(-.105,.091,.359,"444344")
  cylinder(-.055,.023,.363,lip)
  cylinder(-.032,.041,.34,"212125")
  cylinder(.178,.453,.066,iron,14)
  cylinder(.101,.082,.102,"4f4941",8)
  cylinder(1.293,1.370,.364,"303136",36)
  cylinder(1.967,.104,.389,iron,32)
  cylinder(2.023,.039,.341,"353438")
  cylinder(2.067,.081,.116,grey,8)
  local function skin(u,v,r,lo,hi,count,outer,inner)
   local prev
   for i=0,count do
    local a=lo+(hi-lo)*i/count
    local dir=spoke(a)
    local q={}
    for _,pair in {{u,r},{v,r},{v,r-.027},{u,r-.027}} do
     table.insert(q,vertex(point(pair[1])+dir*pair[2]))
    end
    if prev then
     for j=1,4 do
      local k=j%4+1
      quad(prev[j],q[j],q[k],prev[k],if j==1 then outer elseif j==3 then inner else grey)
     end
    else quad(q[1],q[2],q[3],q[4],grey) end
    prev=q
   end
   quad(prev[4],prev[3],prev[2],prev[1],grey)
  end
  for i=0,5 do
   local a=i*math.pi/3
   local start=.21+(i%3)*.056
   skin(start,.68,.367,a,a+math.pi/3,6,if i==1 or i==5 then "433a35" else "353538",oxide)
   local dir=spoke(a)
   local c=point((start+.61)/2)+dir*.191
   block(c,V(.611-start,.326,.023),"634332",CFrame.fromMatrix(Vector3.zero,axis,dir))
  end
  -- Long rolled side guards. The slot along the crown exposes the actuator.
  for _,side in {-1,1} do
   local lo,hi=if side==-1 then -2.49 else .96,if side==-1 then -.96 else 2.49
   skin(.034,2.165,.453,lo,hi,16,"282a2c",iron)
   for _,a in {lo,hi} do rod(point(1.1)+spoke(a)*.451,axis,2.123,.014,grey,8) end
   for _,u in {.128,1.251,2.013} do
    local dir=out*side
    rod(point(u,0,.39*side),dir,.153,.073,iron,10)
    bolt(point(u,0,.463*side),dir,.045)
   end
  end
  -- Clevis on the top lever, tension wire, clamp and return line.
  local function link(a,b,r,col) rod((a+b)*.5,b-a,(b-a).Magnitude,r,col,10) end
  local hinge=base+Y*.288
  rod(hinge,out,.431,.076,cast,12)
  for _,s in {-1,1} do
   link(base+out*.151*s,hinge+out*.151*s,.048,grey)
   bolt(hinge+out*.215*s,out*s,.057)
  end
  local eye=point(-.262,.411)
  link(hinge,eye,.047,cast)
  hoop(eye,X,Y,.065,.02,"686458",16)
  local guide=point(.386,.411)
  run(.015,"858277",.07,{eye,point(.029,.459),guide,point(1.91,.473),point(2.133,.476)},8)
  for _,u in {.327,.429,1.95} do
   rod(point(u,if u>1 then .461 else .385),out,.314,.038,"655e53",10)
   for _,s in {-1,1} do
    rod(point(u,if u>1 then .414 else .369,s*.121),vertical,if u>1 then .2 else .11,.032,grey,8)
    bolt(point(u,if u>1 then .51 else .428,s*.121),vertical,.024)
   end
  end
  local endPoint=P(48.656,22.123,-3.562)
  link(point(2.133,.476),endPoint,.012,"77756c")
  rod(endPoint,Y,.129,.05,iron,10)
  rod(endPoint+Z*.259,Z,.58,.038,iron,10)
  rod(endPoint+Z*.158,Z,.059,.076,cast,12)
  -- Rear bridge and turned outer lip between the two guard halves.
  skin(1.976,2.162,.453,-.96,.96,20,"27292c",iron)
  skin(2.12,2.172,.463,-2.49,2.49,42,"39383a",iron)
  cylinder(2.058,.088,.429,"2c2a29",36)
  cylinder(2.111,.062,.098,steel,6)
  -- Use the fine-grain steel portion of the cab map on the weathered whistle castings.
  local cache={}
  for _,f in m:GetFaces() do
   local uv={}
   for i,id in m:GetFaceVertices(f) do
    local d=m:GetPosition(id)/.28-port
    local u=Vector2.new(226+d:Dot(axis)*141+d.Z*48,447-d:Dot(vertical)*125+d.Z*38)/1024
    cache[id]=cache[id] or m:AddUV(u)
    uv[i]=cache[id]
   end
   m:SetFaceUVs(f,uv)
  end
 end
 m:RemoveUnused()
 local mid=m:GetCenter()
 for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 return m,CFrame.new(mid/.28+offset),m:GetSize()/.28
end
local result={}
for _,n in {"Boiler","RightLines","Plates","Nathan"} do
 local p=e:FindFirstChild("NKP_"..n)
 local build=if n=="Plates" or n=="Nathan" then details else revise
 local m,cf,size=build(n)
 assert(#m:GetFaces()<16000 and m:GetCenter().Magnitude<.001,n)
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=if p then p.CollisionFidelity else Enum.CollisionFidelity.Box})
 result[n]={part=part,mesh=m,cf=cf,size=size,old=p and p.MeshId}
end
return result
