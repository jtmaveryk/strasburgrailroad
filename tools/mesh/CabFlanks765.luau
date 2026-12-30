-- Studio Edit only. Build rear cab, compressor and tank assets for Rail Drive 765 without changing the template.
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
assert(e:GetAttribute("NKP765BellMount")==1)
do
 local p,m,g,vs=original("Casting","85763805690213",238)
 -- The bottom of each upright used to belong to the compressor mesh,
 -- with a different UV and coplanar edges. Continue the original casting.
 for i=91,92 do
  check(g[i],22.784,10.071,nil,12)
  for id in g[i].verts do
   local v=vs[id]
   if v.Y<8 then m:SetPosition(id,position(p,V(v.X,6.235,v.Z))) end
  end
 end
 stage("Casting",m,p)
end
do
 local p,m,g=original("AirPumps","121216713757732",200)
 for _,i in {144,146} do check(g[i],22.784,6.881,nil,12) cut(m,g[i]) end
 for _,i in {138,140} do
  check(g[i],22.764,8.846,nil,12)
  move(m,p,g[i],V(0,.216,0))
  assert(g[i].lo.Y+.216>8.836+.09)
 end
 stage("AirPumps",m,p)
end
do
 local p,m,g,vs=original("Backhead","137074344387576",169)
 local n=0
 for _,k in g do
  local c=(k.hi+k.lo)/2
  if c.X< -87.16 and c.Y>11.5 and c.Y<14 and math.abs(c.Z)>3 and math.abs(c.Z)<6 then
   for id in k.verts do
    local v=vs[id]
    m:SetPosition(id,position(p,V(-88.535+(v.X+88.38)*.66,v.Y,v.Z)))
   end
   n+=1
  end
 end
 assert(n==22,n)
 -- Duplicate the complete front leather shells and rolled welts. The old
 -- rear cushions have a missing corner where the seatback used to pass.
 for _,i in {17,27,33,157} do cut(m,g[i]) end
 for _,i in {10,16,36,86} do
  local k=g[i]
  local ids={}
  for id in k.verts do
   local v=vs[id]
   ids[id]=m:AddVertex(position(p,V(-88.535+(v.X+85.658)*1.044,v.Y,v.Z)))
  end
  for _,f in k.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   local j=m:AddTriangle(ids[a],ids[b],ids[c])
   m:SetFaceUVs(j,m:GetFaceUVs(f))
   m:SetFaceNormals(j,m:GetFaceNormals(f))
   local colors=m:GetFaceColors(f)
   if #colors==3 then m:SetFaceColors(j,colors) end
  end
 end
 stage("Backhead",m,p)
end
do
 local p,m,g,vs=original("CabReturns","89469329319524",129)
 -- Carry the entire lintel section down both jambs. The external rolled
 -- return and grab irons stay in place. The pipe is inside the wall.
 local function face(a,b,c,shade)
  local function at(v) return m:AddVertex(position(p,v)) end
  local j=m:AddTriangle(at(a),at(b),at(c))
  local normal=m:AddNormal(p.CFrame:VectorToObjectSpace((b-a):Cross(c-a).Unit))
  local color=m:AddColor(Color3.fromHex(shade),1)
  m:SetFaceNormals(j,{normal,normal,normal})
  m:SetFaceColors(j,{color,color,color})
 end
 local function quad(a,b,c,d,shade,s)
  if s==1 then face(a,b,c,shade) face(a,c,d,shade)
  else face(a,c,b,shade) face(a,d,c,shade) end
 end
 for _,s in {-1,1} do
  local k=if s<0 then 0 else 51
  cut(m,g[if s<0 then 128 else 129])
  cut(m,g[25+k]) cut(m,g[26+k])
  local x,lo,hi=-89.711,10.794,18.225
  local z=3.518*s
  local a,b,c,d=V(x,lo,z),V(x,hi,z),V(x,hi,s*7.122),V(x,lo,s*7.122)
  quad(a,b,c,d,"171b20",s)
  local e1,f=V(-90.598,lo,z),V(-90.598,hi,z)
  quad(e1,f,b,a,"20252b",s)
  quad(e1,V(-90.598,lo,3.557*s),V(-90.598,hi,3.557*s),f,"161a20",s)
  quad(a,d,V(-90.598,lo,6.85*s),e1,"14181d",s)
  for id in g[27+k].verts do
   local v=vs[id]
   m:SetPosition(id,position(p,V(math.max(v.X,-90.598),v.Y,if math.abs(v.Z)<4 then z else v.Z)))
  end
 end
 stage("CabReturns",m,p)
end
do
 local p,m,g,vs=original("Roof","71700599349660",136)
 -- Align the lower tangent of the overhang with the outer wall. Blend
 -- into the existing roof crown, preserving the top length and gutters.
 for id,v in vs do
  if v.X< -89.71 and v.Y<20.62 then
   local t=math.clamp((v.Y-18.30)/2.32,0,1)
   local reach=math.clamp((-v.X-89.71)/.132,0,1)
   local x=v.X-.634*reach*(1-t*t*(3-2*t))
   m:SetPosition(id,position(p,V(x,v.Y,v.Z)))
  end
 end
 -- Keep the transverse rivet rows straight as the rear edge extends.
 for _,f in g[33].faces do
  local ids=m:GetFaceVertices(f)
  local uvs=m:GetFaceUVs(f)
  local changed=false
  for i,id in ids do
   local v=vs[id]
   local u=m:GetUV(uvs[i])*2048
   if v.X< -89.71 and v.Y<20.62 and u.X>1300 and u.Y>=955 then
    local x=((p.CFrame-offset)*(m:GetPosition(id)*(p.Size/p.MeshSize))).X
    uvs[i]=m:AddUV((u+Vector2.new((v.X-x)*33.02,0))/2048)
    changed=true
   end
  end
  if changed then m:SetFaceUVs(f,uvs) end
 end
 stage("Roof",m,p)
end
do
 local p,m,g=original("TankDetails","131060023151956",31)
 for _,i in {21,24,27,28,29,31} do cut(m,g[i]) end
 stage("TankDetails",m,p)
 local skin=A:CreateEditableMesh()
 -- One continuous projection per flank, split only at the atlas fold.
 for _,s in {-1,1} do
  local normal=skin:AddNormal(V(0,0,s))
  for k=0,1 do
   local function v(u,h)
    local x=-122.818+s*(k+u-1)*27.967
    local vertex=skin:AddVertex(V(x,17.131-10.371*h,7.311*s)*.28)
    local uv=skin:AddUV(Vector2.new(12+1000*u,70+371*h+k*512)/1024)
    return {vertex,uv}
   end
   local function face(a,b,c)
    local j=skin:AddTriangle(a[1],b[1],c[1])
    skin:SetFaceNormals(j,{normal,normal,normal})
    skin:SetFaceUVs(j,{a[2],b[2],c[2]})
   end
   local a,b,c,d=v(0,0),v(0,1),v(1,1),v(1,0)
   face(a,b,c) face(a,c,d)
  end
 end
 stage("TankSkin",skin)
end
return items
