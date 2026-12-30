-- Studio Edit only. Build cab layout and trim assets for Rail Drive 765 without changing the template.
local A=game:GetService("AssetService")
assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190)
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local e=(game.ServerStorage.RailroadStock:FindFirstChild("765") or workspace["765"])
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
 items[n]={faces=#m:GetFaces(),part=part,mesh=m,cf=cf,size=size,old=if p then p.MeshId else nil}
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

local function position(p,u) return (p.CFrame-offset):PointToObjectSpace(u)/(p.Size/p.MeshSize) end
local function original(n,id,count) return load(n,id.."&version=1",count) end


-- Use the existing dark deck finish. Each head stands just above the tank skin.
do
 local p,m,g=original("TankHardware","95556674338005",233)
 local uv=m:AddUV(Vector2.new(1650,110)/2048)
 local function vertex(v,n)
  return {m:AddVertex(position(p,v)),m:AddNormal(p.CFrame:VectorToObjectSpace(n))}
 end
 local function face(a,b,c)
  local f=m:AddTriangle(a[1],b[1],c[1])
  m:SetFaceUVs(f,{uv,uv,uv})
  m:SetFaceNormals(f,{a[2],b[2],c[2]})
 end
 local up=V(0,1,0)
 local function head(x,z)
  local base=V(x,17.241,z)
  local top=vertex(base+up*.047,up)
  local lo,hi={},{}
  for j=1,8 do
   local a=j*math.pi/4
   local out=V(math.cos(a),0,-math.sin(a))
   lo[j]=vertex(base+out*.070,(out+up*.18).Unit)
   hi[j]=vertex(base+out*.052+up*.034,(out*.56+up).Unit)
  end
  for j=1,8 do
   local k=j%8+1
   face(lo[j],lo[k],hi[k]) face(lo[j],hi[k],hi[j]) face(hi[j],hi[k],top)
  end
 end
 for i=219,228 do
  local k=g[i]
  assert(math.abs(k.lo.Y-17.249)<.002 and k.hi.Y-k.lo.Y<.001)
  cut(m,k)
 end
 for _,s in {-1,1} do
  for _,z in {2.027,6.76} do
   for j=0,36 do head(-148.748+j*.603,s*z) end
  end
  for _,x in {-148.748,-139.706,-130.45} do
   for j=1,7 do head(x,s*(2.027+j*4.733/8)) end
  end
 end
 stage("TankHardware",m,p)
end
do
 local p,m,g,vs=load("Walks","103910756842453",59)
 -- Carry the tread right up to the cab. Spread the extra UV length over
 -- the last few repeats, leaving all forward fixtures in place.
 for _,i in {7,8,54,59} do
  local k=g[i]
  assert(math.abs(k.lo.X+79.338)<.004)
  for id in k.verts do
   local v=vs[id]
   local amount=if i<=8 then (if v.X< -79.3 then 1 else 0) else math.clamp((k.hi.X-v.X)/(k.hi.X-k.lo.X),0,1)
   m:SetPosition(id,position(p,v-V(.848*amount,0,0)))
  end
 end
 stage("Walks",m,p)
end
do
 local p,m,g,vs=original("CabSteel","109210841437298",196)
 local pivot=V(-83.55,11.686,7.407)
 local rot=CFrame.Angles(0,math.rad(31.1),0)
 for _,i in {193,194} do
  local k=g[i]
  assert(k.hi.Z>8)
  for id in k.verts do m:SetPosition(id,position(p,pivot+rot*(vs[id]-pivot))) end
  for _,f in k.faces do
   local ns={}
   for j,r in m:GetFaceNormals(f) do
    ns[j]=m:AddNormal(p.CFrame:VectorToObjectSpace(rot*p.CFrame:VectorToWorldSpace(m:GetNormal(r))))
   end
   m:SetFaceNormals(f,ns)
  end
 end
 stage("CabSteel",m,p)
end
do
 local p,m,g=original("CabReturns","101525596147200",122)
 local white=m:AddColor(Color3.fromHex("f1f4ef"),1)
 local function face(a,b,c,na,nb,nc)
  if (b-a):Cross(c-a):Dot(na)<0 then b,c,nb,nc=c,b,nc,nb end
  local f=m:AddTriangle(m:AddVertex(position(p,a)),m:AddVertex(position(p,b)),m:AddVertex(position(p,c)))
  m:SetFaceNormals(f,{m:AddNormal(na),m:AddNormal(nb),m:AddNormal(nc)})
  m:SetFaceColors(f,{white,white,white})
 end
 local function quad(a,b,c,d,n,t)
  t=t or n
  face(a,b,c,n,t,t) face(a,c,d,n,t,n)
 end
 local up=V(0,1,0)
 for _,s in {-1,1} do
  local old=g[if s==1 then 77 else 25]
  assert(#old.faces==66 and old.hi.X< -89.92)
  cut(m,old)
  local prev
  local function section(x,z,n)
   local a=V(x,10.797,s*z)
   local b=a+up*.153
   local c,d=b-n*.189,a-n*.189
   if prev then
    local u,v,w,r,t=unpack(prev)
    quad(u,a,b,v,t,n) quad(r,d,c,w,-t,-n)
    quad(v,b,c,w,up) quad(u,a,d,r,-up)
   end
   prev={a,b,c,d,n}
  end
  section(-89.932,7.301,V(0,0,s))
  for j=0,20 do
   local a=j*math.pi/40
   section(-90.19-.458*math.sin(a),6.843+.458*math.cos(a),V(-math.sin(a),0,s*math.cos(a)))
  end
  section(-90.648,3.557,V(-1,0,0))
  quad(prev[1],prev[2],prev[3],prev[4],V(0,0,-s))
 end
 stage("CabReturns",m,p)
end

local bank=V(-.745,0,0)
local seat=V(-.465,0,0)
local back=seat-V(.333,0,0)
local function shift(p,m,g,indices,d)
 for _,i in indices do move(m,p,g[i],d) end
end
do
 local p,m,g=original("Backhead","80410410745530",169)
 check(g[10],85.809,13.523,4.619)
 for i,k in g do
  local u=(k.lo+k.hi)*.5
  if u.X< -84.75 and u.X> -87.16 and u.Y>11.6 and u.Y<16.3 and math.abs(u.Z)>3 and math.abs(u.Z)<6 then
   local upright=u.Y>13.90 or i==12 or i==51 or i==37 or i==86
   move(m,p,k,if upright then back else seat)
  end
 end
 shift(p,m,g,{45,49,61,67},bank)
 stage("Backhead",m,p)
end
do
 local p,m,g=original("CabPipes","133718705218988",127)
 shift(p,m,g,{4,5,6,20,21,22,23,32,39,45,46,47,49,50,51,52},back)
 shift(p,m,g,{9,10,12,16,29,41,44,65,71,72,76,88,98},bank)
 stage("CabPipes",m,p)
end
do
 local p,m,g=original("Instruments","95945564109591",42)
 check(g[40],81.864,17.694,5.368,2)
 -- Eliminate both the lettering and its placard.
 cut(m,g[15]) cut(m,g[40])
 for i,k in g do
  if i~=15 and i~=40 and k.lo.Z>4 then move(m,p,k,bank) end
 end
 stage("Instruments",m,p)
end
do
 local p,m,g=original("Service","93472284978427",201)
 -- Remove each diagonal switch with its axle, nut, projecting stem and boss.
 for _,row in {{28,52,57,63,76,197},{65,87,86,99,111,201},{101,108,118,119,133,196}} do
  for _,i in row do
   local k=g[i]
   assert(k.lo.Z>2.70 and k.hi.Z<3.24 and k.lo.Y>17.15)
   cut(m,k)
  end
 end
 shift(p,m,g,{4,5,13,16,34,35,36,58,70,80,100,135,140,141},bank)
 stage("Service",m,p)
end
do
 local p,m,g=original("BackheadFittings","87955602935865",126)
 for i=1,48 do move(m,p,g[i],bank) end
 stage("BackheadFittings",m,p)
end
do
 local p,m,g=original("CabDetail","108849546603753",167)
 shift(p,m,g,{4,20,29,30,33,38,52,68,70,80,109,114,134},bank)
 stage("CabDetail",m,p)
end
do
 local p,m,g=original("Manifold","136171506146780",461)
 for _,k in g do
  if k.lo.Z>5 and k.lo.Y>15.7 and k.hi.Y<16.2 then move(m,p,k,bank) end
 end
 stage("Manifold",m,p)
end
do
 local p,m,g=original("DialTrim","99338035072635",37)
 for _,k in g do if k.lo.Z>4 then move(m,p,k,bank) end end
 stage("DialTrim",m,p)
end
return items
