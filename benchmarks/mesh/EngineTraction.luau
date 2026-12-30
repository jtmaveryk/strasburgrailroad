-- Studio Play Server only. Measure factory copies on the empty level main line.
-- One driver notch in each direction, with a zero speed request after each.
-- Follow nextFirst. Use options.only for a subset, catalogs for a single build.
local options={first=1,only=nil,limit=8,catalogs={"RideOriginals","RailroadStock"}}
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local storage=game.ServerStorage
local factory=require(game.ServerScriptService.StockFactory)
local people=game.Players
local json=game.HttpService
local x,y,z=-9050,28.3448,.404
local depth=350
local function check()
 for _,v in workspace:GetChildren() do assert(not v:GetAttribute("StockId"),"Another train is present") end
 for _,p in people:GetPlayers() do
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  assert(root and (root.Position-Vector3.new(x,y,z)).Magnitude>1300,"Keep players away from the test")
 end
 local box=CFrame.new(x,y+14,z)
 for _,p in workspace:GetPartBoundsInBox(box,Vector3.new(depth*2,25,15.5)) do
  assert(not p.CanCollide,"Blocked by "..p:GetFullName())
 end
 for j=-depth,depth,35 do
  for _,side in {-1,1} do
   local ray=Vector3.new(x+j,y+2,z+side*3.328)
   local hit=workspace:Raycast(ray,-Vector3.yAxis*3)
   assert(hit and hit.Instance.Name=="MeshRail" and math.abs(hit.Position.Y-y)<.1,"Missing rail at "..(j+x))
  end
 end
end
local function cab(m)
 local seat
 for _,v in m:GetDescendants() do
  if v:GetAttribute("StockCab") then assert(not seat) seat=v end
 end
 return seat,seat and seat.Parent:FindFirstChild("GOING",true)
end
local function controls(m)
 local motors={}
 for _,v in m:GetDescendants() do
  if v:IsA("HingeConstraint") and v.ActuatorType==Enum.ActuatorType.Motor then
   assert(v.Enabled and v.Attachment0 and v.Attachment1)
   table.insert(motors,v)
  end
 end
 return motors
end
local function lineup(m)
 local seat,proxy=cab(m)
 assert(seat and proxy and seat.MaxSpeed>0 and seat.Torque>0)
 local lo,hi=math.huge,-math.huge
 local n=0
 for _,p in m:GetDescendants() do
  if not (p:IsA("Part") and p.CanCollide and p.CollisionGroup=="Default"
    and p.Shape==Enum.PartType.Cylinder and math.abs(p.CFrame.RightVector.Z)>.95
    and p.Position.Y-p.Size.Y*.5<2.5) then continue end
  lo=math.min(lo,p.Position.Z) hi=math.max(hi,p.Position.Z)
  n+=1
 end
 assert(n>=4 and hi-lo<10,"Unexpected wheel gauge")
 m:PivotTo(m:GetPivot()+Vector3.new(x-proxy.Position.X,y-1.3284,z-(lo+hi)*.5))
 m:SetAttribute("UsesStockMouse",nil)
 return n
