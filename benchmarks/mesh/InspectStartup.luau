-- Studio Play Server only. Follow parts reported as missing after startup.
-- Logs actual paths before destruction. Do not run alongside other trains.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning(),"Studio Play Server only")
local server=game:GetService("ServerScriptService")
local storage=game:GetService("ServerStorage")
local lib=assert(storage:FindFirstChild("RailroadStock"))
local originals=storage:FindFirstChild("RideOriginals")
local boards=assert(workspace:FindFirstChild("Spawners"))
local log=game:GetService("LogService")
for _,name in {"StockFactory","StockRig","StockRetirement","StockControls"} do
	assert(server:FindFirstChild(name) and server[name]:IsA("ModuleScript"),"Missing "..name)
end
local factory=require(server.StockFactory)
local retirement=require(server.StockRetirement)
local function berth(entry,template)
	local board=entry.board
	if board.Name=="Paradise Freight Spawner" then
		local which={["stock-018"]="Paradise 1",["stock-033"]="Paradise 2",["stock-020"]="Paradise 3"}
		return board.Parent:FindFirstChild(assert(which[template:GetAttribute("StockId")]))
	end
	local selector=entry.gui.ViewportFrame.Script
	local ref=selector:FindFirstChild(template.Track.Value)
	return ref and ref:IsA("ObjectValue") and ref.Value
end
-- Use the production berth projection, including the extension for long consists.
local function clear(sensor,template)
	for _,m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("StockBuild")==1 and m:GetAttribute("StockId") then
			return "Other active train "..m.Name
		end
	end
	if not sensor or not sensor:IsA("BasePart") or not sensor:IsDescendantOf(workspace) then return "No active berth" end
	local frame,size=sensor.CFrame,sensor.Size
	local offsetFrame=template:GetAttribute("StockSpawnFrame")
	local cf,box=nil,template:GetAttribute("StockSpawnSize")
	if typeof(offsetFrame)=="CFrame" and typeof(box)=="Vector3" then
		cf=template:GetPivot()*offsetFrame
	else
		cf,box=template:GetBoundingBox()
	end
	local alongX=size.X>size.Z
	local axis=if alongX then frame.RightVector else -frame.LookVector
	local half=(math.abs(axis:Dot(cf.RightVector))*box.X+math.abs(axis:Dot(cf.UpVector))*box.Y
		+math.abs(axis:Dot(cf.LookVector))*box.Z)*.5
	local offset=axis:Dot(cf.Position-frame.Position)
	local extent=math.max(size.X,size.Z)*.5
	local low,high=math.min(-extent,offset-half),math.max(extent,offset+half)
	frame=frame+axis*((low+high)*.5)
	size=if alongX then Vector3.new(high-low,size.Y,size.Z) else Vector3.new(size.X,size.Y,high-low)
	for _,part in workspace:GetPartBoundsInBox(frame,size) do
		local delta=part.Position-frame.Position
		local inside=true
		for i,dir in {frame.RightVector,frame.UpVector,frame.LookVector} do
			local p,e=part.CFrame,part.Size
			local width=if i==1 then size.X elseif i==2 then size.Y else size.Z
			local span=math.abs(dir:Dot(p.RightVector))*e.X+math.abs(dir:Dot(p.UpVector))*e.Y+math.abs(dir:Dot(p.LookVector))*e.Z
			if math.abs(dir:Dot(delta))*2>width+span then inside=false break end
		end
		if not inside then continue end
		if not part.Anchored then return "Berth occupied by "..part:GetFullName() end
		local ancestor=part:FindFirstAncestorOfClass("Model")
		while ancestor and ancestor~=workspace do
			local track=ancestor:FindFirstChild("Track")
			if (track and track:IsA("StringValue")) or ancestor:FindFirstChildOfClass("Humanoid") then
				return "Berth occupied by "..ancestor:GetFullName()
			end
			ancestor=ancestor:FindFirstAncestorOfClass("Model")
		end
	end
	return nil
end


local numbers={3,39,86,91,99,100,101}
local records={}
local function trace(n,folder)
 local id=string.format("stock-%03d",n)
 local sample,train
 local log={id=id,folder=folder.Name,dropped={},fallHeight=workspace.FallenPartsDestroyHeight}
 local ok,err=pcall(function()
  for _,m in folder:GetChildren() do if m:GetAttribute("StockId")==id then sample=m:Clone() break end end
  assert(sample)
  sample:SetAttribute("UsesStockMouse",nil)
  local tagged={}
  for _,q in sample:GetDescendants() do if q:IsA("BasePart") then
   local i=#tagged+1
   tagged[i]={path=q:GetFullName():sub(#sample.Name+2),class=q.ClassName,position=tostring(q.Position),size=tostring(q.Size),y=q.Position.Y,
    name=q.Name,material=q.Material.Name,color=q.Color:ToHex(),t=q.Transparency,hit=q.CanCollide,tagged=q:GetAttribute("RailMeshParts") or 0,mass=q.Massless and 0 or q.Mass,subs=#q:GetChildren()}
   q:SetAttribute("TrackedTestPart",i)
  end end
  local ref
  for _,p in boards:GetDescendants() do
   if p:IsA("ObjectValue") and p.Name=="Model" and p.Value and p.Value:GetAttribute("StockId")==id then
    ref=p:FindFirstAncestorWhichIsA("ScreenGui") break
   end
  end
  if not ref then
   for _,p in boards:GetDescendants() do if p:IsA("ObjectValue") and p.Name=="Model" and p.Value and p.Value:GetAttribute("StockId")==id then
    local g=p:FindFirstAncestorWhichIsA("ClickDetector")
    if g then ref=g.Script.ScreenGui break end
   end end
  end
  local sensor=assert(ref and ref.ViewportFrame.Script[sample.Track.Value].Value)
  local obstacle=clear(sensor,sample)
  assert(not obstacle,obstacle)
  train=assert(factory.spawn(sample,nil,function() return clear(sensor,sample) end))
  local tracked={}
  for _,q in train:GetDescendants() do if q:IsA("BasePart") and q:GetAttribute("TrackedTestPart") then
   local record=tagged[q:GetAttribute("TrackedTestPart")]
   local root=q.AssemblyRootPart
   record.root=root and root:GetFullName():sub(#train:GetFullName()+2) or "unavailable"
   tracked[q]=record
  end end
  local elapsed=0
  for k=1,25 do
   elapsed+=task.wait(.1)
   for q,record in tracked do
    if not q.Parent then
     record.elapsed=elapsed
     table.insert(log.dropped,record)
     tracked[q]=nil
    elseif q.Position.Y<record.y-2 then record.lastY=q.Position.Y record.velocity=q.AssemblyLinearVelocity.Y end
   end
  end
  log.initial=#tagged
  log.remaining=0
  for q in tracked do if q.Parent then log.remaining+=1 end end
 end)
 if train then train:Destroy() end
 if sample then sample:Destroy() end
 run.Heartbeat:Wait()
 log.cleaned=(not train or not train.Parent) and (not sample or not sample.Parent)
 if not ok then log.error=tostring(err) end
 table.insert(records,log)
end
for _,i in numbers do
 for _,source in {lib,originals} do trace(i,source) end
 if records[#records].error then break end
end
return game.HttpService:JSONEncode(records)
