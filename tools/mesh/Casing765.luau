-- Studio Edit only. Build casing and fitting assets for Rail Drive 765 without changing the template.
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
-- Remove only the fireman's running board bin, leaving all engineer-side hardware.
do
 local p,m,g=original("SmokeboxFittings","127923778960709",129)
 for i=94,111 do assert(g[i].hi.Z< -4.4) cut(m,g[i]) end
 stage("SmokeboxFittings",m,p)
end
do
 local p,m,g=original("Instruments","92268220813143",40)
 for _,i in {1,2,4,6,9,25,29,32} do assert(g[i].lo.Y>19.49) cut(m,g[i]) end
 stage("Instruments",m,p)
end
do
 local p,m,g=original("Cab","108640785317545",15)
 local black=m:AddUV(Vector2.new(.065,.3286))
 for i=1,6 do
  for _,f in g[i].faces do m:SetFaceUVs(f,{black,black,black}) end
 end
 stage("Cab",m,p)
end
-- Seat both awning roots in the wall and close the underside of the rain lip.
do
 local p,m,g,vs=original("Roof","108435140904694",136)
 for _,i in {131,132,133,135} do
  for id in g[i].verts do
   local q=vs[id]
   local a=math.clamp((8.804-math.abs(q.Z))/1.42,0,1)
   m:SetPosition(id,position(p,q-V(0,0,math.sign(q.Z)*a*.214)))
  end
 end
 stage("Roof",m,p)
end
-- Remove the can, lid, dead lines, union hardware and both oversized blocks.
do
 local p,m,g,vs=original("Crown","95935217458657",275)
 check(g[14],26.048,21.976,2.603,60)
 for _,i in {14,15,203} do cut(m,g[i]) end
 -- Relieve the central plinth under the transverse cylinder. Seat its two
 -- bent outlets into the existing descending lines.
 for id in g[1].verts do
  local q=vs[id]
  m:SetPosition(id,position(p,V(-22.483+.52*(q.X+22.615),math.min(q.Y,21.158),q.Z*.82)))
 end
 for _,i in {13,64} do
  for id in g[i].verts do
   local q=vs[id]
   if q.X< -23.72 then m:SetPosition(id,position(p,V(-23.778,20.598+(q.Y-20.58),q.Z))) end
  end
 end
 stage("Crown",m,p)
end
do
 local p,m,g,vs=original("Delivery","123767382410684",139)
 for _,i in {100,101} do check(g[i],23.778,20.96,nil,12) cut(m,g[i]) end
 for _,i in {102,128} do
  for id in g[i].verts do
   local v=vs[id]
   if math.abs(v.Z)<2.5 then
    m:SetPosition(id,position(p,v+V(0,-.285,math.sign(v.Z)*.745)))
   end
  end
 end
 stage("Delivery",m,p)
end
do
 local p,m,g=original("RightLines","138823322027499",186)
 for _,i in {42,43,44,48,61,64,68,91,92,93,112,181} do cut(m,g[i]) end
 stage("RightLines",m,p)
end
-- No unsupported diagonal stubs over the end beam.
do
 local p,m,g=original("TankDetails","105360338150632",25)
 for _,i in {19,20,23,24} do check(g[i],152.383,7.049,nil,20) cut(m,g[i]) end
 stage("TankDetails",m,p)
end
do
 local p,m,g,vs=original("Tender","94015919875802",148)
 -- Retract the front sill flush to the foot of the tank and carry the three
 -- steps, outer straps and fasteners along with it.
 local d=V(-.994,0,0)
 for i,k in g do
  if i==20 or i==23 or i==24 then
   for id in k.verts do local q=vs[id] if q.X> -94 then m:SetPosition(id,position(p,q+d)) end end
  elseif k.lo.X> -95.25 and k.hi.Y<5.69 and math.abs(k.lo.Z)>6 then move(m,p,k,d) end
 end
 stage("Tender",m,p)
end
do
 local p,m,g=original("Saddles","120090411607069",276)
 for _,i in {170,171,172,173} do check(g[i],62.912,if i<172 then 10.49 else 10.626) cut(m,g[i]) end
 for _,i in {155,156,158,159,162,163,166,167,168,169,175,176,177,178} do
  local v=(g[i].lo+g[i].hi)*.5
  local x=-62.773+(v.Y-14.742)*.2662-.21
  if v.Y<9.4 then cut(m,g[i]) else move(m,p,g[i],V(x-v.X,0,math.sign(v.Z)*.409)) end
 end
 stage("Saddles",m,p)
end
do
 local p,m,g,vs=original("Boiler","131208230481904",53)
 for _,i in {18,19} do cut(m,g[i]) end
 -- Recess the old backing casting within the sloped throat sheet.
 for id in g[2].verts do
  local v=vs[id]
  local limit=-62.773+(v.Y-14.742)*.2662-.02
  if v.X>limit then m:SetPosition(id,position(p,V(limit,v.Y,v.Z))) end
 end
 local uv=m:AddUV(Vector2.new(1360,100)/2048)
 for _,f in g[2].faces do m:SetFaceUVs(f,{uv,uv,uv}) end
 for _,i in {21,22,38,39,40,41,42,43,44,45,46,47,48,49,50} do
  for _,f in g[i].faces do m:SetFaceUVs(f,{uv,uv,uv}) end
 end
 stage("Boiler",m,p)
