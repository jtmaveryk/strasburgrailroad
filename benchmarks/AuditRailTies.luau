assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local root=workspace.RailTies
local storage=game:GetService("ServerStorage").RailTieBackup
local stats={backup=0,liveTextures=0,rails=0,solids=0,ties=0,unions=0,switchTimbers=0,ballastCopies=0}
local seen={}
for _,o in storage:GetDescendants() do
 if o:IsA("Texture") then
  local b=o.Parent
  local original=b.OriginalBed.Value
  assert(o.Texture=="rbxassetid://5458809728" and original:IsDescendantOf(workspace) and not seen[original])
  seen[original]=true
  assert(original.Size==b.Size and original.CanCollide==b.CanCollide and original.CanQuery==b.CanQuery)
  if b.CanCollide or b:FindFirstChildOfClass("Weld") then assert(original.CFrame==b.CFrame) end
  stats.backup+=1
 end
end
for i,o in workspace:GetDescendants() do
 if i%10000==0 then task.wait() end
 if o:IsA("Decal") and (o.Texture:find("5458809728") or o.Parent.Name=="Ties") then stats.liveTextures+=1 end
 if o.Name=="MeshRail" and o:IsA("MeshPart") then stats.rails+=1 end
 if o:IsDescendantOf(root) and o:IsA("BasePart") then
  assert(o.Anchored and not o.CanCollide and not o.CanTouch and not o.CanQuery and o.Transparency==0)
  if o.Name=="Ballast" then stats.ballastCopies+=1 continue end
  stats.solids+=1
  stats.ties+=o:GetAttribute("TieCount")
  if o:IsA("UnionOperation") then
   assert(o.TriangleCount>0)
   stats.unions+=1
  end
  if o.Name=="Switch timber" then stats.switchTimbers+=o:GetAttribute("TieCount") end
 end
end
assert(stats.liveTextures==0 and stats.backup==2145)
assert(stats.solids==root:GetAttribute("solids") and stats.ties==root:GetAttribute("standard")+root:GetAttribute("cagney"))
if root:GetAttribute("steelSurfaces") then
 local records=game.ServerStorage.TrackMeshAssets
 local backup=game.ServerStorage.TrackPerformanceBackup
 local function asset(key)
  return records:GetAttribute(key):match("rbxassetid://%d+")
 end
 local mat=game:GetService("MaterialService")["Strasburg Weathered Oak"]
 for _,key in {"Color","Normal","Roughness"} do
  assert(mat[key.."Map"]==asset("Timber"..key))
 end
 local steel,blades,stands,cagney,meshes,tris,prior,caps=0,0,0,0,0,0,0,0
 for _,p in root:GetDescendants() do
  if not p:IsA("BasePart") or p.Name=="Ballast" then continue end
  assert(p.Material==Enum.Material.Wood and p.MaterialVariant==mat.Name)
  local n=p:GetAttribute("TieCount")
  if p.Name=="Stand timber" then stands+=n end
  if p.Name=="Cagney ties" or (p.Name=="Switch timber" and p.Size.Y<.5) then cagney+=n end
  if p:IsA("MeshPart") then
   assert(p.MeshId==asset("Panel"..n))
   meshes+=1
   tris+=72*n
  else
   tris+=p:IsA("UnionOperation") and p.TriangleCount or 12
  end
 end
 for _,o in backup:GetDescendants() do
  if o.Name=="Worn steel" then caps+=1
  elseif o:IsA("BasePart") and o.Name~="Ballast" then
   prior+=o:IsA("UnionOperation") and o.TriangleCount or 12
  end
 end
 for i,o in workspace:GetDescendants() do
  if i%10000==0 then task.wait() end
  assert(o.Name~="Worn steel" and o.Name~="Panel trial")
  if o:IsA("SurfaceAppearance") and o.Name=="Rail steel" then
   assert(o.Parent.MeshId=="rbxassetid://622973432" and o.Parent.Color==Color3.new(1,1,1))
   for _,key in {"Color","Metalness","Roughness"} do assert(o[key.."Map"]==asset(key)) end
   steel+=1
   if o.Parent.Name=="Blade" then blades+=1 end
  end
 end
 assert(steel==4954 and blades==314 and caps==4625 and #workspace.RailFinish["Stand ballast"]:GetChildren()==6)
 assert(stands==64 and cagney==1741 and meshes==1520 and stats.switchTimbers==1988 and tris==root:GetAttribute("triangles"))
 stats.railSurfaces=steel
 stats.standTimbers=stands
 stats.meshPanels=meshes
 stats.oldTieTriangles=prior
 stats.tieTriangles=tris
 stats.archivedStrips=caps
 if root:GetAttribute("guardSurfaces") then
  local guards=0
  for _,p in workspace.Switches:GetDescendants() do
   if p:IsA("MeshPart") and (p.Name=="Check rail" or p.Name=="Check flare") then
    local sa=p["Guard steel"]
    assert(sa.ColorMap==asset("GuardColor") and sa.RoughnessMap==asset("GuardRoughness"))
    assert(sa.MetalnessMap==asset("Metalness") and p.Color==Color3.new(1,1,1))
    guards+=1
   end
  end
  assert(guards==198)
  stats.guardSurfaces=guards
 end
end
return game:GetService("HttpService"):JSONEncode(stats)
