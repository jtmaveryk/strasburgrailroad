-- Rail Drive 765 only, after the exterior revision.
local e=game.ServerStorage.RailroadStock["765"]
local A=game:GetService("AssetService")
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
assert(e:GetAttribute("RailDrive") and e:GetAttribute("StockId")=="stock-765")
local V=Vector3.new
local offset=V(0,0,-23.34495)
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

local p=e.NKP_Delivery
assert(p.MeshId=="rbxassetid://93942381623918&version=1")
local part=A:CreateMeshPartAsync(Content.fromUri("rbxassetid://101305605565787&version=1"),{
 RenderFidelity=Enum.RenderFidelity.Precise,CollisionFidelity=p.CollisionFidelity})
local mesh=A:CreateEditableMeshAsync(part.MeshContent,{FixedSize=false})
assert((part.MeshSize-p.MeshSize).Magnitude<.001 and #mesh:GetFaces()==7338)
local groups,positions=scan(p,mesh)
assert(#groups==149,#groups)
local sides={}
for _,g in groups do
 local c=(g.lo+g.hi)*.5
 if math.abs(c.X+628.102)<.002 and math.abs(c.Z)>3.5 and math.abs(c.Z)<6.2 and c.Y>10 and c.Y<14 then
  local s=math.sign(c.Z)
  assert(not sides[s] and #g.faces==156)
  sides[s]=true
  local axis=V(0,1,-.45*s).Unit
  for id in g.verts do
   local q=positions[id]
   local d=q-V(-628.102,9.76,s*5.236)
   assert(math.abs(d:Cross(axis).Magnitude-.801)<.003,"pipe radius")
   if q.Y<11 then
    assert((Vector2.new(q.Y,math.abs(q.Z))-Vector2.new(8.326,5.236)).Magnitude<1.54,"cylinder joint")
   else
    assert(Vector2.new(q.Y-15.787,q.Z).Magnitude<5.198,"boiler joint")
   end
  end
 end
end
assert(sides[-1] and sides[1])
mesh:Destroy()
local size,cf=p.Size,p.CFrame
assert(not game:GetService("RunService"):IsRunning() and p.MeshId=="rbxassetid://93942381623918&version=1")
p:ApplyMesh(part)
p.Size,p.CFrame=size,cf
part:Destroy()
return p.MeshId
