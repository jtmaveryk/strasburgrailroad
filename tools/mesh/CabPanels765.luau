-- Studio Edit only. Build cab, firebox and water deck assets for Rail Drive 765 without changing the template.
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
assert(e:GetAttribute("NKP765CabFlanks")==1)
do
 -- Clear the old supports and fasteners that project into the gangway.
 local p,m,g=original("Casting","126178642010656",238)
 -- Recess the old square corner posts inside the rolled exterior.
 for _,i in {11,12} do move(m,p,g[i],V(0,0,if i==11 then .15 else -.15)) end
 for _,i in {14,15} do check(g[i],87.008,11.108,nil,12) cut(m,g[i]) end
 stage("Casting",m,p)
 local p,m,g=original("AirPumps","91078227850024",198)
 for _,i in {1,2,3,4} do check(g[i],83.438,12.061,nil,20) cut(m,g[i]) end
 for _,i in {19,20,21,24} do check(g[i],83.948,10.994,nil,20) cut(m,g[i]) end
 stage("AirPumps",m,p)
end
do
 local p,m,g,vs=original("Backhead","94023864602876",169)
 -- Extend the front cushion behind the knees and the rear one to the wall.
 -- Keep the rolled edges, hinges, fasteners and leg space between seats.
 local wall=-89.711
 for i,k in g do
  local c=(k.hi+k.lo)*.5
  if math.abs(c.Z)>3 and math.abs(c.Z)<6 and c.Y>11.6 and c.Y<16.3 and c.X< -84.75 then
   local rear=c.X< -87.16
   local base=i==36 or i==145
   for id in k.verts do
    local v=vs[id]
    local dx
    if rear then
     local reach=if base then wall-k.lo.X else wall+89.358
     dx=reach*math.clamp((-v.X-88.12)/.92,0,1)
    else
     dx=if c.Y>13.90 or i==12 or i==51 or i==37 or i==86 then -.049 else -.31+.318*math.clamp((v.X+86.0)/.82,0,1)
    end
    m:SetPosition(id,position(p,v+V(dx,0,0)))
   end
  end
 end
 stage("Backhead",m,p)
end
do
 local p,m,g,vs=original("Lining","115125680551621",238)
 -- Set the bottom boards of the roof lining inside the outer steel.
 for _,k in g do
  if k.hi.X-k.lo.X>8 and k.lo.Y>18.2 and k.lo.Y<19.32 then
   for id in k.verts do
    local v=vs[id]
    local z=math.sign(v.Z)*math.min(7.16,math.abs(v.Z)-.078*math.clamp((19.1-v.Y)/.5,0,1))
    m:SetPosition(id,position(p,V(v.X,v.Y,z)))
   end
  end
 end
 stage("Lining",m,p)
end