end
local function test(template)
 local row={id=template:GetAttribute("StockId"),name=template.Name,catalog=template.Parent.Name,phase="preflight",
  maximumVertical=0,maximumLateral=0,supports=0,detached=0,locked=0,engine=0,errors={}}
 local copy,train,events
 local ok,problem=pcall(function()
  check()
  copy=template:Clone()
  row.contacts=lineup(copy)
  row.phase="spawn"
  events=game:GetService("LogService").MessageOut:Connect(function(msg,level)
   if level==Enum.MessageType.MessageError and (msg:find("Workspace."..row.name,1,true) or msg:find("ServerScriptService.Stock",1,true)) then
    table.insert(row.errors,msg:sub(1,160))
   end
  end)
  train=assert(factory.spawn(copy,nil))
  copy:Destroy()
  local seat,p=cab(train)
  assert(seat and p and not seat.Disabled and p.Anchored==false)
  local motors=controls(train)
  row.motors=#motors
  row.engine=train:GetAttribute("RailMeshVersion") or 0
  row.requested=seat.MaxSpeed/8
  local seen={}
  local mounts={}
  for _,part in train:GetDescendants() do
   if part:IsA("BasePart") then
    if part.Anchored then row.locked+=1 end
    local r=part.AssemblyRootPart
    if r and not r.Anchored and not seen[r] then
     seen[r]=true
     if r:CanSetNetworkOwnership() and (r:GetNetworkOwnershipAuto() or r:GetNetworkOwner()) then r:SetNetworkOwner(nil) end
    end
   elseif part:IsA("ObjectValue") and part.Name=="StockRigSupport" then
    row.supports+=1 table.insert(mounts,part)
   end
  end
  task.wait(1.65)
  assert(p.Parent and not p.Anchored and not p:GetNetworkOwner(),"Cab ownership")
  local start=p.Position
  local function command(direction,notch)
   p.MaxSpeed=seat.MaxSpeed*notch/8
   p.Torque=seat.Torque
   p.Throttle=direction
   seat.Locotrol:Fire({Th=notch/8,Rev=direction,Br=1})
  end
  local function phase(name,direction,notch,duration)
   row.phase=name
   command(direction,notch)
   local elapsed,t,v,w,lowest,highest,n=0,0,0,0,math.huge,-math.huge,0
   local first=p.Position
   while elapsed<duration do
    local dt=run.PostSimulation:Wait()
    elapsed+=dt
    assert(p.Parent and not p:GetNetworkOwner() and not seat.Occupant and not p.Occupant,"Unexpected occupant or owner")
    local pos=p.Position
    row.maximumVertical=math.max(row.maximumVertical,math.abs(pos.Y-start.Y))
    row.maximumLateral=math.max(row.maximumLateral,math.abs(pos.Z-start.Z))
    assert(row.maximumVertical<3 and row.maximumLateral<3 and math.abs(pos.X-x)<depth-110,"Left test corridor")
    if elapsed>=duration*.48 then
     local vel=p.AssemblyLinearVelocity
     t+=dt n+=1 v+=vel.X*dt w+=(vel.Y^2+vel.Z^2)*dt
     lowest=math.min(lowest,vel.X) highest=math.max(highest,vel.X)
    end
   end
   local observed=0
   for _,motor in motors do
    if motor.Enabled and motor.MotorMaxTorque>0 and math.abs(motor.AngularVelocity)>.001 then observed+=1 end
   end
   assert(t>0 and n>1,"Insufficient frame samples")
   row[name]={speed=v/t,min=lowest,max=highest,motion=math.sqrt(w/t),x=p.Position.X-first.X,
    command=p.MaxSpeed,throttle=p.Throttle,active=observed,exit=p.AssemblyLinearVelocity.Magnitude,samples=n}
  end
  phase("forward",1,1,1.8)
  phase("brake",1,0,1.5)
  phase("reverse",-1,1,1.8)
  phase("idle",-1,0,1.5)
  command(0,0)
  row.phase="inspect"
  for _,v in mounts do
   local b,a=v.Parent,v.Value
   if not (a and b and a:IsDescendantOf(train) and b:IsDescendantOf(train)
    and not b.Anchored and a.AssemblyRootPart==b.AssemblyRootPart) then row.detached+=1 end
  end
  local good=row.forward.speed*row.reverse.speed<0 and math.min(math.abs(row.forward.speed),math.abs(row.reverse.speed))>.65
  row.direction=if row.forward.speed>0 then 1 else -1
  row.drive=good
  row.stop=row.brake.exit<.65 and row.idle.exit<.65
  row.motorResponse=row.forward.active==#motors and row.reverse.active==#motors and row.brake.active==0 and row.idle.active==0
  row.phase="complete"
 end)
 if events then events:Disconnect() end
 if train then train:Destroy() end
 if copy then copy:Destroy() end
 run.Heartbeat:Wait() run.Heartbeat:Wait()
 row.cleaned=not train or (train.Parent==nil and not require(game.ServerScriptService.StockRetirement).tracked(train))
 if not ok then row.error=tostring(problem) end
 row.pass=ok and row.cleaned and #row.errors==0 and row.drive and row.stop and row.motorResponse and row.detached==0
 return row
end

local engines={}
for _,name in options.catalogs do
 assert(name=="RideOriginals" or name=="RailroadStock")
 local byId={}
 for _,m in storage[name]:GetChildren() do
  if m:GetAttribute("StockBuild")==1 then
   local n=tonumber(m:GetAttribute("StockId"):sub(7))
   assert(not byId[n])
   if m:FindFirstChildWhichIsA("VehicleSeat",true) and cab(m) then byId[n]=m end
  end
 end
 engines[name]=byId
end
local results={rows={},cleaned=true}
local start=os.clock()
local order=table.clone(options.catalogs)
for i=options.first,101 do
 if options.only and not table.find(options.only,i) then continue end
 if not engines[order[1]][i] then continue end
 if #results.rows>=options.limit or os.clock()-start>190 then results.nextFirst=i break end
 local entry={number=i,trials={}}
 table.insert(results.rows,entry)
 for j=1,#order do
  local name=if i%2==0 then order[j] else order[#order+1-j]
  local r=test(assert(engines[name][i]))
  table.insert(entry.trials,r)
  if not r.cleaned then results.cleaned=false break end
 end
 if not results.cleaned then break end
end
results.elapsed=os.clock()-start
return json:JSONEncode(results)
