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
-- Keep the front seat reference and the firing path. Slide the two unbacked
-- lockers forward, extending the rear part of the cushion over its base.
do
 local p,m,gs,vs=original("Backhead","118467946428202",170)
 check(gs[17],83.433,12.003,5.047,10)
 cut(m,gs[17])
 local count=0
 for _,g in gs do
  local c=(g.lo+g.hi)*.5
  if c.X< -88 and c.Y>11.5 and c.Y<14 and math.abs(c.Z)<6 and math.abs(c.Z)>3 then
   for id in g.verts do
    local v=vs[id]
    m:SetPosition(id,position(p,V(-88.38+(v.X+89.13)*1.68,v.Y,v.Z)))
   end
   count+=1
  end
 end
 assert(count==22,count)
 for _,i in {9,12,14,18,28,29,32,37,41,49,76,89,100,133,142,150,151,166} do
  -- Upright seat hinge and a thinner steel back, leaving elbow room.
  for id in gs[i].verts do
   local u=vs[id]
   local x=-86.195+(u.X+86.34)*.758
   m:SetPosition(id,position(p,V(x,u.Y,u.Z)))
  end
 end
 stage("Backhead",m,p)
end
do
 local p,m,gs,vs=original("CabPipes","104085915729513",127)
 for _,i in {4,5,6,20,21,22,23,32,39,45,46,47,49,50,51,52} do
  for id in gs[i].verts do
   local u=vs[id]
   m:SetPosition(id,position(p,V(-86.195+(u.X+86.34)*.758,u.Y,u.Z)))
  end
 end
 stage("CabPipes",m,p)
end
do
 local p,m,gs=original("Instruments","71850011680356",50)
 for _,i in {2,4,28,41} do
  assert(math.abs(gs[i].lo.X+83.71)<.04)
  cut(m,gs[i])
 end
 stage("Instruments",m,p)
end
do
 local p,m,gs,vs=original("Lining","112885167391818",242)
 for _,k in {0,121} do
  cut(m,gs[k+117])
  cut(m,gs[k+112])
  for id in gs[k+111].verts do
   local v=vs[id]
   if v.X>-86 then m:SetPosition(id,position(p,V(-86.21,v.Y,v.Z))) end
  end
  for id in gs[k+109].verts do
   local v=vs[id]
   m:SetPosition(id,position(p,V(-86.21+(v.X+86.21)*.77,20.755+(v.Y-20.881)*1.98,math.sign(v.Z)*(4.77+(math.abs(v.Z)-4.77)*.77))))
  end
 end
 stage("Lining",m,p)
end
-- Add an inward-facing skin. A single exterior sheet used to vanish from
-- the crew side of the opening. Keep the rolled corners and exterior stripe.
do
 local p,m,gs,vs=original("CabReturns","88234604222378",127)
 for _,i in {23,74} do
  local g=gs[i]
  for _,f in g.faces do
   local ids=m:GetFaceVertices(f)
   local a,b,c=vs[ids[3]],vs[ids[2]],vs[ids[1]]
   local function inset(v)
    return V(v.X+.063*math.clamp((-v.X-90.2)/.39,0,1),math.clamp(v.Y,10.82,18.364),v.Z-math.sign(v.Z)*.051*math.clamp((math.abs(v.Z)-6.8)/.48,0,1))
   end
   a,b,c=inset(a),inset(b),inset(c)
   local j=m:AddTriangle(m:AddVertex(position(p,a)),m:AddVertex(position(p,b)),m:AddVertex(position(p,c)))
   local normal=m:AddNormal(p.CFrame:VectorToObjectSpace((b-a):Cross(c-a).Unit))
   m:SetFaceNormals(j,{normal,normal,normal})
   local col=m:AddColor(Color3.fromHex("171b20"),1)
   m:SetFaceColors(j,{col,col,col})
  end
 end
 for _,i in {28,79} do move(m,p,gs[i],V(0,-.016,0)) end
 for _,i in {25,76} do
  for id in gs[i].verts do
   local v=vs[id]
   m:SetPosition(id,position(p,V(-90.59+(v.X+90.59)*.16,v.Y,v.Z)))
  end
 end
 stage("CabReturns",m,p)
