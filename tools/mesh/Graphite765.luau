-- Studio Edit only. Build replacement assets for Rail Drive 765 without changing the template.
local A=game:GetService("AssetService")
assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=game.ServerStorage.RailroadStock["765"]
assert(e:GetAttribute("RailDrive") and e:GetAttribute("StockId")=="stock-765")
local V=Vector3.new local offset=V(-600,0,-23.34495)
local function scan(p,m)
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local vs,known,links,groups={},{},{},{}
 for j,id in m:GetVertices() do
  if j%2048==0 then task.wait() end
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
 for j,f in faces do
  if j%2048==0 then task.wait() end
  local vv=m:GetFaceVertices(f)
  local a=root(vv[1]) local g=groups[a]
  if not g then g={lo=vs[a],hi=vs[a],faces={},verts={}} groups[a]=g table.insert(list,g) end
  table.insert(g.faces,f)
  for _,id in vv do local u=vs[id] g.lo=g.lo:Min(u) g.hi=g.hi:Max(u) g.verts[id]=true end
 end
 return list,vs
end


local items={}
local function stage(n,m,p)
 assert(not items[n],"duplicate item "..n)
 assert(#m:GetFaces()<=20000,n.." is over the mesh limit")
 m:RemoveUnused()
 local mid=m:GetCenter()
 local scale=if p then p.Size/p.MeshSize else V(1,1,1)/.28
 local size=m:GetSize()*scale
 local cf=if p then p.CFrame*CFrame.new(mid*scale) else CFrame.new(offset+mid*scale)
 if mid.Magnitude>0.000001 then
  for _,id in m:GetVertices() do m:SetPosition(id,m:GetPosition(id)-mid) end
 end
 task.wait()
 local part=A:CreateMeshPartAsync(Content.fromObject(m),{
  CollisionFidelity=if p then p.CollisionFidelity else Enum.CollisionFidelity.Box,
  RenderFidelity=Enum.RenderFidelity.Precise,
 })
 items[n]={part=part,mesh=m,cf=cf,size=size,old=if p then p.MeshId else nil}
end
local function load(n,uri,count)
 local p=assert(e:FindFirstChild("NKP_"..n,true),n)
 assert(p.MeshId=="rbxassetid://"..uri,n.." source changed")
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local gs,vs=scan(p,m)
 assert(#gs==count,n.." wrong component count")
 return p,m,gs,vs
end
local function check(g,station,height,z,triangles)
 local pos=(g.hi+g.lo)*.5
 assert((V(-station,height,z or pos.Z)-pos).Magnitude<.004 and (not triangles or #g.faces==triangles),"Unexpected component "..tostring(pos))
end
local function cut(m,g)
 for _,f in g.faces do m:RemoveFace(f) end
end
local function move(m,p,g,d)
 local delta=p.CFrame:VectorToObjectSpace(d)/(p.Size/p.MeshSize)
 for id in g.verts do m:SetPosition(id,m:GetPosition(id)+delta) end
end
local function copy(m,p,g,d)
 local delta=p.CFrame:VectorToObjectSpace(d)/(p.Size/p.MeshSize)
 local idmap={}
 for id in g.verts do idmap[id]=m:AddVertex(m:GetPosition(id)+delta) end
 for _,f in g.faces do
  local a,b,c=unpack(m:GetFaceVertices(f))
  local new=m:AddTriangle(idmap[a],idmap[b],idmap[c])
  m:SetFaceNormals(new,m:GetFaceNormals(f))
  m:SetFaceUVs(new,m:GetFaceUVs(f))
  local colors=m:GetFaceColors(f)
  if #colors==3 then m:SetFaceColors(new,colors) end
 end
end


-- The visible edges of the muntins are black. Leave their inward faces
-- on the original varnished wood UVs, including both sliding sashes.
local function paintOutside(p,m,groups)
 local black=m:AddUV(Vector2.new(.094,.330))
 local side=m:AddUV(Vector2.new(.021,.330))
 for _,g in groups do
  local sign=math.sign(g.lo.Z)
  local inside,outside=0,0
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local pa,pb,pc=m:GetPosition(a),m:GetPosition(b),m:GetPosition(c)
   local normal=p.CFrame:VectorToWorldSpace((pb-pa):Cross(pc-pa).Unit)
   local z=normal.Z*sign
   if z< -.32 then inside+=1 else
    local uv=if z>.45 then black else side
    m:SetFaceUVs(f,{uv,uv,uv})
    outside+=1
   end
  end
  assert(inside>0 and outside>0,"sash facing")
 end
end
for _,n in {"Left","Right"} do
 local p=e[n.." Rear Window"].Sash
 local old=if n=="Left" then "113541255153278&version=1" else "131691305258046&version=1"
 assert(p.MeshId=="rbxassetid://"..old)
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local gs=scan(p,m)
 assert(#gs==10)
 local a=if n=="Left" then {gs[1],gs[6],gs[8]} else {gs[4],gs[5],gs[8]}
 paintOutside(p,m,a)
 stage(n.."Sash",m,p)
end

-- Use the full tread assembly, including the four fixings, backstop and top tread pattern.
do
 local p,m,gs=load("Saddles","103637397970759",262)
 check(gs[27],19.6457,9.8143,-5.7751,12)
 check(gs[28],19.6457,9.8143,5.7751,12)
 -- Keep a narrow clearance to the inner pump lines at the new upper step.
 for _,i in {27,28,35,36,259,260} do
  for id in gs[i].verts do
   local u=m:GetPosition(id)
   if math.abs((p.CFrame*(u*(p.Size/p.MeshSize))-offset).Z)<5.3 then
    m:SetPosition(id,u+V(0,0,math.sign(u.Z)*.14*p.MeshSize.Z/p.Size.Z))
   end
  end
 end
 local metal=m:AddUV(Vector2.new(.192,.333))
 for i=22,25 do
  check(gs[i],18.8434,if i%2==0 then 8.5403 else 8.949,nil,20)
  for _,f in gs[i].faces do m:SetFaceUVs(f,{metal,metal,metal}) end
 end
 local landing=6.8644
 local pitch=(13.2443-landing)/3
 for _,y in {landing+pitch,landing+2*pitch} do
  -- Follow the side stringers. The run along them is .6924 stud per stud of rise.
  local dx=-(y-9.8898)*.6924
  local delta=V(dx,y-9.8898,0)
  for _,i in {21,26,27,28,29,31,35,36,42,43,44,45,259,260} do
   local g=gs[i]
   local q=(g.hi+g.lo)*.5
   assert(math.abs(q.Y-9.9)<.11 and math.abs(math.abs(q.Z)-5.775)<.37 and math.abs(q.X+19.646)<.58)
   if y<10 then copy(m,p,g,delta) else move(m,p,g,delta) end
  end
 end
 stage("Saddles",m,p)
end
-- Remove the two striped round fittings, their drops and the short lateral feeds.
-- Keep the active class lights, white flags and number board supports.
do
 local p,m,gs=load("AirPumps","134758609614594",214)
 check(gs[74],21.323,19.6338,-3.4423)
 check(gs[119],21.323,19.6338,3.4423)
 for _,i in {51,52,53,54,74,77,78,92,93,100,118,119,213,214} do
  local q=(gs[i].hi+gs[i].lo)*.5
  assert(math.abs(q.X+21.25)<.25 and q.Y>19 and math.abs(math.abs(q.Z)-3.44)<.31)
  cut(m,gs[i])
 end
 -- Blacken the two service caps and the lifting eyes next to them.
 local c=m:AddUV(Vector2.new(.162,.328))
 for _,i in {59,200} do
  check(gs[i],19.9776,11.1282,nil,28)
  for _,f in gs[i].faces do m:SetFaceUVs(f,{c,c,c}) end
 end
 for _,i in {69,113} do
  check(gs[i],21.5314,18.899,nil,20)
  move(m,p,gs[i],V(-1.52,0,0))
 end
 stage("AirPumps",m,p)
end
do
 local p,m,gs,vs=load("Delivery","101305605565787&version=1",149)
 local c=m:AddUV(Vector2.new(.162,.328))
 for _,i in {117,118} do
  check(gs[i],19.9776,11.4079,nil,64)
  for _,f in gs[i].faces do m:SetFaceUVs(f,{c,c,c}) end
 end
 -- Open the throat above the trailing truck. The exterior sheet and its
 -- two rolled angle irons remain. Pull the ashpan flanges up under its slope.
 for _,i in {14,15,17,18,22,23,32,33} do
  local g=gs[i]
  assert(g.hi.Y<9.55 and g.lo.Y>6.31 and g.lo.X> -84.2 and g.hi.X< -65.9)
  cut(m,g)
 end
 -- Keep a seat for the equalizer spring, taper the big rectangular fillers
 -- into a short transom above it. Leave daylight behind the injectors.
 for _,i in {1,2} do
  local g=gs[i]
  check(g,83.6585,7.9561,nil,12)
  for id in g.verts do
   local q=vs[id]
   local u=V(-85.07+(q.X+83.6585)*.227,q.Y-.17,math.sign(q.Z)*(3.58+(math.abs(q.Z)-3.182)*.351))
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 stage("Delivery",m,p)
end
do
 local p,m,gs=load("SheetMetal","88680310003270&version=1",74)
 for _,i in {31,65} do
  check(gs[i],89.488,14.477,nil,192)
  cut(m,gs[i])
 end
 -- Open and closed air scoops are rebuilt below the cab lettering.
 for _,i in {1,2,11,12,51,52,67,68,69,70} do
  local g=gs[i]
  assert(g.hi.X< -82.77 and g.lo.X> -83.42 and g.lo.Y>11.24 and g.hi.Y<12.12)
  cut(m,g)
 end
 paintOutside(p,m,{gs[35],gs[36],gs[47],gs[48],gs[49],gs[50]})
 stage("SheetMetal",m,p)
end
do
 local p,m,gs=load("TankDetails","79078415454194&version=1",31)
 for _,i in {7,8,23,29} do
  local g=gs[i]
  check(g,96.826,15.0244,nil,if i<10 then 10 else 2)
  if i<10 then cut(m,g) else
   -- Keep the two-dimensional rivet return just clear of the tank skin.
   local z=(g.hi.Z+g.lo.Z)*.5
   move(m,p,g,V(0,0,math.sign(z)*7.3148-z))
  end
 end
 stage("TankDetails",m,p)
end


-- Map the smokebox as one painted assembly. Keep the original split normals.
local shell=assert(A:CreateEditableMesh())
local pi=math.pi
local yc=15.7869
local function project(p,side,theta0)
 local z,y=p.Z,p.Y-yc
 if side then
  local t=math.atan2(z,y)
  if t-theta0>pi then t-=2*pi elseif t-theta0< -pi then t+=2*pi end
  return Vector2.new(512+t*155,16+(-p.X-21.6)*30)/1024
 end
 return Vector2.new(302-53*z,690-53*y)/1024
end
local function transfer(p,m,vs,g,side)
 local pts,normals={},{}
 local function vertex(id)
  if not pts[id] then pts[id]=shell:AddVertex(vs[id]*.28) end
  return pts[id]
 end
 local function normal(id)
  if not normals[id] then normals[id]=shell:AddNormal(p.CFrame:VectorToWorldSpace(m:GetNormal(id)).Unit) end
  return normals[id]
 end
 for _,f in g.faces do
  local a,b,c=unpack(m:GetFaceVertices(f))
  local i,j,k=unpack(m:GetFaceNormals(f))
  local va,vb,vc=vs[a],vs[b],vs[c]
  local u=(va+vb+vc)/3
  local theta=math.atan2(u.Z,u.Y-yc)
  local wrap=side==true or (side=="edge" and math.abs((vb-va):Cross(vc-va).Unit.X)<.3)
  local function uv(w) return shell:AddUV(project(w,wrap,theta)) end
  local t=shell:AddTriangle(vertex(a),vertex(b),vertex(c))
  shell:SetFaceNormals(t,{normal(i),normal(j),normal(k)})
  shell:SetFaceUVs(t,{uv(va),uv(vb),uv(vc)})
  m:RemoveFace(f)
 end
end
do
 local p,m,gs,vs=load("Pilot","121890073887503",448)
 -- The long, lengthwise handles stood proud of each pump shield.
 for _,i in {366,392} do check(gs[i],17.98,10.708,nil,150) cut(m,gs[i]) end
 -- Keep the short crosswise grips. The replacement long grab follows the slope of the shields.
 check(gs[358],18.602,11.586,0,20)
 for _,i in {420,427} do check(gs[i],18.602,11.264,nil,16) cut(m,gs[i]) end
 cut(m,gs[358])
 check(gs[76],21.608,15.737,0,476)
 check(gs[77],21.835,15.787,0,240)
 check(gs[177],21.053,15.787,0,448)
 check(gs[293],21.128,15.787,0,602)
 for _,i in {76,77,177,293} do transfer(p,m,vs,gs[i],i==77 and "edge" or false) end
 local count=0
 for _,g in gs do
  local v=(g.lo+g.hi)/2
  if math.abs(v.X+21.5259)<.001 and math.abs(Vector2.new(v.Y-yc,v.Z).Magnitude-4.9097)<.002 then
   transfer(p,m,vs,g,false)
   count+=1
  end
 end
 assert(count==36)
 -- Retain the pilot beam and the coupler pocket. The bars below it have two
 -- swept leaves meeting along a spine. Run out the bend at the beam.
 local function advance(u)
  return .532*math.clamp((4.685-u.Y)/2.963,0,1)*(1-math.abs(u.Z)/4.169)
 end
 local function coord(u) return (p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize) end
 local function crease(g)
  -- Split a full-width bar into mitred left and right halves. No centre caps.
  local z=(g.hi.Z-g.lo.Z)*.5
  assert(#g.faces==12 and math.abs(g.lo.Z+g.hi.Z)<.001)
  for _,side in {-1,1} do
   local map={}
   for id in g.verts do
    local u=vs[id]
    u=V(u.X,u.Y,(u.Z+side*z)*.5)
    map[id]=m:AddVertex(coord(u+V(advance(u),0,0)))
   end
   for _,f in g.faces do
    local a,b,c=unpack(m:GetFaceVertices(f))
    if (vs[a].Z+vs[b].Z+vs[c].Z)*side> -2.9*z then
     local fa,fb,fc=map[a],map[b],map[c]
     local j=m:AddTriangle(fa,fb,fc)
     local va,vb,vc=m:GetPosition(fa),m:GetPosition(fb),m:GetPosition(fc)
     local normal=m:AddNormal((vb-va):Cross(vc-va).Unit)
     m:SetFaceNormals(j,{normal,normal,normal})
     m:SetFaceUVs(j,m:GetFaceUVs(f))
    end
   end
  end
  cut(m,g)
 end
 for _,i in {85,112,146,170,200} do crease(gs[i]) end
 for _,i in {70,71,72,73,74,75,207,208,209,210,211,212,238,239} do
  for id in gs[i].verts do
   local u=vs[id]
   m:SetPosition(id,coord(u+V(advance(u),0,0)))
  end
 end
 local bolts=0
 for _,g in gs do
  local q=(g.hi+g.lo)*.5
  local size=g.hi-g.lo
  if -q.X>15.78 and -q.X<16.7 and q.Y>1.5 and q.Y<4.7 and math.abs(q.Z)<3.68 and size.X<.08 and size.Y<.17 then
   move(m,p,g,V(advance(q),0,0))
   bolts+=1
  end
 end
 assert(bolts==68)
 -- Carry the diamond plate, edge paint, gussets and bottom bars with each tread.
 for _,i in {114,115,116,117,118,119,120,121,130,131,372,387,447,448} do
  for id in gs[i].verts do
   local u=vs[id]
   m:SetPosition(id,coord(u-V(.324*(u.X+17.144),0,0)))
  end
 end
 -- The old flag sockets were hung from the marker lights. The new ones
 -- are bolted to the barrel. Remove the old overlength ladder rails too.
 for _,i in {91,289,233,247,275,364} do
  assert(math.abs(gs[i].lo.Z)>4.4)
  cut(m,gs[i])
 end
 stage("Pilot",m,p)
end
do
 local p,m,gs,vs=load("Boiler","139125621834015&version=1",51)
 check(gs[12],27.478,15.787,0,640)
 transfer(p,m,vs,gs[12],true)
 -- Terminate the jacket inside the front cab post, keeping the throat open
 -- behind the backhead for the full depth of the working fire.
 local caps,removed=0,{}
 for _,f in gs[1].faces do
  local a,b,c=unpack(m:GetFaceVertices(f))
  if math.max(vs[a].X,vs[b].X,vs[c].X)< -81.26 then
   m:RemoveFace(f)
   removed[f]=true
   caps+=1
  end
 end
 assert(caps==54)
 -- Give the curved black jacket its own cylindrical island. Keep the split
 -- normal seams and all of the original boiler bands.
 local jacket=assert(A:CreateEditableMesh())
 local ids,ns={},{}
 for _,f in gs[1].faces do
  if removed[f] then continue end
  local vv=m:GetFaceVertices(f)
  local nn=m:GetFaceNormals(f)
  local uvs={}
  local center=(vs[vv[1]]+vs[vv[2]]+vs[vv[3]])/3
  local reference=math.atan2(center.Z,center.Y-yc)
  local cap=math.abs(vs[vv[1]].X-vs[vv[2]].X)<.001 and math.abs(vs[vv[2]].X-vs[vv[3]].X)<.001
  for j,v in vv do
   local u=vs[v]
   if u.X< -81.26 then u=V(-80.244,u.Y,u.Z) end
   ids[v]=ids[v] or jacket:AddVertex(u*.28)
   local angle=math.atan2(u.Z,u.Y-yc)
   if angle-reference>pi then angle-=2*pi elseif angle-reference< -pi then angle+=2*pi end
   local mapped=if cap then Vector2.new(9,467) else Vector2.new(13+(-u.X-32.92)*21,286+angle*83.4)
   table.insert(uvs,jacket:AddUV(mapped/1024))
   vv[j]=ids[v]
   local n=nn[j]
   ns[n]=ns[n] or jacket:AddNormal(p.CFrame:VectorToWorldSpace(m:GetNormal(n)).Unit)
   nn[j]=ns[n]
  end
  local id=jacket:AddTriangle(unpack(vv))
  jacket:SetFaceUVs(id,uvs)
  jacket:SetFaceNormals(id,nn)
  m:RemoveFace(f)
 end
 stage("Jacket",jacket)
 for id in gs[2].verts do
  local v=vs[id]
  if v.X< -81.4 then
   local u=V(-78.62,v.Y,v.Z)
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 -- Raise the ashpan bottom to follow the sloping mud ring.
 check(gs[2],71.8093,11.0966,0,29)
 for id in gs[2].verts do
  local v=vs[id]
  if v.Y<8.13 then
   local y=7.52+(-v.X-65.5)*.081
   local u=V(v.X,y,v.Z)
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 stage("Boiler",m,p)
end
-- Replace the old normal-map-only rivet rows with low domes let into the skin.
local function stud(x,t)
 local rad=V(0,math.cos(t),math.sin(t))
 local b=rad:Cross(Vector3.xAxis)
 local base=V(-x,yc,0)+rad*5.1977
 local last,n0,uv0
 for _,ring in {{-.014,.105,.94},{.034,.086,.73},{.06,.047,.31}} do
  local vv,nn,uv={},{},{}
  for j=1,8 do
   local a=pi*j/4
   local u=Vector3.xAxis*math.cos(a)+b*math.sin(a)
   local pos=base+rad*ring[1]+u*ring[2]
   vv[j]=shell:AddVertex(pos*.28)
   nn[j]=shell:AddNormal(rad*math.sqrt(1-ring[3]^2)+u*ring[3])
   uv[j]=shell:AddUV(project(pos,true,t))
  end
  if last then
   for j=1,8 do
    local k=j%8+1
    local f=shell:AddTriangle(last[j],last[k],vv[k])
    shell:SetFaceNormals(f,{n0[j],n0[k],nn[k]})
    shell:SetFaceUVs(f,{uv0[j],uv0[k],uv[k]})
    local f2=shell:AddTriangle(vv[k],vv[j],last[j])
    shell:SetFaceNormals(f2,{nn[k],nn[j],n0[j]})
    shell:SetFaceUVs(f2,{uv[k],uv[j],uv0[j]})
   end
  end
  last,n0,uv0=vv,nn,uv
 end
 for j=2,7 do
  local f=shell:AddTriangle(last[1],last[j],last[j+1])
  shell:SetFaceNormals(f,{n0[1],n0[j],n0[j+1]})
  shell:SetFaceUVs(f,{uv0[1],uv0[j],uv0[j+1]})
 end
end
for _,x in {22.561,32.587} do
 for j=-28,27 do stud(x,j*2*pi/56) end
end
stage("Graphite",shell)


-- Reuse the surveyed crest, sloping corners and outer cut line of the old coal load.
do
 local p,m,gs,vs=load("Coal","97023911334805",396)
 local base=gs[157]
 check(base,110.85,20.238,0,2160)
 local sc=p.Size/p.MeshSize
 local cf=p.CFrame-offset
 local function jitter(v)
  local edge=math.clamp(math.min(6.85-math.abs(v.Z),12.23-math.abs(v.X+110.85))/.9,0,1)
  return V(.106*math.noise(v.X*.84,v.Z*1.21,4.356),
   .142*math.noise(v.X*.57,v.Z*.64,3.66)+.063*math.noise(v.X*2.6,v.Z*2.7,5.8),
   .106*math.noise(v.X*.95,v.Z*.91,8.32))*edge
 end
 local function tex(v)
  return m:AddUV(Vector2.new(809+v.Z*27,706+(-v.X-110.85)*24)/1024)
 end
 local uvs,accum={},{}
 for id,v in vs do
  local w=v+jitter(v)
  m:SetPosition(id,cf:PointToObjectSpace(w)/sc)
  uvs[id]=tex(w)
 end
 -- Smooth the underlying heap at shared coordinates, preserving each loose lump's hard facets.
 for _,f in base.faces do
  local ids=m:GetFaceVertices(f)
  local a,b,c=unpack(ids)
  local normal=(m:GetPosition(b)-m:GetPosition(a)):Cross(m:GetPosition(c)-m:GetPosition(a))
  for _,id in ids do accum[vs[id]]=(accum[vs[id]] or Vector3.zero)+normal end
 end
 local rng=Random.new(8673)
 local extra={}
 for i,g in gs do
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   m:SetFaceUVs(f,{uvs[a],uvs[b],uvs[c]})
   if g==base then
    local v1,v2,v3=m:GetPosition(a),m:GetPosition(b),m:GetPosition(c)
    local norm=(v2-v1):Cross(v3-v1)
    if norm.Magnitude>.00001 then
     local function blend(id)
      local u=accum[vs[id]]
      if u.Magnitude<1e-6 then u=norm end
      return m:AddNormal((.88*u.Unit+.12*norm.Unit).Unit)
     end
     m:SetFaceNormals(f,{blend(a),blend(b),blend(c)})
    end
    if norm.Y>.006 and rng:NextNumber()<.173 then
     local v=(vs[a]+vs[b]+vs[c])/3
     if math.abs(v.Z)<6.33 and v.X< -99.1 and v.X> -122.52 and v.Y<20.96 then
      table.insert(extra,v+jitter(v))
     end
    end
   end
  end
 end
 -- Seat broken lumps of varied size and orientation into randomly chosen surface triangles.
 for _,pos in extra do
  local g=gs[rng:NextInteger(1,154)]
  local pivot=(g.lo+g.hi)*.5
  local frame=CFrame.Angles(0,rng:NextNumber(0,math.pi*2),rng:NextNumber(-.3,.3))
  local factor=rng:NextNumber(.46,1.04)
  local pts,uv={},{}
  for id in g.verts do
   local v=pos+frame*((vs[id]-pivot)*factor)
   pts[id]=m:AddVertex(cf:PointToObjectSpace(v)/sc)
   uv[id]=tex(v)
  end
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local k=m:AddTriangle(pts[a],pts[b],pts[c])
   m:SetFaceUVs(k,{uv[a],uv[b],uv[c]})
   local n=m:AddNormal((m:GetPosition(pts[b])-m:GetPosition(pts[a])):Cross(m:GetPosition(pts[c])-m:GetPosition(pts[a])).Unit)
   m:SetFaceNormals(k,{n,n,n})
  end
 end
 stage("Coal",m,p)
end


-- Preserve both operating lights and all of their control objects. The moving
-- reflector retains the exact mesh frame and pivot used by the Mars motor.
do
 local p,m,gs=load("Lamps","100972392479849&version=1",38)
 check(gs[15],18.261,15.318,0,140)
 check(gs[16],18.261,16.174,0,140)
 -- Keep the number board flanking the bell. Remove all three layers of
 -- the two little blank side cases on the round upper lamp.
 for _,i in {2,3,5,6,7,8} do
  check(gs[i],19.1582,18.3007,nil,if i<4 then 12 else 10)
  cut(m,gs[i])
 end
 for _,i in {15,16,20,27,37} do cut(m,gs[i]) end
 stage("Lamps",m,p)
end
do
 local p,m,gs=load("Markers","95768964788380",40)
 check(gs[36],20.7668,19.4541,-4.1623,104)
 check(gs[40],20.7668,19.4541,4.1623,104)
 for _,i in {14,24} do
  check(gs[i],21.5314,19.0221,nil,16)
  move(m,p,gs[i],V(-1.52,0,0))
 end
 for _,i in {1,2,4,6,35,36,38,40} do cut(m,gs[i]) end
 -- Darken the bulky light blue surrounds, keeping the metal rims.
 local black=m:AddUV(Vector2.new(.159,.334))
 for _,i in {7,8,15,22} do
  for _,f in gs[i].faces do m:SetFaceUVs(f,{black,black,black}) end
 end
 stage("Markers",m,p)
end
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function turn(m,p)
 local col={}
 local uv=m:AddUV(Vector2.new(.5,.5))
 local function tint(hex)
  if not col[hex] then col[hex]=m:AddColor(Color3.fromHex(hex),1) end
  return col[hex]
 end
 local function vertex(pos)
  if p then pos=(p.CFrame-offset):PointToObjectSpace(pos) end
  return m:AddVertex(pos*.28)
 end
 local function normal(dir)
  if p then dir=p.CFrame:VectorToObjectSpace(dir) end
  return m:AddNormal(dir.Unit)
 end
 local function face(a,b,c,k,na,nb,nc)
  local f=m:AddTriangle(a,b,c)
  m:SetFaceColors(f,{k,k,k})
  m:SetFaceUVs(f,{uv,uv,uv})
  m:SetFaceNormals(f,{na,nb,nc})
 end
 return function(center,axis,n,bands,scale)
  local side=axis:Cross(Y)
  local last,previous
  for _,band in bands do
   local row,ns={},{}
   for j=1,n do
    local theta=j*math.pi*2/n
    local dir=Y*math.cos(theta)+side*math.sin(theta)
    row[j]=vertex(center+(axis*band[1]+dir*band[2])*scale)
    if previous then
     local a,b=previous[2]-band[2],band[1]-previous[1]
     ns[j]=normal(a*axis+b*dir)
    end
   end
   if previous then
    for j=1,n do
     local k=j%n+1
     local color=band[3]
     if band[4] then
      local theta=(j+.5)*math.pi*2/n
      local h=math.cos(theta)
      local diffuse=if h>0 then "25313a" else "efdfbe"
      local c=Color3.fromHex(color):Lerp(Color3.fromHex(diffuse),math.abs(h)*band[4])
      local glint=math.max(0,math.sin(theta*2+.3))^12
      color=c:Lerp(Color3.fromHex("f3e9d6"),.42*glint*band[4]):ToHex()
     end
     local t=tint(color)
     face(last[j],last[k],row[k],t,ns[j],ns[k],ns[k])
     face(row[k],row[j],last[j],t,ns[k],ns[j],ns[j])
    end
   end
   last,previous=row,band
  end
 end
end
local glass=assert(A:CreateEditableMesh())
local dome=turn(glass)
local function cover(c,a,r,h,count)
 dome(c,a,count,{{0,1},{h*.45,.93,"edf2f4"},{h*.88,.62,"cedce1"},{h,.002,"c1cfd5"}},r)
end
local cups=assert(A:CreateEditableMesh())
local spin=turn(cups)
local function small(c,axis,r)
 spin(c,axis,24,{
  {-.215,1.04},{.025,1,"454849"},{.02,.912,"292e2f"},{.011,.866,"a6987c"},
  {-.01,.82,"272b2e"},{.002,.75,"858477",.6},{-.031,.63,"556064",.72},
  {-.085,.56,"8c9183",.68},{-.043,.49,"a39473",.68},{-.147,.34,"616466",.6},
  {-.14,.26,"473c2e"},{-.05,.20,"a57944"},{-.015,.10,"c1a46f"},{-.013,.002,"e4d3af"},
 },r)
 cover(c+axis*(r*.047),axis,.95*r,.15,24)
end
for _,s in {-1,1} do
 small(V(-20.754,19.4541,s*4.1623),X,.306)
 small(V(-21.327,19.4541,s*4.838),Z*s,.282)
end
-- Two separate sealed beams sit behind one headlight window.
spin(V(-18.421,15.7458,0),X,48,{{0,.954},{.042,.910,"202326"},
 {.068,.893,"706d66"},{.064,.861,"414447"},{.052,.012,"68675f",.45}},1)
for _,height in {15.318,16.174} do
 spin(V(-18.239,height,0),X,40,{
  {-.189,.425},{-.032,.424,"37393a"},{.001,.409,"6a6861"},{.009,.382,"b9af96"},
  {.004,.363,"302f2d"},{-.012,.35,"9b9484",.67},{-.038,.332,"767a7c",.76},
  {-.071,.295,"aaa697",.73},{-.105,.253,"726a5f",.52},{-.126,.221,"8d7655",.6},
  {-.15,.168,"ac996a",.68},{-.16,.130,"66543b",.56},{-.142,.11,"352c23"},
  {-.085,.086,"9d7349"},{-.064,.072,"e1c88d"},{-.05,.044,"ebd09e"},{-.043,.002,"ffe3b1"},
 },1)
end
cover(V(-18.057,15.7458,0),X,.92,.026,48)
cover(V(-18.367,18.3007,0),X,.832,.025,48)
stage("Optics",cups)
stage("LensGlass",glass)
do
 local p=e.Mars.NKP_Mars
 assert(p.MeshId=="rbxassetid://89350896016268")
 local m=assert(A:CreateEditableMesh())
 local spinMars=turn(m,p)
 local half=p.Size.X/2
 spinMars(p.Position-offset,X,48,{
  {.048,p.Size.Y/2},{.055,.732,"121518"},{.053,.704,"9b978b"},{.049,.69,"393c3e"},
  {.023,.671,"636a6c",.67},{-.009,.63,"7c8280",.74},{-.043,.576,"95978f",.71},
  {-.07,.501,"848987",.73},{-.095,.404,"6c7377",.66},{-.114,.327,"b2a98e",.52},
  {-half,.288,"7a7a73"},{-.06,.281,"262a2b"},{-.039,.246,"a49278"},
  {-.03,.23,"3d3d3c"},{.023,.177,"806849",.66},{.047,.128,"c79e6d",.6},
  {.108,.096,"cfb27a"},{half,.048,"e6cd9a"},{half,.002,"f4dfb7"},
 },1)
 assert(m:GetCenter().Magnitude<.0001 and (m:GetSize()-p.MeshSize).Magnitude<.0001)
 stage("Mars",m,p)
end


-- Weathered cast bronze outside and a dark oxidised throat. Preserve the yoke and suspension.
do
 local p,m,gs,vs=load("Bell","113581179680989",7)
 check(gs[1],20.0516,20.9881,0,1724)
 local colors={}
 local function tint(c)
  local k=c:ToHex()
  if not colors[k] then colors[k]=m:AddColor(c,1) end
  return colors[k]
 end
 for i,g in gs do
  for _,f in g.faces do
   local colors3={}
   local uvs=m:GetFaceUVs(f)
   local inside=m:GetUV(uvs[1]).Y<.4
   for k,id in m:GetFaceVertices(f) do
    local pos=vs[id]
    local color=Color3.fromHex(if i==3 or i==5 then "42413e" else "1c1d20")
    if i==1 then
     local h=pos.Y-20.2537
     local lip=math.exp(-((h-.044)/.073)^2)
     local a=math.noise(pos.X*3.3,pos.Z*3.6,3.5*h)
     local b=math.noise(pos.X*10.8,pos.Z*10,6*h)
     local c=math.clamp(.11+.28*h+.25*a+.12*b-.32*lip,.0,.79)
     color=if inside then Color3.fromHex("3b2019") else Color3.fromHex("bd8a4f"):Lerp(Color3.fromHex("59462f"),c)
    end
    colors3[k]=tint(color)
   end
   m:SetFaceColors(f,colors3)
  end
 end
 stage("Bell",m,p)
end


-- Clear the shallow fillers from the two forward walks.
do
 local p,m,gs=load("InnerStep","115359831467082",107)
 for _,i in {36,38,50,54} do
  if i==36 or i==54 then check(gs[i],24.1892,13.8734,nil,12)
  else check(gs[i],24.9833,14.0297,nil,12) end
  cut(m,gs[i])
 end
 for _,i in {16,21,28,29,40,42,61,92} do
  local g=gs[i]
  assert(g.lo.Y>7 and g.hi.Y<11.1 and math.abs(g.lo.Z)>6.2)
  cut(m,g)
 end
 for _,i in {8,9,10,11,12,13,14,15,17,24,26,41} do
  local g=gs[i]
  local x=-(g.hi.X+g.lo.X)*.5
  assert(math.abs(g.hi.Y-2.615)<.003)
  move(m,p,g,V(-.324*(17.144-x),0,0))
 end
 stage("InnerStep",m,p)
end
-- Use the two original padded backed seats for the operators and the
-- shorter cushion as a pair of backless relief seats.
do
 local p,m,gs,vs=load("Backhead","110881033291445",164)
 check(gs[27],84.8942,13.5679,-5.0414,288)
 check(gs[125],86.302,14.6911,-5.0414,296)
 local handled={}
 local function reshape(g,fx)
  for id in g.verts do
   local u=fx(vs[id])
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 -- Cast bottoms, covers, padded backs, bead, hinge and all fasteners.
 for _,i in {9,10,11,12,13,14,15,16,18,28,29,30,32,34,36,37,38,41,43,44,49,63,64,72,74,76,86,89,91,92,95,97,102,115,116,134,143,147,148,163} do
  local g=gs[i]
  assert(g.hi.X< -86.32 and g.lo.Y>11.5 and g.hi.Y<16.3)
  reshape(g,function(v)
   -- A short cushion nose leaves the lower leg clear in a seated R15 pose.
   local dx=v.X+87.9963
   local pad=i==10 or i==16 or i==36 or i==86
   return V(-85.297+dx*(if dx>0 then .293 else .787),v.Y-(if pad then .045 else 0),math.sign(v.Z)*(4.619+(math.abs(v.Z)-5.0414)*.758))
  end)
  handled[i]=true
 end
 -- The crew's spare seats have padded lids and no rear uprights.
 for _,i in {27,31,35,39,65,73,83,87,96,106,155} do
  local g=gs[i]
  local vmap={}
  for id in g.verts do
   local u=vs[id]
   local dx=u.X+84.8942
   local dz=(u.Z+5.0414)*.763
   local y=u.Y-(if i==27 then .056 else 0)
   local a=V(-88.814+dx*(if dx>0 then .336 else .827),y,-4.619+dz)
   local b=V(-88.814-dx*(if dx<0 then .336 else .827),y, 4.619-dz)
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(a)/(p.Size/p.MeshSize))
   vmap[id]=m:AddVertex((p.CFrame-offset):PointToObjectSpace(b)/(p.Size/p.MeshSize))
  end
  local nm={}
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local j=m:AddTriangle(vmap[a],vmap[b],vmap[c])
   local ns={}
   for _,id in m:GetFaceNormals(f) do
    if not nm[id] then nm[id]=m:AddNormal(m:GetNormal(id)*V(-1,1,-1)) end
    table.insert(ns,nm[id])
   end
   m:SetFaceNormals(j,ns)
   m:SetFaceUVs(j,m:GetFaceUVs(f))
  end
  handled[i]=true
 end
 for _,i in {33,90,98,125,127} do cut(m,gs[i]) handled[i]=true end
 -- Side batten, veneered lining and raised floor finish behind the steel corner.
 for _,i in {1,2,3,4,5,6,7,8,19,20,21,22,23,24,25,26} do
  reshape(gs[i],function(v)
   local x=math.clamp(-v.X,80.482,89.956)
   local z=v.Z
   if i==1 or i==7 or i==20 or i==26 then
    z=math.sign(z)*math.max(6.681,math.abs(z))
   end
   if i==8 or i==19 then z=math.sign(z)*(if math.abs(z)<4.1 then 3.525 else math.abs(z)) end
   return V(-x,v.Y,z)
  end)
  handled[i]=true
 end
 for i,g in gs do
  if not handled[i] then
   assert(-(g.hi.X+g.lo.X)/2<86.65,"cab group "..i)
   local brake=i==40 or i==46 or i==62 or i==68
   move(m,p,g,V(2.695+(if brake then 1.174 else 0),0,0))
  end
 end
 stage("Backhead",m,p)
end
do
 local p,m,gs=load("Casting","74022945856360&version=1",251)
 -- The old pedestal behind the leading cushion has no attachment at its top.
 check(gs[38],84.8695,12.5188,-3.8057,28)
 cut(m,gs[38])
 check(gs[51],84.8695,12.5188,3.8057,28)
 cut(m,gs[51])
 for _,i in {28,42,43,50,52,56,57,150,153,178} do
  local g=gs[i]
  assert(g.lo.Y>10.9 and g.hi.Y<12.54)
  move(m,p,g,V(2.695,0,0))
 end
 -- This drain was missing its hidden side. Rebuild it as a full tube below.
 check(gs[29],84.0937,11.7438,-3.7739,103)
 cut(m,gs[29])
 -- Delete the pair of flat diagonal braces entering the face of the smokebox.
 for _,i in {86,87} do
  check(gs[i],20.6023,11.6095,nil,10)
  cut(m,gs[i])
 end
 -- Drop the block-shaped sheathing beside the forward cab wall and two
 -- pairs of full-depth transverse blocks occupying the pipe runs.
 for _,i in {22,23,26,27,30,31,230,234} do
  local g=gs[i]
  assert(g.hi.X< -76.9 and g.lo.X> -80.55 and g.lo.Y>7.5 and g.hi.Y<14.75)
  cut(m,g)
 end
 stage("Casting",m,p)
end

-- Set back the rear end of the straight frame at the rise behind the last driver.
-- The two over-truck webs are canted under the slope of the firebox.
do
 local p,m,gs,vs=load("Frame","132260620858104",205)
 local function put(id,v) m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(v)/(p.Size/p.MeshSize)) end
 for _,i in {4,5,10,11} do
  for id in gs[i].verts do
   local v=vs[id]
   if v.X< -66.04 then put(id,V(-66.04,v.Y,v.Z)) end
  end
 end
 for _,i in {1,2} do
  check(gs[i],73.3179,7.7983,nil,12)
  for id in gs[i].verts do
   local v=vs[id]
   local z=math.sign(v.Z)*(2.786+(math.abs(v.Z)-2.661)*.358)
   local y=v.Y+(if v.X> -65 then .788 else -.007)
   put(id,V(v.X,y,z))
  end
 end
 stage("Frame",m,p)
end

-- Keep the two seat pivots with the leading cushions, not the rear wall.
do
 local p,m,gs,vs=load("CabPipes","128514318076410&version=1",127)
 local stay={}
 for _,i in {1,13,17,18,19,24,25,26,27,28,34,35,36,38,69,114} do stay[i]=true end
 for _,i in {4,5,6,20,21,22,23,32,39,45,46,47,49,50,51,52} do
  stay[i]=true
  for id in gs[i].verts do
   local v=vs[id]
   local u=V(-85.297+(v.X+87.9963)*.787,v.Y,math.sign(v.Z)*(4.619+(math.abs(v.Z)-5.0414)*.758))
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 -- Keep the four pipe unions aft of the mounting plate. Run the
 -- lower bends to their original holes in the cab floor.
 for _,i in {7,8,9,10,33,58,65,88} do
  stay[i]=true
  local g=gs[i]
  for id in g.verts do
   local v=vs[id]
   local shift=if i==33 or i==58 then 1.174*math.clamp((-v.X-83.391)/1.44,0,1) else 1.174
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(v+V(2.695+shift,0,0))/(p.Size/p.MeshSize))
  end
 end
 for i,g in gs do
  if not stay[i] then move(m,p,g,V(2.695,0,0)) end
 end
 stage("CabPipes",m,p)
end
do
 local p,m,gs,vs=load("CabDetail","86898693825784&version=1",179)
 local keep={}
 for _,i in {1,2,3,5,6,7,44,45,46} do
  local g=gs[i]
  keep[i]=true
  for id in g.verts do
   local v=vs[id]
   local u=V(v.X+2.695*math.clamp((90.46+v.X)/6.06,0,1),v.Y,v.Z)
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 -- Replace the alternating painted blocks with the milled boards below.
 for _,i in {11,15,18,22,27,30,35,36,37,38,39,40} do
  keep[i]=true
  cut(m,gs[i])
 end
 for i,g in gs do
  if not keep[i] and -(g.hi.X+g.lo.X)*.5<89.8 then move(m,p,g,V(2.695,0,0)) end
 end
 stage("CabDetail",m,p)
end
do
 local p,m,gs,vs=load("CabReturns","120800447236154&version=1",127)
 -- Widen the steel returns to the inboard edge of each upholstered back.
 -- Hold the outer corner, hinge mounts, chain hooks and the roof in place.
 for _,delta in {0,51} do
  for j=23,45 do
   local g=gs[delta+j]
   for id in g.verts do
    local v=vs[id]
    local z=math.abs(v.Z)
    local dx=if j==23 or j==24 or j==27 or j==28 then 1.79*math.clamp((6.995-z)/1.50,0,1) else 1.79
    local u=V(v.X,v.Y,math.sign(v.Z)*(z-dx))
    m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
   end
  end
 end
 stage("CabReturns",m,p)
end
do
 local p,m,gs,vs=load("Instruments","75332887526434",50)
 for i,g in gs do
  if i==7 then
   -- This instrument shelf used to be solid all the way to the forward
   -- window. Maintain a shallow mounting surface inboard of the glass.
   check(g,83.045,16.06,6.134)
   for id in g.verts do
    local v=vs[id]
    local u=V(-81.538+(v.X+84.232)*.396,15.469+(v.Y-15.445)*.123,v.Z)
    m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
   end
  else move(m,p,g,V(2.695,0,0)) end
 end
 stage("Instruments",m,p)
end

-- Blacken the original forward window stops themselves, including the thin
-- return visible between the jacket and the new hinge frame. Preserve the
-- inward varnished faces for the crew.
do
 local p,m,gs,vs=load("Cab","101620408147453&version=1",15)
 -- The lower rail should be a narrow flanged sill, with the wire bundle
 -- visible above the pipe. Relieve the heavy belly pan between the brackets.
 for _,i in {11,13,15} do
  local g=gs[i]
  for id in g.verts do
   local v=vs[id]
   local u
   if i==15 then u=V(v.X,10.32+(v.Y-10.32)*.43,v.Z*.86)
   else u=V(v.X,9.958+(v.Y-9.8623)*.46,v.Z*.963) end
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 local black=m:AddUV(Vector2.new(.065,.3286))
 for i=3,6 do
  local g=gs[i]
  check(g,80.3508,16.8181,nil,10)
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local v=m:GetPosition(a)
   local n=p.CFrame:VectorToWorldSpace((m:GetPosition(b)-v):Cross(m:GetPosition(c)-v).Unit)
   if n.X>-.32 then m:SetFaceUVs(f,{black,black,black}) end
  end
 end
 stage("Cab",m,p)
end

-- The lower sash rail sits on the lining, clear of a block avatar's outside elbow.
do
 local p,m,gs,vs=load("Lining","89449588013496&version=1",242)
 for _,i in {76,197} do
  local g=gs[i]
  check(g,85.15,14.26,nil,12)
  for id in g.verts do
   local v=vs[id]
   local u=V(v.X,v.Y,math.sign(v.Z)*(6.642+.56*(math.abs(v.Z)-6.492)))
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize))
  end
 end
 stage("Lining",m,p)
end

-- Bring the brake valve casting, trim, supply tube and moving levers forward
-- together. Shorten the rearward projection of the mounting bracket.
do
 local p,m,gs,vs=load("BrakeStand","133780417402819",109)
 for _,g in gs do
  for id in g.verts do
   local v=vs[id]
   local shift=.318+.856*math.clamp((-v.X-83.573)/1.167,0,1)
   m:SetPosition(id,(p.CFrame-offset):PointToObjectSpace(v+V(shift,0,0))/(p.Size/p.MeshSize))
  end
 end
 stage("BrakeStand",m,p)
end
do
 local p,m,gs=load("Service","134970249559612&version=1",201)
 for _,i in {4,5,13,16,34,35,36,58,70,80,100,135,140,141} do
  move(m,p,gs[i],V(1.174,0,0))
 end
 stage("Service",m,p)
end
do
 local p,m,gs=load("BackheadFittings","105813876186230&version=1",126)
 for i=1,48 do move(m,p,gs[i],V(1.174,0,0)) end
 stage("BackheadFittings",m,p)
end

-- Remove the solid tank deck across the three filling holes. The replacement
-- deck shares the old edge, elevation and UV palette. Preserve the six gudgeons.
do
 local p,m,gs,vs=load("Tender","93891020079325&version=1",167)
 local hatch=assert(A:CreateEditableMesh())
 local function leaf(g)
  local vertices,normals,uvs={},{},{}
  for id in g.verts do vertices[id]=hatch:AddVertex(vs[id]*.28) end
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local t=hatch:AddTriangle(vertices[a],vertices[b],vertices[c])
   local ns,tx=m:GetFaceNormals(f),m:GetFaceUVs(f)
   for j=1,3 do
    local n,uv=ns[j],tx[j]
    normals[n]=normals[n] or hatch:AddNormal(p.CFrame:VectorToWorldSpace(m:GetNormal(n)).Unit)
    uvs[uv]=uvs[uv] or hatch:AddUV(m:GetUV(uv))
    ns[j],tx[j]=normals[n],uvs[uv]
   end
   hatch:SetFaceNormals(t,ns) hatch:SetFaceUVs(t,tx)
  end
 end
 check(gs[154],133.091,17.392,0,76)
 check(gs[167],133.091,17.58,.958,220)
 for _,i in {154,167,161,162,159,160} do leaf(gs[i]) end
 stage("Hatch",hatch)
 for _,i in {154,167,161,162,159,160,137,166,150,93,151,140,80,165,128,126,130,127,81,136,153} do
  assert(gs[i].lo.Y>17.19 and gs[i].hi.Y<17.78)
  cut(m,gs[i])
 end
 local deck=gs[56]
 check(deck,122.865,17.155,0,12)
 local sc=p.Size/p.MeshSize
 local rel=p.CFrame-offset
 local function plate(left,right,z1,z2)
  local ids={}
  for id in deck.verts do
   local u=vs[id]
   local pos=V(if u.X< -123 then -right else -left,u.Y,if u.Z>0 then z2 else z1)
   ids[id]=m:AddVertex(rel:PointToObjectSpace(pos)/sc)
  end
  for _,f in deck.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local t=m:AddTriangle(ids[a],ids[b],ids[c])
   m:SetFaceUVs(t,m:GetFaceUVs(f))
   m:SetFaceNormals(t,m:GetFaceNormals(f))
  end
 end
 local start=-deck.hi.X
 local finish=-deck.lo.X
 plate(start,finish,deck.lo.Z,-1.229)
 plate(start,finish,1.229,deck.hi.Z)
 for _,x in {133.091,138.355,143.619} do
  plate(start,x-2.412,-1.229,1.229)
  start=x+2.412
 end
 plate(start,finish,-1.229,1.229)
 cut(m,deck)
 stage("Tender",m,p)
end

-- A worn walking surface across the coupling. Lay out the actual tread and
-- the sheet below on one UV island. Preserve the old contour at the tender.
do
 local p,m,gs,vs=load("Apron","115016728049018&version=1",727)
 check(gs[1],92.054,10.841,0,36)
 for i,g in gs do
  local center=(g.lo+g.hi)*.5
  if i>=707 and math.abs(center.Z)>1 then
   move(m,p,g,V(0,0,-1.786*math.sign(center.Z)))
  end
  if i>1 and i<707 and -center.X<90.807 and math.abs(math.abs(center.Z)-2.894)<.271 then
   cut(m,g)
   continue
  end
  local colour=m:AddColor(Color3.new(1,1,1),1)
  for _,f in g.faces do
   local uv={}
   for _,v in m:GetFaceVertices(f) do
    local u=vs[v]
    local pt=Vector2.new(512+u.Z*90,580+(-u.X-90.316)*75)
    if i>=707 then
     local group=(i-707)%7
     pt=Vector2.new(88+126*group,856)
    end
    table.insert(uv,m:AddUV(pt/1024))
   end
   m:SetFaceColors(f,{colour,colour,colour})
   m:SetFaceUVs(f,uv)
  end
 end
 stage("Apron",m,p)
end
-- Tongue-and-groove footboards with a narrow relieved shoulder and a dark sill.
-- The green locker bottoms sit over the boards, not over the aisle.
do
 local boards=assert(A:CreateEditableMesh())
 local function plank(s,j)
  local profile={{-.231,11.635},{-.231,11.737},{-.214,11.757},{.214,11.757},{.231,11.737},{.231,11.635}}
  local verts,uvs={},{}
  for i,x in {80.482,89.949} do
   local pts,tx={},{}
   for _,v in profile do
    local z=s*(3.762+.464*j)+v[1]
    table.insert(pts,boards:AddVertex(V(-x,v[2],z)*.28))
    local stripe=if s==1 then (j*5+1)%7 else j
    local u=if s==1 then 1-(i-1) else i-1
    table.insert(tx,boards:AddUV(Vector2.new(26+972*u,885+stripe*20+v[1]*39.5)/1024))
   end
   verts[i],uvs[i]=pts,tx
  end
  local function tri(a,b,c,t1,t2,t3)
   local id=boards:AddTriangle(a,b,c)
   local n=boards:AddNormal((boards:GetPosition(b)-boards:GetPosition(a)):Cross(boards:GetPosition(c)-boards:GetPosition(a)).Unit)
   boards:SetFaceUVs(id,{t1,t2,t3})
   boards:SetFaceNormals(id,{n,n,n})
  end
  local a,b,ua,ub=verts[1],verts[2],uvs[1],uvs[2]
  for k=1,#a do
   local l=k%#a+1
   tri(a[k],b[k],b[l],ua[k],ub[k],ub[l])
   tri(a[k],b[l],a[l],ua[k],ub[l],ua[l])
  end
  local tip=boards:AddUV(Vector2.new(.015,.857))
  for k=2,#a-1 do
   tri(a[1],a[k],a[k+1],tip,tip,tip)
   tri(b[1],b[k+1],b[k],tip,tip,tip)
  end
 end
 for _,s in {-1,1} do
  for j=0,6 do plank(s,j) end
 end
 stage("Flooring",boards)
end

local function fittings(name)
 local original,m,gs
 if name=="LampBrackets" then
  original,m,gs=load(name,"134067367231388&version=1",43)
  assert((original.CFrame.XVector-Vector3.xAxis).Magnitude<.001)
  assert((original.CFrame.YVector-Vector3.yAxis).Magnitude<.001)
 elseif name=="Manifold" then
  original,m,gs=load(name,"138517329960567&version=1",181)
  assert((original.CFrame.XVector-Vector3.xAxis).Magnitude<.001)
 else
  m=assert(A:CreateEditableMesh())
 end
 local colors={}
 local iron,pipe,edge,steel,dark,red="24262a","171a1e","393c41","666763","0e1114","922f24"
 local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
 local function P(x,y,z) return V(-x,y,z) end
 local function vertex(p)
  if original then p-=(original.Position-offset) end
  return m:AddVertex(p*.28)
 end
 local white=m:AddUV(if original then Vector2.new(.343,.407) else Vector2.new(.989,.989))
 local normals={}
 local function normalId(n)
  local id=normals[n]
  if not id then id=m:AddNormal(n) normals[n]=id end
  return id
 end
 local function face(a,b,c,tint,n1,n2,n3)
  local f=m:AddTriangle(a,b,c)
  local k=colors[tint] or m:AddColor(Color3.fromHex(tint),1)
  colors[tint]=k
  m:SetFaceColors(f,{k,k,k})
  if not n1 then
   local n=(m:GetPosition(b)-m:GetPosition(a)):Cross(m:GetPosition(c)-m:GetPosition(a)).Unit
   n1=normalId(n) n2=n1 n3=n1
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
    if n>6 then ns[k]=normalId(normal) end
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
 if name=="TankWell" then
  -- Rolled lips and three open throats leave one connected reservoir below.
  local function ring(x,y,w,d,r)
   local ids={}
   for corner=0,3 do
    local dx=if corner==0 or corner==3 then 1 else -1
    local dz=if corner<2 then 1 else -1
    for k=0,4 do
     local t=math.pi*.5*(corner+k/4)
     table.insert(ids,vertex(P(x,y,0)+X*((w-r)*dx+r*math.cos(t))+Z*((d-r)*dz+r*math.sin(t))))
    end
   end
   return ids
  end
  local function joint(a,b,tint)
   for i=1,#a do local j=i%#a+1 quad(a[i],b[i],b[j],a[j],tint) end
  end
  for _,x in {133.091,138.355,143.619} do
   local outside=ring(x,17.233,2.618,1.455,.324)
   local edge1=ring(x,17.34,2.618,1.455,.324)
   local edge2=ring(x,17.363,2.594,1.431,.303)
   local inner=ring(x,17.363,2.354,1.164,.241)
   local lower=ring(x,17.334,2.328,1.137,.214)
   local well=ring(x,16.829,2.328,1.137,.214)
   joint(outside,edge1,pipe)
   joint(edge1,edge2,edge)
   joint(edge2,inner,"333434")
   joint(inner,lower,"595950")
   joint(lower,well,"302c27")
   joint(well,ring(x,16.828,2.41,1.227,.204),iron)
   for _,s in {-1,1} do
    local at=P(x+1.588*s,17.35,-1.563)
    block(at,V(.333,.259,.198),"282a2e")
    block(at-Z*.12-Y*.043,V(.416,.132,.441),pipe)
    rod(at-Z*.236+Y*.033,Y,.087,.085,"535155",6)
    rod(at+Y*.139+Z*.086,X,.528,.048,"635e55",10)
   end
  end
  -- Iron water legs, baffles, angle stiffeners and stays.
  for _,s in {-1,1} do
   block(P(138.355+s*9.205,12.027,0),V(.193,10.35,8.54),"242726")
   block(P(138.355,12.027,s*4.281),V(18.421,10.35,.141),"212525")
  end
  block(P(138.355,6.959,0),V(18.434,.246,8.58),"1f201d")
  for i=0,3 do
   local x=130.459+5.264*i
   block(P(x,16.875,0),V(.227,.331,8.471),iron)
   block(P(x,16.712,0),V(.391,.072,8.471),edge)
   for _,s in {-1,1} do
    block(P(x,11.881,s*3.336),V(.117,9.692,1.783),"2c302e")
    rod(P(x,11.939,s*.991),Y,9.74,.061,"373834",8)
   end
  end
  for _,s in {-1,1} do
   block(P(138.355,16.724,s*1.37),V(16.52,.145,.132),"494239")
   for i=0,18 do rod(P(130.658+.848*i,16.687,s*1.37),Y,.116,.059,"58504a",6) end
  end
  stage(name,m)
  return
 end
 if name=="TankWater" then
  -- A shallow, continuous ripple mesh. Its weld follows the real tender %
  -- reported by StockEngineer. It descends below the floor at zero reserve.
  local prev={}
  for i=0,88 do
   local nextRow={}
   for k=0,38 do
    local x,z=129.281+i*.2062,-4.179+k*.22
    local h=.032*math.noise(x*.91,z*2.37,9.7)+.018*math.sin(x*3.4+z*4.7)+.011*math.sin(z*9.9-x)
    local j=vertex(P(x,16.372+h,z))
    nextRow[k]=j
    if i>0 and k>0 then
     quad(prev[k-1],nextRow[k-1],j,prev[k],"36484b")
    end
   end
   prev=nextRow
  end
  stage(name,m)
  return
 end
 if name=="PeepGlass" then
  for _,s in {-1,1} do
   -- Slender forward lookouts beside the boiler. Only a single thickness of glass.
   block(P(80.143,16.632,s*6.318),V(.023,3.482,1.188),"9caeb5")
  end
  stage(name,m)
  return
 end
 if name=="CabSteel" then
  for _,s in {-1,1} do
   local function q(x,y,z) return P(x,y,s*z) end
   local out=Z*s
   -- Pressed-steel forward frame, upper/lower lights and flat steel return.
   block(q(80.277,12.759,7.105),V(.279,4.207,.147),"17191d")
   block(q(80.21,16.581,6.953),V(.266,3.944,.312),"17191d")
   block(q(80.227,17.158,5.393),V(.178,4.62,.783),"181a1d")
   block(q(80.179,16.604,5.772),V(.211,3.678,.204),"141619")
   block(q(80.176,18.484,6.284),V(.213,.235,1.363),"17191c")
   block(q(80.187,14.818,6.288),V(.201,.162,1.453),"191c20")
   block(q(80.155,16.424,6.293),V(.182,.116,1.125),"17191b")
   for _,z in {5.883,6.779} do
    block(q(80.082,16.637,z),V(.064,3.483,.051),"2b2d2e")
   end
   for _,y in {14.927,16.336,16.506,18.347} do
    block(q(80.083,y,6.324),V(.064,.051,.939),"282b2c")
   end
   block(q(80.091,14.79,6.283),V(.357,.096,1.62),"222529")
   block(q(80.326,14.536,7.132),V(.205,7.387,.127),"17191d")
   for j=0,14 do rod(q(80.216,11.128+j*.499,7.105),X,.064,.047,"34373a",8) end
   for _,y in {15.18,16.495,17.866} do
    rod(q(80.025,y,6.919),Y,.228,.058,edge,10)
    block(q(80.049,y,6.896),V(.085,.143,.172),iron)
   end
   -- Close the edge of the raised platform up to the steel footwell.
   block(q(85.568,10.989,3.466),V(9.535,.081,.621),"262729")
   block(q(85.57,11.018,3.174),V(9.514,.037,.042),"393a38")
   for j=0,12 do rod(q(81.155+.73*j,11.032,3.486),Y,.025,.04,"484944",8) end
   -- Shallow conduits tucked up behind the sill. The two sides terminate
   -- independently at the twin delivery heads and the engineer's box.
   local side=if s>0 then 1 else 0
   for i=0,2+side do
    local h=9.827-.089*i
    local z=5.817+.074*i
    run(.029+.005*(i%2),if i==2 then "373332" else "202328",.242,{
     q(81.83+.344*i,10.316,z-.155),q(82.12+.344*i,h+.073,z),
     q(83.56+.125*i,h+.047,z),q(85.18,h-.066,z+.063),q(87.43,h+.024,z+.013),
     q(87.935+.073*i,h+.027,z-.013),
     if s<0 then q(88.366+.065*i,9.117-.088*i,5.402) else q(88.277+.063*i,h-.213,5.733)
    },6)
   end
   for _,x in {83.788,87.413} do
    block(q(x,9.814,6.173),V(.093,.707,.068),edge)
    block(q(x,9.476,5.988),V(.093,.053,.438),iron)
    rod(q(x,9.984,6.24),out,.117,.061,"504e49",6)
   end
   if s>0 then
    -- Amber lens in its wire guard under the rear sill.
    local pin=q(87.058,10.003,6.513)
    rod(pin+Y*.119,Y,.251,.121,pipe,10)
    rod(pin,Y,.081,.194,"36352f",12)
    rod(pin-Y*.12,Y,.19,.129,"ba7f38",12)
    rod(pin-Y*.051,Y,.047,.159,"bc924f",12)
    rod(pin-Y*.231,Y,.052,.14,pipe,10)
    for k=1,4 do
     local d=(X*math.cos(k*math.pi/2+.31)+Z*math.sin(k*math.pi/2+.31))*.147
     rod(pin+d-Y*.123,Y,.241,.011,"393931",5)
    end
    -- Two branch lines into the rear pipe block and the bracket underneath.
    run(.056,pipe,.187,{q(88.334,8.671,5.282),q(88.37,8.074,5.509),q(88.53,8.003,5.574),
     q(88.58,7.44,5.57),q(89.296,6.3,5.326),q(89.336,6.17,4.671)},8)
    for j=-1,1,2 do rod(q(88.64+.436*j,9.853,5.902),out,.106,.068,"504e47",6) end
    rod(q(88.64,9.09,5.973),out,.045,.109,"121318",10)
    block(q(88.64,10.055,5.31),V(1.386,.085,1.411),edge)
   else
    -- Mount the twin-head casting from both sides with short stays.
    for _,x in {85.26,86.82} do
     block(q(x,9.688,5.544),V(.284,.664,.241),pipe)
     block(q(x,9.934,5.545),V(.462,.156,.496),edge)
     rod(q(x,9.708,5.711),out,.091,.069,"5b5954",6)
    end
    run(.044,pipe,.156,{q(83.55,8.252,5.758),q(83.79,7.921,6.021),q(84.621,7.692,6.024),
     q(85.34,7.797,6.023),q(86.041,8.021,6.098)},8)
   end
   -- Raised seat plank nosing and its inboard return.
   block(q(85.21,11.597,3.532),V(9.452,.089,.062),"2c2c29")
   block(q(85.211,11.295,3.549),V(9.443,.609,.046),"1b1e1d")
   for i=0,12 do rod(q(80.693+.73*i,11.469,3.514),out,.041,.039,"454540",6) end
   -- The little scoops below the numerals are opposite hands. One flap
   -- stands open into the airstream, the other lies against the box.
   local x,y=83.155,11.686
   local z=7.308
   block(q(x,y,7.232),V(.739,.667,.034),"07080a")
   for _,dy in {-.327,.327} do
    block(q(x,y+dy,z),V(.792,.048,.197),"22252a")
   end
   for _,dx in {-.37,.37} do block(q(x+dx,y,z),V(.047,.667,.189),"202326") end
   rod(q(x+.395,y,7.407),Y,.713,.038,"2b2e33",10)
   if s==1 then
    block(q(x-.012,y-.211,7.336),V(.552,.056,.146),"484541")
    block(q(x-.063,y-.155,7.30),V(.343,.053,.092),"5c5650",CFrame.Angles(0,0,.127))
    local phi=.962
    local rx=x+.39-.378*math.cos(phi)
    local rz=7.404+.378*math.sin(phi)
    block(q(rx,y,rz),V(.764,.701,.051),"202327",CFrame.Angles(0,-phi,0))
    block(q(rx,y,rz)+V(-math.sin(phi)*.03,0,math.cos(phi)*.03),V(.677,.617,.026),"191c20",CFrame.Angles(0,-phi,0))
   else
    block(q(x,y,7.416),V(.775,.688,.048),"2c2e31")
    block(q(x,y,7.443),V(.702,.612,.021),"303234")
    for _,h in {-.265,.265} do rod(q(x-.323,y+h,7.454),out,.042,.022,"444341",8) end
   end
   for _,h in {-.266,.266} do rod(q(x+.398,y+h,7.41),Y,.146,.054,iron,10) end
  end
  stage(name,m)
  return
 end
 -- Use one hanging span from the cab return to the tender fitting on each side.
 -- Sample at uniform arc length so neighboring links interlock at the low point too.
 if name=="SafetyChain" then
  local src=e.NKP_SafetyChain
  assert(src.MeshId=="rbxassetid://127918398762205" and e["Rear chain links"].MeshId==src.MeshId)
  local function hanging(t)
   return P(90.73+3.167*t,13.934-.11*t-4*.519*t*(1-t),6.56-.718*t)
  end
  local samples={[0]=0}
  local length=0
  for i=1,160 do
   length+=(hanging(i/160)-hanging((i-1)/160)).Magnitude
   samples[i]=length
  end
  local pitch=length/14
  for i=1,14 do
   local target=(i-.5)*pitch
   local j=1
   while samples[j]<target do j+=1 end
   local t=(j-1+(target-samples[j-1])/(samples[j]-samples[j-1]))/160
   for _,s in {-1,1} do
    local mirror=V(1,1,s)
    local u=(hanging(t+.001)-hanging(t-.001)).Unit*mirror
    local z=u:Cross(Y).Unit
    local h=z:Cross(u)
    local ang=i*math.pi/2+.122*math.sin(i*7.944)
    local v=z*math.cos(ang)+h*math.sin(ang)
    local c=hanging(t)*mirror
    local path={}
    for k=0,14 do
     local a=math.pi*k/7
     table.insert(path,c+u*(math.cos(a)*(pitch*.5+.0315))+v*(math.sin(a)*.099))
    end
    sweep(path,.029,"343434",6,true)
   end
  end
  -- Weight the two chain runs separately. All pivots are in the part's local frame.
  local bones={}
  for _,s in {-1,1} do
   local side=if s<0 then "L" else "R"
   bones[s]={}
   for k=0,8 do
    bones[s][k]=m:AddBone({Name="Span"..side..k,CFrame=CFrame.identity,Virtual=false})
   end
  end
  for _,id in m:GetVertices() do
   local v=m:GetPosition(id)/.28
   local u=math.clamp((-v.X-90.73)/3.167,0,1)*8
   local i=math.min(7,math.floor(u))
   local row=bones[math.sign(v.Z)]
   m:SetVertexBones(id,{row[i],row[i+1]})
   m:SetVertexBoneWeights(id,{1-(u-i),u-i})
  end
  stage(name,m)
  assert(#m:GetBones()==18 and items[name].part.HasSkinnedMesh)
  items[name].old=src.MeshId
  return
 end
 if name=="LampBrackets" then
  -- Remove the earlier tube stubs behind the lamps. They stopped in space
  -- short of the new loom. Keep the reflector supports and their fasteners.
  for _,i in {31,42} do check(gs[i],20.1586,15.6544,nil,188) cut(m,gs[i]) end
  check(gs[43],20.2219,18.7076,.968,108)
  cut(m,gs[43])
  -- Clamped three-way union, compression cap and rear entry to the lower lamp.
  local box=P(19.722,16.865,-2.283)
  rod(box,X,.124,.131,"202226",12)
  rod(box+X*.066,X,.039,.125,"303135",12)
  rod(box+X*.084,X,.021,.075,"191a1c",12)
  rod(box+X*.104,X,.039,.036,"57544b",6)
  local gland=P(19.423,15.75,-1.043)
  rod(gland,Z,.226,.077,"2d2d2b",12)
  rod(gland-Z*.078,Z,.066,.09,"524b40",6)
  rod(gland+Z*.026,Z,.053,.118,"202123",12)
  stage(name,m,original)
  return
 end
 if name=="Manifold" then
  -- Each small stop wheel has a central boss, three cast arms and openings
  -- between the inner hoop and the serrated outer grip. Keep its original spindle.
  local function valve(c,r,count,angle)
   local function ray(a) return Y*math.cos(a)+Z*math.sin(a) end
   local function rim(radius,dia,start,amp,tint)
    local path={}
    for i=0,2*count do
     table.insert(path,c+ray(angle+math.pi*i/count)*(radius+amp*(i%2))+start*X)
    end
    sweep(path,dia,tint,5,true)
   end
   rim(.704*r,.078*r,.018*r,0,"a42f22")
   rim(.967*r,.081*r,0,.035*r,"bf3b28")
   for i=1,count do
    local a=angle+2*math.pi*i/count
    local d=ray(a)
    rod(c+d*(.839*r),d,.243*r,.053*r,"ab3124",5)
   end
   for i=0,2 do
    local a=angle+2*math.pi*i/3
    local d=ray(a)
    rod(c+d*(.429*r)-X*(.036*r),d+X*.13,.59*r,.101*r,"a53126",6)
   end
   rod(c-X*(.075*r),X,.318*r,.247*r,"91281d",12)
  end
  for j,pair in {{8,.205},{18,.194},{26,.205},{36,.194},{44,.205},{54,.194},{62,.187},{70,.187},
    {91,.265},{101,.238},{111,.188},{121,.183},{151,.157},{161,.157},{171,.19},{180,.194}} do
   local k,r=unpack(pair)
   local g=gs[k]
   assert(#g.faces==432 and math.abs((g.hi.Z-g.lo.Z)-2.196*r)<.003)
   for id=k-4,k do
    assert(id==k or #gs[id].faces==20)
    cut(m,gs[id])
   end
   local pos=(gs[k-6].lo+gs[k-6].hi)*.5+X*.055
   valve(pos,r,if r>.22 then 15 else 12,j*.268)
   m:RemoveUnused()
  end
  -- The drain by the stoker cabinet and the feed disappearing through the deck.
  run(.065,iron,.29,{P(83.694,12.435,-3.775),P(84.427,12.435,-3.775),P(84.427,10.986,-3.775)},9)
  rod(P(84.427,11.923,-3.775),Y,.154,.104,edge,8)
  local inlet=P(84.27,11.782,-4.98)
  rod(inlet,Y,.06,.253,edge,16)
  rod(inlet+Y*.076,Y,.118,.154,iron,12)
  for i=1,4 do
   local a=math.pi*.5*i
   rod(inlet+Y*.043+(X*math.cos(a)+Z*math.sin(a))*.198,Y,.04,.032,steel,6)
  end
  for _,height in {12.07,13.21} do
   rod(P(84.27,height,-4.98),Y,.142,.149,edge,12)
   rod(P(84.27,height+.06,-4.98),Y,.069,.171,"4c4740",8)
  end
  -- Angled union, shutoff spindle and inspection dial.
  rod(P(84.28,14.37,-5.51),Y,.153,.152,edge,10)
  rod(P(84.285,15.33,-5.51),Y,.145,.153,edge,10)
  local facePos=P(84.626,14.94,-5.3)
  for i=-10,10 do
   local a=i*math.pi/14
   local d=Y*math.cos(a)+Z*math.sin(a)
   local len=if i%5==0 then .042 else .023
   rod(facePos+d*(.15-len/2),d,len,.0055,pipe,4)
  end
  rod(facePos-X*.018,X,.033,.018,iron,10)
  for _,y in {14.696,15.184} do
   for _,z in {-5.583,-5.017} do rod(P(84.56,y,z),X,.043,.031,steel,6) end
  end
  run(.027,"775538",.091,{P(84.22,15.16,-5.49),P(84.17,15.36,-5.9),P(84.20,15.036,-5.93),P(84.34,14.95,-5.59)},8)
  -- Attach the red pull to the side lining and give the gauge bracket a return.
  for _,y in {14.09,13.75} do
   rod(P(84.29,y,-6.69),Z,.181,.071,red,8)
   rod(P(84.29,y,-6.738),Z,.047,.098,"66241b",10)
  end
  block(P(84.196,15.175,-4.605),V(.078,.174,.874),iron)
  rod(P(84.263,15.175,-4.96),X,.069,.059,steel,6)
  -- Low, ribbed boot rest in the cleared space. Leave room for the service access below.
  local plate=P(85.613,11.841,-5.16)
  block(plate,V(1.476,.165,2.185),"282827")
  block(plate+Y*.097,V(1.513,.061,2.236),"494744")
  for j=-6,6 do
   block(plate+Y*.138+X*(j*.107),V(.038,.028,2.161),"5d574c")
  end
  for _,s in {-1,1} do for _,k in {-1,1} do
   rod(plate+V(.702*s,.138,k*.996),Y,.036,.037,"837a6c",6)
  end end
  stage(name,m,original)
  assert(#m:GetFaces()<=20000)
  return
 end
 -- Handwheels at the upper fireman's stop valve and the forward pump.
 local function wheel(c,d,r)
  local u=(Y-d*Y:Dot(d)).Unit
  local v=d:Cross(u)
  local bright="982f21"
  hoop(c,u,v,r,.033,red,24)
  for i=1,6 do
   local theta=i*math.pi/3
   local ray=u*math.cos(theta)+v*math.sin(theta)
   rod(c+ray*(r*.51),ray,r,.018,bright,6)
  end
  rod(c,d,.104,.078,red,12)
  rod(c+d*.064,d,.053,.048,"83735e",6)
  rod(c-d*.126,d,.215,.047,"6c5b46",10)
  rod(c-d*.199,d,.12,.088,edge,8)
 end
 local dc=V(.92,.12,-.34).Unit
 local tap=P(29.802,16.475,-5.61)
 rod(tap+dc*.157,dc,.38,.122,"534c45",10)
 rod(tap+dc*.315,dc,.117,.143,"574e44",6)
 wheel(tap+dc*.535,dc,.281)
 for _,h in {16.27,16.72,17.079} do rod(P(29.80,h,-5.61),Y,.083,.111,"463e35",8) end
 local d=V(.883,.364,-.296).Unit
 run(.101,pipe,.17,{P(19.46,10.195,2.33),P(18.91,10.195,2.33),P(18.91,10.46,2.33),P(18.91,10.46,1.92)},8)
 local elbow=P(18.91,10.46,1.92)
 rod(elbow,Z,.347,.139,iron,10)
 rod(elbow-.12*Z,Z,.125,.159,edge,6)
 rod(elbow+d*.175,d,.393,.121,"453d35",8)
 wheel(elbow+d*.386,d,.21)
 -- New wraparound rails fasten to the ladder stringer above the pilot deck.
 -- One bent pipe at each side with turned-in ends and bolted ears.
 for _,s in {-1,1} do
  local function q(x,y,z) return P(x,y,z*s) end
  local out=Z*s
  run(.069,"17191c",.36,{
   q(21.79,12.693,6.455),q(21.79,12.693,6.75),q(20.486,12.693,6.75),
   q(17.086,7.967,6.75),q(16.853,7.474,6.75),q(16.906,7.113,6.75),
   q(17.112,6.978,6.75),q(17.736,6.978,6.75),q(17.736,6.978,6.453)},12)
  for _,xy in {{21.79,12.693},{17.736,6.978}} do
   local x,y=unpack(xy)
   local c=q(x,y,6.449)
   block(c,V(.448,.18,.062),"24272a")
   for _,v in {-1,1} do rod(c+out*.048+X*v*.156,out,.078,.058,"46453e",6) end
   rod(c+out*.066,out,.146,.092,iron,10)
   rod(c+out*.129,out,.051,.095,"363638",10)
  end
  -- Flag staffs are now 1.52 studs aft on the shell with independent feet.
  local seat=q(23.0514,18.875,4.181)
  local rad=V(0,.593,.8054*s)
  rod(seat,rad,.085,.239,iron,20)
  for _,j in {-1,1} do rod(seat+X*.174*j+rad*.052,rad,.073,.045,edge,6) end
  run(.083,pipe,.176,{q(23.0514,18.87,4.12),q(23.0514,18.997,4.389),
   q(23.0514,18.918,4.666),q(23.0514,18.918,5.715)},10)
  sweep({q(23.0514,18.538,4.264),q(23.0514,18.914,5.347)},.049,iron,8)
  rod(q(23.0514,18.92,4.578),Z,.093,.109,edge,10)
  -- Take the feed from the gland under each large number board and dress
  -- it down the support to the rear of the marker, with a service loop.
  run(.037,"17181a",.142,{q(20.98,20.792,3.487),q(20.98,20.422,3.487),
   q(21.05,20.23,3.61),q(21.307,19.945,3.773),q(21.54,19.871,3.87),
   q(21.678,19.942,3.876),q(21.678,20.118,3.876),q(21.678,20.118,3.739),
   q(21.678,19.592,3.739),q(21.678,19.592,3.91)},8)
  rod(q(20.98,20.709,3.487),Y,.131,.073,iron,10)
  rod(q(20.98,20.644,3.487),Y,.059,.082,"474238",6)
  rod(q(21.089,20.189,3.638),V(-.257,-.285,.16*s),.061,.052,"474641",8)
 end
 -- Loop the flexible supply clear of the hinge straps and terminate it at the housings.
 run(.037,pipe,.24,{P(20.71,20.805,-2.86),P(20.71,19.91,-2.86),P(20.42,19.05,-2.615),
  P(20.17,18.72,-2.42),P(19.87,17.45,-2.38),P(19.61,16.42,-2.21),
  P(19.41,15.68,-1.94),P(19.42,15.57,-1.32),P(19.42,15.76,-1.08)},8)
 run(.031,"282a2a",.175,{P(19.722,16.865,-2.283),P(20.26,17.64,-1.73),
  P(19.8,18.25,-1.59),P(19.6,18.25,-.902)},8)
 rod(P(19.722,16.865,-2.283),V(-.25,1,-.16),.156,.066,edge,8)
 rod(P(19.6,18.25,-1.022),Z,.18,.072,edge,8)
 rod(P(19.6,18.25,-1.104),Z,.065,.084,"665544",6)
 rod(P(19.42,15.64,-1.238),V(0,.56,.83),.171,.069,edge,8)
 rod(P(20.71,20.625,-2.86),Y,.163,.09,iron,8)
 for _,q in {P(19.87,17.45,-2.38),P(19.61,16.42,-2.21)} do
  rod(q,V(-.25,1,-.16),.078,.058,edge,8)
 end
 -- The stanchions follow the normal of the sloped compressor covers.
 local axis=V(.529,1,0).Unit
 local foot=P(18.602,10.781,0)
 local rail=foot+axis*.769
 rod(rail,Z,7.98,.069,pipe,16)
 for _,s in {-1,1} do
  local z=Z*(s*3.785)
  rod(rail+z,Z,.167,.097,iron,12)
  rod(rail+Z*s*3.989,Z,.026,.07,iron,12)
  rod(foot+z+axis*.375,axis,.788,.068,pipe,12)
  rod(foot+z+axis*.018,axis,.067,.156,iron,14)
  rod(foot+z+axis*.063,axis,.067,.096,pipe,12)
 end
 -- Full-length sheet boxes, inside the walk and just aft of the front handrail.
 -- The inner face dies into the barrel. The service pipe rises through the open top.
 local f,r,base,top,z=22.408,26.169,13.222,14.858,6.26
 for _,s in {-1,1} do
  local x,w,h=(f+r)/2,r-f,top-base
  block(P(x,(base+top)/2,z*s),V(w,h,.057),"212328")
  block(P(x,base+.036,5.456*s),V(w,.073,1.56),dark)
  for _,endX in {f+.03,r-.03} do
   block(P(endX,(base+top)/2,5.40*s),V(.06,h,1.66),"1c1e21")
   block(P(endX,top+.006,5.723*s),V(.081,.042,1.021),"343537")
  end
  block(P(x,top+.006,z*s),V(w+.024,.047,.089),"323337")
  block(P(x,(base+top-.055)/2,5.18*s),V(w-.12,h-.055,.041),"14171b")
  for _,endX in {f+.149,r-.149} do
   for _,y in {base+.154,top-.156} do
    rod(P(endX,y,s*(z+.035)),Z,.027,.044,"36383a",8)
   end
  end
  for _,loc in {f+.38,x,r-.38} do
   rod(P(loc,top+.035,s*5.174),Y,.095,.054,"393938",6)
   block(P(loc,top-.045,s*5.135),V(.098,.174,.201),"232527")
  end
 end
 stage("SmokeboxFittings",m)
end
fittings("Manifold")
fittings("LampBrackets")
fittings("SafetyChain")
fittings("SmokeboxFittings")
fittings("CabSteel")
fittings("PeepGlass")
fittings("TankWell")
fittings("TankWater")
return items
