-- Studio Edit only. Build direct bell mount and damper assets for Rail Drive 765 without changing the template.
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
assert(e:GetAttribute("NKP765Service")==1)
-- Build closed castings with planar faces. Match the pilot paint atlas or
-- use the graphite barrel strip. Offsets are in the stock template frame.
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function solid(p,m,paint)
 local function tri(a,b,c)
  local function pt(v) return m:AddVertex(position(p,v)) end
  local f=m:AddTriangle(pt(a),pt(b),pt(c))
  local normal=(b-a):Cross(c-a).Unit
  local j=m:AddNormal(p.CFrame:VectorToObjectSpace(normal))
  m:SetFaceNormals(f,{j,j,j})
  local function uv(v)
   local x=v.X+v.Z*.27
   local y=v.Y+v.Z*.32
   if paint then return m:AddUV(Vector2.new(.097+.0007*(x+20),.323+.0007*(y-20))) end
   return m:AddUV(Vector2.new(262+(9-y)*27,185+((x+81)%10-5)*22)/1024)
  end
  m:SetFaceUVs(f,{uv(a),uv(b),uv(c)})
 end
 local function loft(rows)
  local n=#rows[1]
  for i=1,#rows-1 do
   local a,b=rows[i],rows[i+1]
   for j=1,n do
    local k=j%n+1
    tri(a[j],a[k],b[k]) tri(a[j],b[k],b[j])
   end
  end
  local a,b=rows[1],rows[#rows]
  for j=2,n-1 do tri(a[1],a[j+1],a[j]) tri(b[1],b[j],b[j+1]) end
 end
 local function rim(c,u,v,r)
  local a,b=u*(1-r),v*(1-r)
  return {c-a-v,c+a-v,c+u-b,c+u+b,c+a+v,c-a+v,c-u+b,c-u-b}
 end
 local function plate(c,sz,r)
  local u,v,w=X*sz.X*.5,Y*sz.Y*.5,Z*sz.Z*.5
  loft({rim(c-w,u,v,r or .1),rim(c+w,u,v,r or .1)})
 end
 local function pin(a,b,r,n)
  local d=(b-a).Unit
  local u=d:Cross(Y).Unit local v=d:Cross(u)
  local rows={}
  for _,c in {a,b} do
   local row={}
   for i=1,n do local t=i*math.pi*2/n
    row[i]=c+(u*math.cos(t)+v*math.sin(t))*r
   end
   table.insert(rows,row)
  end
  loft(rows)
 end
 return plate,pin,loft,rim
end
do
 local p,m,gs=original("Instruments","129019088696177",46)
 for i,k in {8,11,15,17} do
  check(gs[k],81.603,15.636+.258*(i-1),6.059,16)
  cut(m,gs[k])
 end
 stage("Instruments",m,p)
end
do
 local p,m,gs=original("Pilot","74900713583094",401)
 check(gs[110],20.052,19.726,0,12)
 for _,k in {34,35,95,96,97,98,99,100,108,109,110,357,376} do cut(m,gs[k]) end
 local plate,pin,loft,rim=solid(p,m,true)
 -- Keep the working trunnions on the original axis. Each bearing gets a
 -- swept cheek leading directly back to its own pad on the round front.
 for _,s in {-1,1} do
  local z=1.22*s
  plate(V(-21.52,19.93,z),V(.225,.965,.535),.22)
  for _,h in {19.581,20.273} do
   pin(V(-21.44,h,z),V(-21.378,h,z),.105,12)
   pin(V(-21.39,h,z),V(-21.303,h,z),.079,6)
  end
  local path={
   V(-21.46,19.93,z),V(-21.19,20.005,z),V(-20.87,20.09,z),
   V(-20.61,20.21,z),V(-20.412,20.369,z),V(-20.262,20.57,s*1.19),
   V(-20.137,20.799,s*1.14),V(-20.07,21.02,s*1.07),V(-20.052,21.23,s*1.04)}
  local rows={}
  for i,c in path do
   local d=path[math.min(#path,i+1)]-path[math.max(1,i-1)]
   local side=Z:Cross(d).Unit
   rows[i]=rim(c,side*({.204,.167,.147,.132,.122,.12,.12,.133,.144})[i],Z*.117,.24)
  end
  loft(rows)
  local ctr=V(-20.052,21.245,0)
  pin(ctr+Z*(s*.945),ctr+Z*(s*1.177),.201,16)
  pin(ctr+Z*(s*1.173),ctr+Z*(s*1.207),.135,12)
  pin(ctr+Z*(s*1.20),ctr+Z*(s*1.247),.091,6)
 end
 stage("Pilot",m,p)
end
do
 local p,m,gs,vs=original("StaySheets","95122820579517",10)
 for i=1,2 do
  -- Sample the matching flank of the smokebox with the same vertical scale.
  local s=if i==1 then -1 else 1
  for _,f in gs[i].faces do
   local uv={}
   for j,id in m:GetFaceVertices(f) do
    local v=vs[id]
    uv[j]=m:AddUV(Vector2.new(512+s*(244+(10.83-v.Y)*29.85),180-(v.X+71.55)*17.55)/1024)
   end
   m:SetFaceUVs(f,uv)
  end
 end
 local plate,pin,loft,rim=solid(p,m,false)
 -- Between the two sloped ash doors. Keep the lowest edge inboard and
 -- above the swept bolster. Narrow openings remain at either end.
 for _,s in {-1,1} do
  local function damper(x0,x1,y)
   local z=s*2.43
   plate(V((x0+x1)/2,y+.14,z),V(x1-x0,.47,.135))
   for k=0,2 do
    local h=y+.001+k*.14
    plate(V((x0+x1)/2,h,z+.09*s),V(x1-x0-.1,.047,.10))
   end
   for _,x in {x0+.16,x1-.16,(x0+x1)/2} do
    plate(V(x,y+.155,z+.155*s),V(.115,.52,.066))
    pin(V(x,y+.32,z+.17*s),V(x,y+.32,z+.237*s),.048,8)
   end
  end
  damper(-79.48,-74.45,6.861)
  damper(-73.84,-68.06,6.803)
  plate(V(-74.15,7.514,s*1.92),V(1.286,1.505,.175))
  pin(V(-74.15,7.051,s*1.89),V(-74.15,7.051,s*2.73),.148,12)
  pin(V(-74.15,7.051,s*2.70),V(-74.15,7.051,s*2.82),.089,6)
  pin(V(-79.29,7.205,s*2.72),V(-68.206,7.128,s*2.72),.044,8)
  for _,x in {-79.30,-76.97,-71.00,-68.22} do
   pin(V(x,7.16,s*2.35),V(x,7.16,s*2.77),.087,10)
  end
  -- Tapered return under the front cylinder saddle.
  local rows={}
  for _,r in {{-25.6,6.91},{-24,6.94},{-22,7.26},{-20.96,7.73}} do
   local x,y=r[1],r[2]
   rows[#rows+1]=rim(V(x,(y+8.27)/2,s*2.51),Y*((8.27-y)/2),Z*.12,.09)
  end
  loft(rows)
 end
 stage("StaySheets",m,p)
end
return items