end
-- The gland and bell crank sit on the inner upright, clear of the glazing.
do
 local p,m,gs,vs=original("RightLines","117418758169816",186)
 for _,i in {3,5,8,37} do move(m,p,gs[i],V(0,0,-.591)) end
 for id in gs[4].verts do
  local v=vs[id]
  m:SetPosition(id,position(p,V(v.X,v.Y,5.302+(v.Z-5.302)*.235)))
 end
 for id in gs[154].verts do
  local v=vs[id]
  if v.X< -80.4 then m:SetPosition(id,position(p,v-V(0,0,.591))) end
 end
 stage("RightLines",m,p)
end
-- Lift both exposed sheets out of the mixed service atlas. Re-use the
-- smokebox PBR set, with its rain direction vertical on the flat sheets.
do
 local p,m,gs,vs=original("Delivery","94525521465345",141)
 local skin=A:CreateEditableMesh()
 local function vertex(u) return skin:AddVertex(u*.28) end
 local function tex(u) return skin:AddUV(Vector2.new(154+(14-u.Y)*36,55+math.clamp(-u.X-62,0,18)*15.35)/1024) end
 local function triangle(a,b,c)
  local j=skin:AddTriangle(a,b,c)
  local x,y,z=skin:GetPosition(a)/.28,skin:GetPosition(b)/.28,skin:GetPosition(c)/.28
  local normal=skin:AddNormal((y-x):Cross(z-x).Unit)
  skin:SetFaceNormals(j,{normal,normal,normal})
  skin:SetFaceUVs(j,{tex(x),tex(y),tex(z)})
 end
 for i=23,24 do
  local g=gs[i]
  check(g,71.552,10.833,nil,16)
  for _,f in g.faces do
   local a,b,c=unpack(m:GetFaceVertices(f))
   triangle(vertex(vs[a]),vertex(vs[b]),vertex(vs[c]))
  end
  cut(m,g)
 end
 local plate=skin
 skin=A:CreateEditableMesh()
 -- Two rings and a rounded crown on each stay. Do not run a rectangular
 -- row through the sloping mud ring or the diagonal toe of the sheet.
 local function stay(x,y,s)
  local a,b={},{}
  local function at(angle,r,h) return vertex(V(x+math.cos(angle)*r,y+s*math.sin(angle)*r,s*(5.024+h))) end
  local cap=at(0,0,.076)
  for j=1,8 do local t=j*math.pi/4 a[j]=at(t,.09,-.006) b[j]=at(t,.066,.05) end
  for j=1,8 do
   local k=j%8+1
   triangle(a[j],a[k],b[j]) triangle(b[j],a[k],b[k]) triangle(b[j],b[k],cap)
  end
 end
 for _,s in {-1,1} do
  for j=0,23 do
   local x=-79.44+j*.671
   local y=8.95-(x+79.44)*.087
   for k=0,7 do
    local h=y+k*.679
    if h<=13.74 and x< -64.59+(h-8.35)*.30 and (x< -65.59 or h>8.55) then stay(x,h,s) end
   end
  end
  task.wait()
 end
 stage("StayHeads",skin)
 skin=plate
 -- Recessed hopper sides. The lower doors taper inboard of the wheels.
 local function hopper(x0,x1,top0,top1,bottom)
  local function section(x,z,y,h)
   return {vertex(V(x,y,-z)),vertex(V(x,y,z)),vertex(V(x,h,z)),vertex(V(x,h,-z))}
  end
  local a=section(x0,3.52,top0,top0+.29)
  local b=section(x1,3.52,top1,top1+.29)
  local l=section(x0+.62,2.35,bottom-.085,bottom)
  local r=section(x1-.62,2.35,bottom-.085,bottom)
  local function quad(i,j,k,h) triangle(i,j,k) triangle(k,h,i) end
  quad(l[1],l[2],a[3],a[4]) quad(r[2],r[1],b[4],b[3])
  quad(l[2],r[2],b[3],a[3]) quad(r[1],l[1],a[4],b[4])
  quad(l[1],r[1],r[2],l[2])
  for side=1,2 do
   local z=if side==1 then -2.415 else 2.415
   local x,y=x0+.59,x1-.59
   local a1,a2=vertex(V(x,bottom-.09,z)),vertex(V(y,bottom-.09,z))
   local a3,a4=vertex(V(y,bottom+.058,z)),vertex(V(x,bottom+.058,z))
   if side==1 then quad(a4,a3,a2,a1) else quad(a1,a2,a3,a4) end
  end
 end
 hopper(-79.82,-74.14,8.72,8.28,7.04)
 hopper(-74.11,-67.78,8.28,7.78,6.86)
 -- Return cheeks behind the front saddle close the upper sightline above the pilot truck.
 for _,s in {-1,1} do
  local function point(x,y) return vertex(V(x,y,2.66*s)) end
  local a,b,c,d=point(-25.42,7.98),point(-21.86,7.98),point(-20.83,9.38),point(-25.42,9.34)
  if s==1 then triangle(a,b,c) triangle(a,c,d) else triangle(c,b,a) triangle(d,c,a) end
 end
 stage("Delivery",m,p)
 stage("StaySheets",skin)
