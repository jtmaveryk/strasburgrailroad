local lib=game.ServerStorage.RailroadStock
local desc,allowed={},{}
local r={models=0,refs=0,unavailable=0,ids=0,missing={},duplicate={},unaddressed={},unlistedIds={},tags={},counts={}}
local function note(k,n) r.counts[k]=(r.counts[k] or 0)+(n or 1) end
for _,ref in workspace.Spawners:GetDescendants() do
 if ref:IsA("ObjectValue") and ref.Name=="Model" then
  local v=ref.Value
  if v then
   if v.Parent~=lib or ref:GetAttribute("StockId")~=v:GetAttribute("StockId") then table.insert(r.missing,ref:GetFullName()) end
   r.refs+=1 allowed[v]=true
  else r.unavailable+=1 end
 end
end
for _,m in lib:GetChildren() do
 r.models+=1
 local id=m:GetAttribute("StockId")
 if not id or desc[id] then table.insert(r.duplicate,m.Name) end
 desc[id]=m
 if m:GetAttribute("StockBuild")~=1 then
  assert(not m:FindFirstChild("Track") and not allowed[m], "Unbuilt selectable model: "..m.Name)
  table.insert(r.unaddressed,m.Name)
  table.insert(r.unlistedIds,id)
 elseif not allowed[m] then table.insert(r.missing,m:GetFullName()) end
 if allowed[m] then r.ids+=1 end
 local all=m:GetDescendants()
 note("instances",1+#all)
 for _,o in all do
  if o:IsA("BasePart") then
   note("parts")
   if o.CanCollide then note("collision") end
   if o.CanTouch then note("touch") end
   if o.CanQuery then note("query") end
   if o.CastShadow then note("shadow") end
   if o:IsA("Seat") or o:IsA("VehicleSeat") then note("seat") end
   if o:IsA("MeshPart") or o:IsA("PartOperation") then note(o.RenderFidelity.Name) note("col"..o.CollisionFidelity.Name) end
  elseif o:IsA("LuaSourceContainer") then
   note("sources") if o:IsA("ModuleScript") then note("ModuleScript") end if o:IsA("BaseScript") and o.Enabled then note(o.ClassName) end
  elseif o:IsA("Light") then note("lights") if o.Shadows then note("shadowLight") end
  elseif o:IsA("Sound") then note("sound") if o:GetAttribute("OriginalSoundId") then note("muted") end
  elseif o:IsA("ParticleEmitter") then note("emitters") if o.Rate>400 then note("excessive") end
  elseif o:IsA("Weld") or o:IsA("ManualWeld") or o:IsA("WeldConstraint") then
   note("welds")
   if not o.Part0 or not o.Part1 then note("incompleteWeld") end
   if (o.Part0 and not o.Part0:IsDescendantOf(m)) or (o.Part1 and not o.Part1:IsDescendantOf(m)) then note("externalWeld") end
  elseif o:IsA("HingeConstraint") then note("hinges")
   if o.ActuatorType==Enum.ActuatorType.Motor then note("motors") end
  elseif o:IsA("NoCollisionConstraint") then note("noCollision")
  elseif o:IsA("Rotate") then note("axles")
  elseif o:IsA("ObjectValue") and o.Value and o.Value:IsDescendantOf(lib) and not o.Value:IsDescendantOf(m) then note("otherTemplateRef") end
  for _,tag in o:GetTags() do r.tags[tag]=(r.tags[tag] or 0)+1 end
 end
 if r.models%8==0 then task.wait() end
end
r.clientCatalog=#game.ReplicatedStorage:GetDescendants()
return game.HttpService:JSONEncode(r)
