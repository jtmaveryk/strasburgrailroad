-- Studio Play server. Each batch is a small, inert set of two matched render copies.
-- Never insert templates in Workspace. Client handles the camera and temporary local clones.
local keys={83,29,41}
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==5690559708)
local rep=game.ReplicatedStorage
local storage=game.ServerStorage
assert(#keys>=1 and #keys<=6 and #game.Players:GetPlayers()==1)
assert(not rep:FindFirstChild("RailRenderPairs"))
local folder=Instance.new("Folder")
folder.Name="RailRenderPairs"
folder:SetAttribute("RenderTrial",true)
local function find(id,converted)
 local source=if converted then storage.RailroadStock else storage.RideOriginals
 for _,m in source:GetChildren() do
  if m:GetAttribute("StockId")==id then
   assert(m:IsA("Model") and (m:GetAttribute("RailMeshVersion")==1)==converted)
   return m
  end
 end
 if not converted and storage:FindFirstChild("RenderOriginals") then
  for _,m in storage.RenderOriginals:GetChildren() do
   if m:GetAttribute("StockId")==id and not m:GetAttribute("RailMeshVersion") then return m end
  end
 end
 error("No paired source for "..id)
end
local function prepare(source,name)
 local clone=assert(source:Clone())
 clone.Name=name
 for _,p in clone:GetDescendants() do
  if not p:IsDescendantOf(clone) then continue end
  if p:IsA("BasePart") then
   p.Anchored=true
   p.CanCollide=false
   p.CanTouch=false
   p.CanQuery=false
  elseif p:IsA("LuaSourceContainer") or p:IsA("JointInstance") or p:IsA("WeldConstraint")
    or p:IsA("Constraint") or p:IsA("Sound") or p:IsA("ParticleEmitter")
    or p:IsA("Beam") or p:IsA("Trail") or p:IsA("Light") or p:IsA("Smoke") or p:IsA("Fire")
    or p:IsA("Sparkles") or p:IsA("BodyMover") or p:IsA("ProximityPrompt") or p:IsA("ClickDetector")
    or p:IsA("ValueBase") or p:IsA("BillboardGui") then
   if p:FindFirstChildWhichIsA("BasePart",true) then
    -- Both No. 611s keep the horn geometry under a script.
    local container=Instance.new("Folder")
    container.Name=p.Name
    container.Parent=p.Parent
    for _,item in p:GetChildren() do item.Parent=container end
   end
   p:Destroy()
  end
 end
 local parts,faces,visible=0,0,0
 for _,p in clone:GetDescendants() do
  if p:IsA("BasePart") then
   parts+=1
   if p.Transparency<1 then visible+=1 end
   faces+=p:GetAttribute("RailMeshFaces") or 0
  end
 end
 assert(parts>0 and visible>0)
 clone:SetAttribute("CheckParts",parts)
 clone:SetAttribute("CheckDescendants",#clone:GetDescendants())
 clone.Parent=folder
 return {parts=parts,visible=visible,faces=faces}
end
local result={}
for _,n in keys do
 local id=string.format("stock-%03d",n)
 local a,b=find(id,false),find(id,true)
 assert(a.Name==b.Name and not folder:FindFirstChild(id.."A"))
 local left=prepare(a,id.."A")
 local right=prepare(b,id.."B")
 assert(left.faces==0 and right.faces>0)
 table.insert(result,{id=id,name=a.Name,before=left,after=right})
 task.wait()
end
folder:SetAttribute("CheckDescendants",#folder:GetDescendants())
folder.Parent=rep
return game.HttpService:JSONEncode(result)