end
-- Separate overlapping shoulders at the link brackets and lower cab.
do
 local p,m,gs,vs=original("Frame","105268441363026",205)
 for i,g in gs do
  local v=(g.lo+g.hi)/2
  local extra=if table.find({116,135,137,141},i) then -.015 elseif table.find({117,142,166,167,176,177,190,198},i) then .016 else 0
  if extra~=0 then
   for id in g.verts do local u=vs[id] m:SetPosition(id,position(p,u+V(0,0,extra*math.sign(u.Z-v.Z)))) end
  end
 end
 stage("Frame",m,p)
end
do
 local p,m,gs=original("CabSteel","79349363865076",196)
 for _,i in {61,62,64,65} do move(m,p,gs[i],V(0,.024,-.012)) end
 for _,i in {1,95,69,171,38,132} do
  local s=math.sign(gs[i].lo.Z)
  move(m,p,gs[i],V(0,0,s*(if i==1 or i==95 then .017 else -.014)))
 end
 stage("CabSteel",m,p)
end
do
 local p,m,gs=original("CabDetail","89260569977321",167)
 move(m,p,gs[6],V(0,.013,0))
 stage("CabDetail",m,p)
end
-- Separate the original stylized lettering from the sheet-metal atlas.
-- Convert its gold-blue contrast to coverage, keeping the antialiased edges.
local function paint()
 local source=assert(A:CreateEditableImageAsync(e.NKP_Boiler.SurfaceAppearance.ColorMapContent))
 assert(source.Size==Vector2.new(2048,2048))
 local img=assert(A:CreateEditableImage({Size=Vector2.new(1024,1024)}))
 local dst=buffer.create(1024*1024*4)
 local function stamp(x,y,width,height,dx,dy,w)
  local b=source:ReadPixelsBuffer(Vector2.new(x,y),Vector2.new(width,height))
  local function alpha(i)
   return math.clamp((buffer.readu8(b,i)-buffer.readu8(b,i+2)-6)/162,0,1)
  end
  for j=0,height-1 do
   for k=0,w-1 do
    local u=k*(width-1)/(w-1)
    local i=(j*width+math.floor(u))*4
    local a=alpha(i)
    if u%1>0 then a+=(alpha(i+4)-a)*(u%1) end
    local id=((j+dy)*1024+k+dx)*4
    buffer.writeu32(dst,id,0x57CBFF+math.round(a*255)*16777216)
   end
   if j%40==0 then task.wait() end
  end
 end
 stamp(6,6,1224,206,12,12,1000)
 stamp(758,653,624,206,12,242,624)
 stamp(6,1036,176,112,675,243,176)
 stamp(200,1036,294,94,675,384,294)
 img:WritePixelsBuffer(Vector2.zero,img.Size,dst)
 source:Destroy()
 return img
end
local lettering=paint()
local cabInk,tankInk=A:CreateEditableMesh(),A:CreateEditableMesh()
local function letter(m,mesh,f,vs,dx,dy,width,dstX,dstY,w,shift)
 local ids,tex={},{}
 for j,id in m:GetFaceVertices(f) do
  local uv=m:GetUV(m:GetFaceUVs(f)[j])*2048
  ids[j]=mesh:AddVertex((vs[id]+shift)*.28)
  tex[j]=mesh:AddUV(Vector2.new(dstX+(uv.X-dx)*w/width,dstY+uv.Y-dy)/1024)
 end
 local j=mesh:AddTriangle(unpack(ids))
 mesh:SetFaceUVs(j,tex)
 local normal=mesh:AddNormal(shift.Unit)
 mesh:SetFaceNormals(j,{normal,normal,normal})