do
 local p,m,g,vs=original("SheetMetal","138881811847110",60)
 local cp,cm,cg,cv=original("CabReturns","102344872351736",125)
 -- Both sides, turns and rear face use the same mesh, UV atlas and finish.
 local function vert(v,n,u,h)
  local id=m:AddVertex(position(p,v))
  return {id,m:AddNormal(p.CFrame:VectorToObjectSpace(n)),m:AddUV(Vector2.new(u,h)/2048),v,n}
 end
 local function tri(a,b,c)
  if (b[4]-a[4]):Cross(c[4]-a[4]):Dot(a[5])<0 then b,c=c,b end
  local f=m:AddTriangle(a[1],b[1],c[1])
  m:SetFaceNormals(f,{a[2],b[2],c[2]})
  m:SetFaceUVs(f,{a[3],b[3],c[3]})
 end
 local function quad(a,b,c,d) tri(a,b,c) tri(a,c,d) end
 local Y=V(0,1,0)
 local back=-90.598
 local top=18.326
 local function crown(v)
  return vert(V(back,v.Y,v.Z),V(-1,0,0),1745+v.Z*31,236-(v.Y-top)*54)
 end
 for _,f in cg[2].faces do
  local a,b,c=unpack(cm:GetFaceVertices(f))
  tri(crown(cv[a]),crown(cv[b]),crown(cv[c]))
 end
 cut(cm,cg[2])
 for _,i in {23,74} do cut(cm,cg[i]) end
 -- Keep the curved perimeter bead and its fasteners seated on the new skin.
 for i=3,73 do
  if i<=22 or i>=54 then move(cm,cp,cg[i],V(-.462,0,0)) end
 end
 for _,i in {27,77,104} do
  for id in cg[i].verts do
   local v=cv[id]
   local z=math.clamp(v.Z,-6.80,6.80)
   cm:SetPosition(id,position(cp,V(if v.X< -90.5 then -90.58 else v.X,v.Y,z)))
  end
 end
 for _,s in {-1,1} do
  local side=g[if s<0 then 2 else 3]
  local join=side.lo.X
  local stripe=g[if s<0 then 15 else 16]
  for id in stripe.verts do
   local u=vs[id]
   if u.X< -90 then m:SetPosition(id,position(p,V(-89.932,u.Y,u.Z))) end
  end
  local outer=0
  for id in side.verts do local v=vs[id] if v.X<join+.001 then outer=math.max(outer,math.abs(v.Z)) end end
  assert(math.abs(outer-7.222)<.002)
  -- Square the two buried corners. Keep the long straight visible edge
  -- continuous from the original side sheet to the tangent of the bend.
  for id in side.verts do
   local v=vs[id]
   if v.X<join+.117 then
    local bottom=v.Y<11.1
    local y=if bottom then side.lo.Y else side.hi.Y
    local x=if v.X<join+.001 then join else v.X
    if v.X<join+.001 then y=if bottom then 10.95 else top end
    m:SetPosition(id,position(p,V(x,y,v.Z)))
   end
  end
  -- Fold the top of the side sheet under the roof, right up to the eave.
  local function flange(x,z,y)
   return vert(V(x,y,s*z),V(0,-1,0),1550+(x-join)*38,82+80*(z-outer))
  end
  quad(flange(join,outer-.057,18.269),flange(-80.191,outer-.057,18.269),
   flange(-80.191,7.34,18.309),flange(join,7.34,18.309))
  local z0=outer-.37
  local path={}
  local function station(x,z,n,d)
   local function v(y)
    return vert(V(x,y,s*z),n,1540+50*d,16+(top-y)*30)
   end
   local a,b=v(10.95),v(top)
   local last=path[#path]
   if last then quad(last[1],last[2],b,a) end
   table.insert(path,{a,b})
  end
  station(join,outer,V(0,0,s),0)
  local length=join+90.228
  for j=0,16 do
   local t=math.pi*j/32
   local n=V(-math.sin(t),0,s*math.cos(t))
   station(-90.228+.37*n.X,z0+.37*math.cos(t),n,length+.37*t)
  end
  station(back,3.557,V(-1,0,0),length+.37*math.pi/2+z0-3.557)
  -- Close the soffit, including the small crescent above each rounded corner.
  local function cap(v,normal)
   return vert(v,normal,1650+(v.X+90)*50,90+(math.abs(v.Z)-6)*50)
  end
  local hub=V(back,top,s*7.31)
  for j=2,#path-1 do
   tri(cap(hub,-Y),cap(path[j-1][2][4],-Y),cap(path[j][2][4],-Y))
  end
  local lip=V(join,top,s*7.31)
  tri(cap(hub,-Y),cap(lip,-Y),cap(path[1][2][4],-Y))
  local function seal(x,y)
   return vert(V(x,y,s*7.284),V(0,0,s),1540+(x-back)*38,95-(y-18.28)*50)
  end
  quad(seal(back,18.296),seal(-80.152,18.296),seal(-80.152,18.63),seal(back,18.63))
 end
 stage("CabReturns",cm,cp)
 stage("SheetMetal",m,p)
end

do
 -- Trim the barrel and band faces at the firebox shoulder and keep the
 -- UVs and normals of the upper courses and the boiler ahead of the box.
 local front,shoulder=-62.773,14.73
 local function junction(y) return front+(y-14.742)*(64.475-62.773)/(14.742-8.348) end
 local function clip(m,g,vs)
  for _,f in g.faces do
   local ids=m:GetFaceVertices(f)
   local uv,nn=m:GetFaceUVs(f),m:GetFaceNormals(f)
   local poly={}
   local lo,hi=vs[ids[1]],vs[ids[1]]
   for i,id in ids do
    lo,hi=lo:Min(vs[id]),hi:Max(vs[id])
    poly[i]={id,vs[id],m:GetUV(uv[i]),m:GetNormal(nn[i])}
   end
   if lo.Y>=shoulder or lo.X>=front or (lo.Z> -4.88 and hi.Z<4.88) then continue end
   local function emit(t)
    for j=3,#t do
     local a,b,c=t[1],t[j-1],t[j]
     if (a[2]-b[2]):Cross(a[2]-c[2]).Magnitude<.00002 then continue end
     local k=m:AddTriangle(a[1],b[1],c[1])
     m:SetFaceUVs(k,{m:AddUV(a[3]),m:AddUV(b[3]),m:AddUV(c[3])})
     m:SetFaceNormals(k,{m:AddNormal(a[4]),m:AddNormal(b[4]),m:AddNormal(c[4])})
    end
   end
   local function split(dist)
    if #poly==0 then return end
    local keep,inside={},{}
    local a=poly[#poly]
    for _,b in poly do
     local u,v=dist(a[2]),dist(b[2])
     if (u>0)~=(v>0) then
      local k=u/(u-v)
      local p={m:AddVertex(m:GetPosition(a[1]):Lerp(m:GetPosition(b[1]),k)),a[2]:Lerp(b[2],k),a[3]:Lerp(b[3],k),a[4]:Lerp(b[4],k).Unit}
      table.insert(keep,p) table.insert(inside,p)
     end
     table.insert(if v>0 then keep else inside,b)
     a=b
    end
    emit(keep)
    poly=inside
   end
   m:RemoveFace(f)
   split(function(v) return v.X-junction(v.Y)+.008 end)
   split(function(v) return v.Y-shoulder end)
   local s=if hi.Z>4.88 then 1 else -1
   split(function(v) return 4.88-s*v.Z end)
  end
 end
 local p,m,g,vs=original("Jacket","91086115678964",1)
 clip(m,g[1],vs)
 stage("Jacket",m,p)
 local p,m,g,vs=original("Boiler","87448967218117",49)
 for _,i in {38,39,40,43,45} do clip(m,g[i],vs) end
 stage("Boiler",m,p)
 local p,m,g,vs=original("StaySheets","131100527771896",68)
 for _,i in {1,2} do
  local s=if i==1 then -1 else 1
  for id in g[i].verts do
   local v=vs[id]
   if v.Y>14 then m:SetPosition(id,position(p,V(v.X,shoulder+.012,v.Z))) end
  end
  -- Close the underside of the shoulder under the running board.
  local function flange(a,b,c,d,n)
   local r=m:AddNormal(p.CFrame:VectorToObjectSpace(n))
   local function triangle(u,v,w)
    if (v-u):Cross(w-u):Dot(n)<0 then w,v=v,w end
    local j=m:AddTriangle(m:AddVertex(position(p,u)),m:AddVertex(position(p,v)),m:AddVertex(position(p,w)))
    local function uv(q) return m:AddUV(Vector2.new(1400+(math.abs(q.Z)-5)*55+(14.7-q.Y)*35,110+(-q.X-62.77)*30)/2048) end
    m:SetFaceUVs(j,{uv(u),uv(v),uv(w)})
    m:SetFaceNormals(j,{r,r,r})
   end
   triangle(a,b,c) triangle(a,c,d)
  end
  local function v(x,z) return V(x,shoulder,z*s) end
  for _,pair in {{-80.245,-70.575,5.79,5.79},{-70.575,-67.832,5.79,5.56},{-67.832,front,5.56,5.56}} do
   local a,b,z,t=unpack(pair)
   flange(v(a,4.85),v(b,4.85),v(b,t),v(a,z),V(0,-1,0))
  end
  local function throat(y,z) return V(junction(y),y,z*s) end
  local contour={{12.94,4.88},{13.335,5.091},{13.921,5.333},{14.530,5.509},{shoulder,5.56}}
  for j=2,#contour do
   local a,b=contour[j-1],contour[j]
   flange(throat(a[1],4.81),throat(b[1],4.81),throat(b[1],b[2]),throat(a[1],a[2]),V(1,-.266,0).Unit)
  end
  -- Interior throat sheet closes the shallow opening under the transition.
  local function inside(x,y) return V(x,y,s*4.75) end
  flange(inside(-64,12.36),inside(-62.42,12.36),inside(-62.42,15.45),inside(-64,15.45),V(0,0,s))
 end
 stage("StaySheets",m,p)
end

do
 -- Planar paint coordinates for the entire water deck and lid tops.
 -- Preserve the raised seam and rivet strips, hinge hardware and pivots.
 local function project(m,k,vs,origin,scale)
  for _,f in k.faces do
   local uv={}
   for i,id in m:GetFaceVertices(f) do
    local q=vs[id]
    uv[i]=m:AddUV(Vector2.new(1530+(q.X-origin)*scale,125+q.Z*scale)/2048)
   end
   m:SetFaceUVs(f,uv)
  end
 end
 local p,m,g,vs=original("Tender","76499364806283",148)
 project(m,g[56],vs,-151.1,8.3)
 stage("Tender",m,p)
 local p,m,g,vs=original("Hatch1","85491066165552",6)
 project(m,g[1],vs,-135.7,49)
 stage("Hatch1",m,p)
end
return items
