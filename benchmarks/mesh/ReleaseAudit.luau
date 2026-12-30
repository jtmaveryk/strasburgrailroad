-- Run after cleanup in Studio Edit. This inventory does not need the conversion session.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and game.GameId==2011016935 and run:IsStudio() and not run:IsRunning())
assert(game.CreatorType==Enum.CreatorType.Group and game.CreatorId==445190)
local storage=game.ServerStorage
local lib=storage.RailroadStock
local counters={active=0,stock=0,ride=0,axles=0,models=0,mesh=0,triangles=0,unique=0,switchContacts=0,switches=0,
 supports=0,sounds=0,contacts=0,world=0,stored=0,worldMuted=0,stockMuted=0,otherMuted=0,parts=0,unions=0}
local result={place=game.PlaceId,version=game.PlaceVersion,group=game.CreatorId,counts=counters,
 assets={},issues={},temporary={},activeIDs={},missingSwitchIds={},untouchable={},supportIDs={},aligned={},mounts={}}
local function failure(p,tag)
 table.insert(result.issues,tag.." "..p:GetFullName())
end
for _,n in {"FleetWork","RailMeshWorkshop","RideOriginals","RenderOriginals","RailRenderPairs","Strasburg Visual Check","CabTrial"} do
 for _,r in {storage,game.ReplicatedStorage,workspace} do
  if r:FindFirstChild(n) then table.insert(result.temporary,r.Name.."."..n) end
 end
end
for _,m in lib:GetChildren() do
 local id=m:GetAttribute("StockId")
 if not id or not m:IsA("Model") or m:GetAttribute("RailMeshVersion")~=1 then failure(m,"Stock catalog") continue end
 counters.stock+=1
 if m:GetAttribute("StockBuild")==1 then
  counters.active+=1
  table.insert(result.activeIDs,id)
  if typeof(m:GetAttribute("StockSpawnFrame"))~="CFrame" or typeof(m:GetAttribute("StockSpawnSize"))~="Vector3" then
   failure(m,"Spawn bounds")
  end
 end
 if m:GetAttribute("RideBalance") then counters.ride+=1 end
 for _,o in m:GetDescendants() do
  if o:IsA("BasePart") then
   counters.parts+=1
   local saved=o:GetAttribute("OriginalAxleContact")
   if saved then
    local diff=if typeof(saved)=="CFrame" then o.Position-saved.Position else Vector3.zero
    if typeof(saved)~="CFrame" or (id~="stock-004" and id~="stock-061") or o.Name~="Collider" or
     not o:IsA("Part") or o.Shape~=Enum.PartType.Cylinder or o.Transparency~=1 or not o.CanCollide
     or not o.CanTouch or not o.Anchored or math.abs(diff.X)>.0001 or math.abs(diff.Y)>.0001 or
     diff.Z<.415 or diff.Z>.421 or not o.CFrame.Rotation:FuzzyEq(saved.Rotation,.0001) then
     failure(o,"Wheel contact alignment")
    end
    result.aligned[id]=(result.aligned[id] or 0)+1
   end
   if o:IsA("UnionOperation") then counters.unions+=1 end
   if o:GetAttribute("StockCoupler") and m:GetAttribute("StockBuild")==1 then
    counters.contacts+=1
    if not o.CanTouch then table.insert(result.untouchable,id) end
   end
  elseif o:IsA("Attachment") and o:GetAttribute("OriginalCouplerPosition") then
   local home=o:GetAttribute("OriginalCouplerPosition")
   local parent=o.Parent
   local rope=parent:FindFirstChildWhichIsA("RopeConstraint")
   if typeof(home)~="Vector3" or math.abs(home.Z-.325)>.001
    or (o.Position-Vector3.new(home.X,home.Y,-home.Z)).Magnitude>.0001
    or not parent:GetAttribute("StockCoupler") or parent.Name~="Connect" or parent.CanCollide or not parent.CanTouch
    or not rope or not rope.Enabled or rope.Attachment0~=o or rope.Attachment1~=o or math.abs(rope.Length-.996)>.001 then
    failure(o,"Coupler offset")
   end
   result.mounts[id]=(result.mounts[id] or 0)+1
  elseif o.Name=="StockRigSupport" and o:IsA("ObjectValue") then
   counters.supports+=1
   if not o.Parent:IsA("BasePart") or not o.Value or not o.Value:IsA("BasePart")
    or o.Value==o.Parent or not o.Value:IsDescendantOf(m) then failure(o,"Support") end
   result.supportIDs[id]=(result.supportIDs[id] or 0)+1
  end
 end
end
local expected={["stock-032"]=8,["stock-033"]=10,["stock-098"]=4}
for id,count in expected do
 if result.mounts[id]~=count then failure(lib,"Missing coupler offset "..id) end
end
for id in result.mounts do if not expected[id] then failure(lib,"Unexpected coupler offset "..id) end end
table.sort(result.activeIDs)
for _,root in {workspace,storage,game.ReplicatedStorage,game.StarterGui} do
 for i,p in root:GetDescendants() do
  if i%8000==0 then task.wait() end
  if p:GetAttribute("RailMeshVersion")==1 then counters.models+=1 end
  if p:GetAttribute("RailMeshFaces") then
   if not p:IsA("MeshPart") then failure(p,"Expected a mesh") continue end
   local id=p.MeshId:match("%d+")
   local n=p:GetAttribute("RailMeshFaces")
   if not id or type(n)~="number" or n<1 or n>15800 or not p:GetAttribute("RailMeshParts") then
    failure(p,"Geometry metadata") continue
   end
   local yard=id=="118423058516550"
   if yard and (not p.Anchored or p.Name~="Axle" or p.CollisionFidelity~=Enum.CollisionFidelity.Box or
    not p:IsDescendantOf(workspace["Man Made Objects"]["Yard scrap"])) then failure(p,"Yard wheelset") end
   if p.CanCollide or p.CanTouch or p.CanQuery~=yard or not p.Massless or p.RenderFidelity~=Enum.RenderFidelity.Automatic then
    failure(p,"Mesh physics or rendering")
   end
   local a=result.assets[id]
   if not a then
    a={0,n}
    result.assets[id]=a
    counters.unique+=1
   end
   if n~=a[2] then failure(p,"Face metadata mismatch") end
   a[1]+=1
   counters.mesh+=1
   counters.triangles+=n
   if id=="118423058516550" then counters.axles+=1 end
   if root==workspace then counters.world+=1 elseif root==storage then counters.stored+=1 else failure(p,"Unexpected scope") end
  end
  if p:GetAttribute("RailSwitchContact") then counters.switchContacts+=1 end
  if p:IsA("Sound") and p:GetAttribute("OriginalSoundId") then
   counters.sounds+=1
   if p.SoundId~="" or p:GetAttribute("OriginalPlaying")==nil or not p:GetAttribute("SoundFailure") then
    failure(p,"Audio recovery information")
   end
   if root==workspace then counters.worldMuted+=1
   elseif p:IsDescendantOf(lib) then counters.stockMuted+=1 else counters.otherMuted+=1 end
  elseif p:IsA("Script") and p:GetAttribute("OriginalEnableSound") then
   counters.switches+=1
   if not p.Source:find("187120161",1,true) or not p.Source:find("local enableSound = false",1,true) then
    table.insert(result.missingSwitchIds,p:GetFullName())
   end
  end
 end
end
return game.HttpService:JSONEncode(result)