end
-- Keep the cushions, boxes, handles and backrest fasteners together.
local forward=V(.568,0,0)
do
 local p,m,g,vs=original("Backhead","108902705191727",169)
 for _,k in g do
  local c=(k.lo+k.hi)*.5
  if c.X< -85.16 and c.X> -89.61 and c.Y>11.6 and c.Y<16.3 and math.abs(c.Z)>3 and math.abs(c.Z)<6 then
   if c.X> -87.64 then
    if c.Y>13.90 then move(m,p,k,forward) else
     for id in k.verts do local q=vs[id] m:SetPosition(id,position(p,q+forward-V(.306*math.clamp(q.X+87.21,0,1.97),0,0))) end
    end
   else
    for id in k.verts do
     local q=vs[id]
     m:SetPosition(id,position(p,q-V(.39+.184*(q.X+89.71),0,0)))
    end
   end
  end
 end
 stage("Backhead",m,p)
end
do
 local p,m,g=original("CabPipes","116619949212757",127)
 for _,i in {4,5,6,20,21,22,23,32,39,45,46,47,49,50,51,52} do move(m,p,g[i],forward) end
 stage("CabPipes",m,p)
end
do
 local p,m,g,vs=original("CabReturns","96797366764916",122)
 for id,q in vs do
  if math.abs(q.X+89.71)<.012 then m:SetPosition(id,position(p,q-V(.39,0,0))) end
 end
 stage("CabReturns",m,p)
end
-- Convert each original alpha silhouette to monotone strips with subpixel edges.
-- Keep the holes in the numerals and the sign painter's flourishes.
do
 local src=A:CreateEditableImageAsync(e.NKP_CabGold.SurfaceAppearance.ColorMapContent)
 assert(src.Size.X==1024)
 local pixels=src:ReadPixelsBuffer(Vector2.zero,src.Size)
 src:Destroy()
 local function trace(p,m,g,u,v,w,h,normal)
  local origin=g.lo+V(0,g.hi.Y-g.lo.Y,0)
  if normal.Z<0 then origin=g.hi end
  local across=V(0,1,0):Cross(normal)
  local scale=math.abs(across:Dot(g.hi-g.lo))/w
  local down=V(0,-(g.hi.Y-g.lo.Y)/h,0)
  local no=m:AddNormal(p.CFrame:VectorToObjectSpace(normal))
  local uv=m:AddUV(Vector2.new(.5,.5))
  local function vertex(x,y)
   return m:AddVertex(position(p,origin+across*(scale*x)+down*y+normal*.014))
  end
  local function tri(a,b,c)
   local f=m:AddTriangle(a,b,c)
   m:SetFaceNormals(f,{no,no,no}) m:SetFaceUVs(f,{uv,uv,uv})
  end
  local function draw(r)
   local row=r[1]
   local a,b=vertex(row[1],row[3]),vertex(row[2],row[3])
   local i=1
   while i<#r do
    local k=i+1
    while k<#r do
     local ok=true
     for j=i+1,k do
      local t=(j-i)/(k+1-i)
      for l=1,2 do
       if math.abs(r[j][l]-(r[i][l]*(1-t)+r[k+1][l]*t))>.32 then ok=false break end
      end
      if not ok then break end
     end
     if not ok then break end
     k+=1
    end
    local c,d=vertex(r[k][1],r[k][3]),vertex(r[k][2],r[k][3])
    tri(a,c,d) tri(a,d,b)
    a,b,i=c,d,k
   end
  end
  local active={}
  for y=0,h do
   local line={} local last,left=0,nil
   if y<h then
    for x=0,w do
     local a=if x==w then 0 else buffer.readu8(pixels,4*((v+y)*1024+x+u)+3)
     if (a>=128)~=(last>=128) then
      local edge=x-.5+(127.5-last)/(a-last)
      if left then table.insert(line,{left,edge}) left=nil else left=edge end
     end
     last=a
    end
   end
   local nextRows={}
   for _,span in line do
    local l,r=span[1],span[2]
    local rows
    for k,t in active do
     local q=t[#t]
     if math.abs(q[1]-l)<5 and math.abs(q[2]-r)<5 and q[1]<r and q[2]>l then
      rows=t active[k]=nil
      q[1],q[2]=(q[1]+l)/2,(q[2]+r)/2
      break
     end
    end
    rows=rows or {{l,r,y}}
    table.insert(rows,{l,r,y+1}) table.insert(nextRows,rows)
   end
   for _,t in active do draw(t) end
   active=nextRows
   if y%38==0 then task.wait() end
  end
  cut(m,g)
 end
 local p,m,g=original("CabGold","85333159428212",4)
 for i,k in g do
  local n=V(0,0,if i<=2 then -1 else 1)
  if i%2==1 then trace(p,m,k,12,242,624,206,n) else trace(p,m,k,675,243,176,112,n) end
 end
 stage("CabGold",m,p)
 local p,m,g=original("TenderGold","81185613012555",4)
 for i=1,2 do trace(p,m,g[i],12,12,1000,206,V(0,0,if i==1 then -1 else 1)) end
 trace(p,m,g[3],12,242,624,206,V(-1,0,0))
 trace(p,m,g[4],675,384,294,94,V(-1,0,0))
 stage("TenderGold",m,p)
end

return items