end
local function restore(p,m,vs,g,mesh,dx,dy,width,x,y,w,shift,project)
 local count=0
 for _,f in g.faces do
  local first=m:GetUV(m:GetFaceUVs(f)[1])*2048
  if math.abs(first.X-dx)>.1 and math.abs(first.X-dx-width)>.1 or first.Y<dy-.1 or first.Y>dy+207 then continue end
  letter(m,mesh,f,vs,dx,dy,width,x,y,w,shift)
  if project then
   local uvs={}
   for _,id in m:GetFaceVertices(f) do table.insert(uvs,m:AddUV(project(vs[id])/2048)) end
   m:SetFaceUVs(f,uvs)
  else m:RemoveFace(f) end
  count+=1
 end
 assert(count==2,p.Name.." "..count)
end
do
 local p,m,gs,vs=original("SheetMetal","74714218331398",62)
 for _,sign in {-1,1} do
  local shift=V(0,0,.019*sign)
  restore(p,m,vs,gs[sign==1 and 3 or 2],cabInk,758,653,624,12,242,624,shift,function(v)
   return Vector2.new(1754.0+(v.X+85.126)*sign*58.07,375.3-(v.Y-11.95)*56.78)
  end)
  restore(p,m,vs,gs[sign==1 and 25 or 24],cabInk,6,1036,176,675,243,176,shift)
 end
 stage("SheetMetal",m,p)
 stage("CabGold",cabInk)
end
do
 local p,m,gs,vs=original("TankDetails","88272529206367",29)
 for _,s in {-1,1} do
  local g=gs[s==1 and 28 or 24]
  local lo,hi={},{}
  for id in g.verts do
   local v=vs[id]
   if v.X>=-131.303 and v.X<=-114.51 then
    if math.abs(v.Y-10.455)<.002 then table.insert(lo,v) end
    if math.abs(v.Y-13.556)<.002 then table.insert(hi,v) end
   end
  end
  restore(p,m,vs,g,tankInk,6,s==1 and 6 or 226,1224,12,12,1000,V(0,0,.025*s))
  -- Rebuild the missing band by following the existing vertical rivet seams.
  local function unique(row)
   table.sort(row,function(a,b) return a.X*s<b.X*s end)
   local list={}
   for _,v in row do if #list==0 or (v-list[#list]).Magnitude>.002 then table.insert(list,v) end end
   return list
  end
  lo,hi=unique(lo),unique(hi)
  assert(#lo==12 and #hi==12,#lo.."/"..#hi)
  for k=1,#lo-1 do
   local rib=k%2==0
   local l,r=if rib then 1244 else 1306,if rib then 1290 else 1450
   local t,b=if rib then 145.4 else 40,if rib then 280.9 else 58
   local function vertex(v) return m:AddVertex(position(p,v)) end
   local function uv(x,y) return m:AddUV(Vector2.new(x,y)/2048) end
   local n=m:AddNormal(p.CFrame:VectorToObjectSpace(V(0,0,s)))
   local function face(a,b,c,i,j,k)
    local f=m:AddTriangle(a,b,c)
    m:SetFaceUVs(f,{i,j,k}) m:SetFaceNormals(f,{n,n,n})
   end
   local a1,a2,a3,a4=vertex(lo[k]),vertex(lo[k+1]),vertex(hi[k+1]),vertex(hi[k])
   face(a1,a2,a3,uv(l,b),uv(r,b),uv(r,t))
   face(a1,a3,a4,uv(l,b),uv(r,t),uv(l,t))
  end
 end
 stage("TankDetails",m,p)
end
do
 local p,m,gs,vs=original("Tender","107107204528656",148)
 local function proj(v) return Vector2.new(876+36.54*v.Z,1768-(v.Y-13.02)*40.7) end
 restore(p,m,vs,gs[107],tankInk,1402,653,624,12,242,624,V(-.023,0,0),proj)
 restore(p,m,vs,gs[107],tankInk,200,1036,294,675,384,294,V(-.023,0,0),proj)
 stage("Tender",m,p)
 stage("TenderGold",tankInk)
end
return items,lettering
