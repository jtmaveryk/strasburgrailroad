assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local old=workspace.RailTies
assert(old:GetAttribute("solids")==6706)
local grid,rows,other={}, {},{}
local function key(q)
 return math.floor(q.X/10)*100000+math.floor(q.Z/10)
end
for _,p in old:GetDescendants() do
 if not p:IsA("BasePart") then continue end
 if p.Name=="Timber ties" and p:GetAttribute("TieCount")==8 then
  local cf=p.ExtentsCFrame
  if cf.ZVector.X<0 then cf*=CFrame.Angles(0,math.pi,0) end
  local row={p=p,cf=cf,pos=cf.Position,step=p.Size.Z/15.815*17}
  local k=key(row.pos)
  grid[k]=grid[k] or {}
  table.insert(grid[k],row)
  table.insert(rows,row)
 else
  table.insert(other,p)
 end
end
local function neighbor(a,sign)
 local target=a.pos+a.cf.ZVector*(a.step*sign)
 local best,error=nil,.035
 local k=key(target)
 for i=-1,1 do for j=-1,1 do
  local bucket=grid[k+i*100000+j]
  if bucket then
   for _,b in bucket do
    if (a.cf.ZVector-b.cf.ZVector).Magnitude>.0001 or (a.cf.RightVector-b.cf.RightVector).Magnitude>.0001 or math.abs(a.step-b.step)>.006 then continue end
    local dist=(target-b.pos).Magnitude
    if dist<error then best,error=b,dist end
   end
  end
 end end
 return best
end
for _,r in rows do r.next=neighbor(r,1) r.prev=neighbor(r,-1) end
local chains={}
for _,r in rows do
 if r.prev and r.prev.next==r then continue end
 local chain={}
 local b=r
 while b do
  assert(not b.seen)
  b.seen=true
  table.insert(chain,b)
  b=if b.next and b.next.prev==b then b.next else nil
 end
 table.insert(chains,chain)
end
for _,r in rows do assert(r.seen) end

