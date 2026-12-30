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

local function build()
 local p=e.NKP_Delivery
 assert(p.MeshId=="rbxassetid://93942381623918&version=1")
 local m=A:CreateEditableMeshAsync(p.MeshContent,{FixedSize=false})
 local groups=scan(p,m)
 assert(#groups==157)
 local originalCount=#m:GetFaces()
 -- Remove each elbow, vertical pipe and three bands at their joint.
 for _,i in {120,121,122,123,124,125,128,129,130,131} do
  local g=groups[i]
  local c=(g.lo+g.hi)*.5
  assert(math.abs(c.X+628.102)<.002 and math.abs(c.Z)>5 and c.Y>10 and c.Y<14)
  for _,f in g.faces do m:RemoveFace(f) end
 end
 local cf=p.CFrame-offset
 local sc=p.Size/p.MeshSize
 local function vertex(v)
  return m:AddVertex(cf:PointToObjectSpace(v)/sc)
 end
 local function tri(a,b,c)
  local face=m:AddTriangle(a.v,b.v,c.v)
  m:SetFaceUVs(face,{a.uv,b.uv,c.uv})
  m:SetFaceNormals(face,{a.n,b.n,c.n})
 end
 -- Both ends seat inside the existing castings. The ring centers lie
 -- on one axis through the inlet at y=9.76, 5.236 studs off center.
 local count=40
 for _,side in {-1,1} do
  local function center(y) return V(-628.102,y,side*(5.236-.45*(y-9.76))) end
  local lo,hi=center(8.98),center(14.16)
  local axis=(hi-lo).Unit
  local x=V(1,0,0)
  local y=axis:Cross(x)
  local bottom,top={},{}
  for i=0,count-1 do
   local a=math.pi*2*i/count
   local radial=x*math.cos(a)+y*math.sin(a)
   local normal=m:AddNormal((cf:VectorToObjectSpace(radial)*sc).Unit)
   local u=.2266+.0077*i/count
   bottom[i]={v=vertex(lo+radial*.801),n=normal,uv=m:AddUV(Vector2.new(u,.343))}
   top[i]={v=vertex(hi+radial*.801),n=normal,uv=m:AddUV(Vector2.new(u,.325))}
  end
  local function cap(ring,dir)
   local normal=m:AddNormal((cf:VectorToObjectSpace(dir)*sc).Unit)
   local pts={}
   for i=0,count-1 do
    local a=i*2*math.pi/count
    pts[i]={v=ring[i].v,n=normal,uv=m:AddUV(Vector2.new(.230+.003*math.cos(a),.336+.003*math.sin(a)))}
   end
   for i=1,count-2 do
    if dir:Dot(axis)>0 then tri(pts[0],pts[i],pts[i+1]) else tri(pts[0],pts[i+1],pts[i]) end
   end
  end
  for i=0,count-1 do
   local j=(i+1)%count
   tri(bottom[i],bottom[j],top[j])
   tri(bottom[i],top[j],top[i])
  end
  cap(top,axis)
  cap(bottom,-axis)
 end
 m:RemoveUnused()
 assert(#m:GetFaces()==originalCount-828+312)
 assert((m:GetSize()-p.MeshSize).Magnitude<.001 and m:GetCenter().Magnitude<.0001)
 return m,p.CFrame,p.Size
end

return build()
