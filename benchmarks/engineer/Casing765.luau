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


local w=assert(_G.Casing765)
local model=assert(w.sample)
assert(not w.view and not w.cam and e.Parent==game.ServerStorage.RailroadStock and not workspace:FindFirstChild("765 service inspection"))
local count=0
for name,v in w.items do
 local p=model:FindFirstChild("NKP_"..name,true)
 assert((p.Size-v.size).Magnitude<.002 and (p.Position-v.cf.Position).Magnitude<.002,name)
 assert(v.faces<20000 and #v.mesh:GetFaces()==v.faces)
 count+=1
end
assert(count==16)
local j=model.AHandle.WhistleLever
local shaft=(j.Part0.CFrame*j.C0)
assert((shaft.Position-offset-V(-83.29,20.41,5.43)).Magnitude<.001)
local grip=j.Part1:FindFirstChild("CabGrip",true)
for i=0,20 do local a=CFrame.Angles(0,0,i*.012) local cf=shaft*a*j.C1:Inverse()
 assert(((cf*j.C1).Position-shaft.Position).Magnitude<.001) end
local button=model.Tender.Delete
local diff=math.abs((button.Position-offset).X+152.212)-button.Size.Z/2
assert(diff<0 and diff>-.01)
local sm=w.items.SmokeboxFittings.mesh local gs=scan(model.NKP_SmokeboxFittings,sm)
local left,right=0,0
for _,k in gs do
 local q=(k.lo+k.hi)*.5
 if q.X> -26.2 and q.X< -22.3 and q.Y>13.2 and q.Y<15 then
 if q.Z< -4 then left+=1 elseif q.Z>4 then right+=1 end end
end
assert(left==0 and right==18)
return game.HttpService:JSONEncode({meshes=count,buttonContact=diff,whistle=21,leftBin=left,rightBin=right,stock=e:GetFullName(),version=game.PlaceVersion,control=j.Part1.Parent:GetFullName(),grip=grip~=nil})