local records=game.ServerStorage.TrackMeshAssets
local A=game:GetService("AssetService")
local templates={}
for _,n in {8,16,32,64} do
 local uri=records:GetAttribute("Panel"..n)
 if not uri then continue end
 local p=A:CreateMeshPartAsync(Content.fromUri(uri:match("rbxassetid://%d+")),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
 assert((p.MeshSize-Vector3.new(11.5,.764,n*2.125-1.185)).Magnitude<.01,tostring(p.MeshSize))
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.Material=Enum.Material.Wood p.Color=Color3.new(1,1,1)
 p.Name="Timber ties"
 p:SetAttribute("TieCount",n)
 templates[n]=p
end

local function makeVariant(maps)
 local v=Instance.new("MaterialVariant")
 v.Name="Strasburg Weathered Oak"
 v.BaseMaterial=Enum.Material.Wood
 v.StudsPerTile=9.5
 for _,k in {"Color","Normal","Roughness"} do v[k.."MapContent"]=maps["Timber"..k] end
 return v
end
local function oak()
 local maps={}
 for _,key in {"TimberColor","TimberNormal","TimberRoughness"} do
  maps[key]=Content.fromUri(game.ServerStorage.TrackMeshAssets:GetAttribute(key):match("rbxassetid://%d+"))
 end
 return makeVariant(maps)
end

local function surface()
 local sa=Instance.new("SurfaceAppearance")
 sa.Name="Rail steel"
 for _,k in {"Color","Roughness","Metalness"} do
  sa[k.."MapContent"]=Content.fromUri(records:GetAttribute(k):match("rbxassetid://%d+"))
 end
 return sa
end

local rails={}
local running={["Closure rail"]=true,["Wing rail"]=true,["Wing flare"]=true}
for i,p in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 if p:IsA("MeshPart") and p.MeshId=="rbxassetid://622973432" and p:GetAttribute("BeforeTrackFinish")
  and p.Anchored and p.Transparency==0 and (p.Name=="MeshRail" or running[p.Name])
  and not p:IsDescendantOf(workspace["Turn Table"]) and p.Size.Z>.5 then
  assert(not p:FindFirstChildOfClass("SurfaceAppearance") and p.Color:ToHex()=="3e3631",p:GetFullName()..p.Color:ToHex())
  table.insert(rails,p)
 end
end

local function join(parts)
 local base=parts[1].CFrame
 local copies={}
 local count=0
 for _,p in parts do
  local q=p:Clone()
  q.CFrame=base:ToObjectSpace(p.CFrame)
  table.insert(copies,q)
  count+=p:GetAttribute("TieCount")
 end
 local first=table.remove(copies,1)
 local res=game:GetService("GeometryService"):UnionAsync(first,copies,{SplitApart=false,RenderFidelity=Enum.RenderFidelity.Automatic,CollisionFidelity=Enum.CollisionFidelity.Box})
 first:Destroy()
 for _,c in copies do c:Destroy() end
 assert(#res==1)
 local p=res[1]
 p.UsePartColor=false
 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
 p.CFrame=base*p.CFrame
 p.Name=parts[1].Name
 return p,count
end

local function pack()
 local output=Instance.new("Folder")
 output.Name="RailTies"
 local groups={}
 local stats={ties=0,solids=0,triangles=0,maxError=0,unions=0,meshes=0,batched=0,loose=0,p8=0,p16=0,p32=0,p64=0}
 local function place(p,n,area)
  local cf=p.ExtentsCFrame
  if n then
   p:SetAttribute("TieCount",n)
   p.MaterialVariant="Strasburg Weathered Oak"
   stats.ties+=n
   stats.solids+=1
   if p:IsA("MeshPart") then
    stats.meshes+=1
    stats["p"..n]+=1
    stats.triangles+=72*n
   elseif p:IsA("UnionOperation") then
    stats.unions+=1
    stats.triangles+=p.TriangleCount
   else
    stats.loose+=1
    stats.triangles+=12
   end
   assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
  end
  local name=area or "Track "..math.floor(cf.X/512).." "..math.floor(cf.Z/512)
  if not groups[name] then
   local group=Instance.new("Model")
   group.Name=name
   groups[name]=group
   group.Parent=output
  end
  p.Parent=groups[name]
 end
 for index,chain in chains do
  local start=1
  while start<=#chain do
   local previous=start
   for _,num in {8,4,2,1} do
    if start+num-1>#chain then continue end
    local a,b=chain[start],chain[start+num-1]
    local pitch=a.step/8
    if num>1 then pitch=(b.pos-a.pos):Dot(a.cf.ZVector)/((num-1)*8) end
    local center=CFrame.new((a.pos+b.pos)*.5)*a.cf.Rotation
    local err=0
    for j=0,num-1 do
     local section=chain[start+j]
     for _,edge in {-3.5,3.5} do
      local from=section.cf*Vector3.new(0,0,edge*section.step/8)
      local to=center*Vector3.new(0,0,(8*(j-(num-1)*.5)+edge)*pitch)
      err=math.max(err,(from-to).Magnitude)
     end
    end
    if err>.025 then continue end
    stats.maxError=math.max(err,stats.maxError)
    local n=num*8
    local p=templates[n]:Clone()
    p.Size=Vector3.new(11.5,.764,p.MeshSize.Z*pitch/2.125)
    if (index+start)%2==0 then center*=CFrame.Angles(0,math.pi,0) end
    p.CFrame=center
    place(p,n)
    start+=num
    break
   end
   assert(start>previous)
  end
  if index%200==0 then task.wait() end
 end

 local buckets={}
 for _,p in other do
  if p.Name=="Switch timber" or p.Name=="Cagney ties" then
   local v=p.ExtentsCFrame.Position
   local id=p.Name..math.floor(v.X/48).." "..math.floor(v.Z/48).." "..math.floor(v.Y/6)
   buckets[id]=buckets[id] or {}
   local bins=buckets[id]
   local bin
   for _,b in bins do
    if #b<28 and math.abs(b[1].CFrame.RightVector:Dot(p.CFrame.RightVector))>.97 then bin=b break end
   end
   if not bin then bin={} table.insert(bins,bin) end
   table.insert(bin,p)
  else
   place(p:Clone(),p:GetAttribute("TieCount"),p.Name=="Stand timber" and "Switch stand timbers" or nil)
  end
 end
 for _,bins in buckets do
  for _,bin in bins do
   if #bin>1 then
    local ok,p,n=pcall(join,bin)
    if ok and p.TriangleCount==12*n and p.Material==Enum.Material.Wood then
     place(p,n)
     stats.batched+=n
     continue
    end
    if ok then p:Destroy() end
   end
   for _,q in bin do place(q:Clone(),q:GetAttribute("TieCount")) end
  end
 end
 assert(stats.ties==35161 and stats.meshes==1520)
 for k,v in old:GetAttributes() do output:SetAttribute(k,v) end
 for k,v in stats do output:SetAttribute(k,v) end
 output:SetAttribute("heads",0)
 output:SetAttribute("steelSurfaces",#rails)
 output:SetAttribute("templates",nil)
 output:SetAttribute("shared",nil)
 return output,stats
end

local storage=game:GetService("ServerStorage")
local finish=workspace.RailFinish
assert(#rails==4625 and not storage:FindFirstChild("TrackPerformanceBackup"))
local strips=0
for _,m in finish:GetChildren() do
 if m.Name=="Stand ballast" then continue end
 assert(m.Name:match("^Running surfaces "))
 for _,part in m:GetChildren() do
  assert(part.Name=="Worn steel" and part:IsA("Part"))
  strips+=1
 end
end
assert(strips==#rails)
local steel=surface()
local material=game:GetService("MaterialService")
local variant=material:FindFirstChild("Strasburg Weathered Oak")
if not variant then variant=oak() variant.Parent=material end
assert(variant.BaseMaterial==Enum.Material.Wood and variant.ColorMap:find("72963299533769"))
local output,stats=pack()
local backup=Instance.new("Folder")
backup.Name="TrackPerformanceBackup"
local caps=Instance.new("Folder")
caps.Name="Running surfaces"
caps.Parent=backup
backup:SetAttribute("RailColor",rails[1].Color)
backup.Parent=storage
old.Parent=backup
for _,m in finish:GetChildren() do
 if m.Name~="Stand ballast" then m.Parent=caps end
end
local groups=output:GetChildren()
for _,m in groups do m.Parent=nil end
output.Parent=workspace
local pending=0
for _,m in groups do
 m.Parent=output
 pending+=#m:GetChildren()
 if pending>=300 then task.wait() pending=0 end
end
for i,p in rails do
 p.Color=Color3.new(1,1,1)
 steel:Clone().Parent=p
 if i%300==0 then task.wait() end
end
local extras={}
local bladeColor=Color3.fromRGB(60,55,52)
for i,p in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 if p:IsA("MeshPart") and p.MeshId=="rbxassetid://622973432" and p:GetAttribute("BeforeTrackFinish")
  and p.Transparency==0 and not p:FindFirstChildOfClass("SurfaceAppearance") and
  (p.Name=="MeshRail" or p.Name=="Closure rail" or p.Name=="Blade") then
  assert(p.Color:ToHex()==(p.Name=="Blade" and "3c3734" or "3e3631"))
  table.insert(extras,p)
 end
end
assert(#extras==329)
backup:SetAttribute("BladeColor",bladeColor)
for _,p in extras do
 p.Color=Color3.new(1,1,1)
 steel:Clone().Parent=p
end
output:SetAttribute("steelSurfaces",#rails+#extras)
steel:Destroy()
for _,p in templates do p:Destroy() end
return stats
