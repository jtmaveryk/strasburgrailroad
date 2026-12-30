-- Studio Play server. Only the private, empty Station 2 lane. Each diesel backs onto
-- an actual car, pulls at one notch and stops. Flip only detached engine copies to
-- test both couplers against the same car and direction of travel.
local plan={}
for trial=1,2 do
 for _,id in {"stock-053","stock-065"} do
  for _,flip in {false,true} do
   local currentFirst=(trial==1)==flip
   for pass=1,2 do
    table.insert(plan,{id=id,lib=if (pass==1)==currentFirst then "RailroadStock" else "RideOriginals",flip=flip,forward=1})
   end
  end
 end
end
local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer(), "Play server only")
local lib
local factory = require(game.ServerScriptService.StockFactory)
local cars = {["stock-026"]=true,["stock-029"]=true,["stock-056"]=true,["stock-028"]=true,["stock-090"]=true}
local center, rail = 19.1548, 1.3284
local function original(id)
	for _, t in lib:GetChildren() do
		if t:GetAttribute("StockId")==id then return t end
	end
	error("Template missing "..id)
end
local function clearLane()
	for _,m in workspace:GetChildren() do
		assert(not m:GetAttribute("StockId"), "Clear active stock before this test")
	end
	for _,p in workspace:GetPartBoundsInBox(CFrame.new(270,15,center),Vector3.new(550,26,14.5)) do
		assert(not p.CanCollide, "Station 2 obstructed by "..p:GetFullName())
	end
	for x=20,520,50 do
		for _,z in {15.84,22.48} do
			local h=workspace:Raycast(Vector3.new(x,2.2,z),Vector3.new(0,-2,0))
			assert(h and h.Instance.Name=="MeshRail" and math.abs(h.Position.Y-rail)<.035,"Station 2 track changed")
		end
	end
end
local function checkPlayers()
	for _,player in game.Players:GetPlayers() do
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local p=root.Position
		assert(p.X < -15 or p.X > 550 or math.abs(p.Z-center)>10 or p.Y>35, "Player in test lane")
	end
end
local function coupler(model, front)
	local best
	for _,p in model:GetDescendants() do
		if p.Name=="Connect" and p:IsA("BasePart") and p:GetAttribute("StockCoupler") then
			if not best or (front and p.Position.X>best.Position.X) or (not front and p.Position.X<best.Position.X) then
				best=p
			end
		end
	end
	assert(best and best:FindFirstChild("RopeConstraint") and best:FindFirstChild("Attachment"))
	return best
end
local function isWheel(p)
	return p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and
		(p.Name=="Wheel Collide" or p.Name=="Collider") and p.Size.Y<5
end
local function truncate(copy,id)
	assert(cars[id] and not copy.Parent)
	local choice
 local leading=coupler(copy,true)
 for _,child in copy:GetChildren() do
  if child:IsA("Model") then
   if leading:IsDescendantOf(child) then choice=child else child:Destroy() end
  end
 end
 assert(choice,"No leading carriage")
 local carName=choice.Name
 if carName=="Model" then
  local nested=choice:FindFirstChildWhichIsA("Model")
  if nested then carName=nested.Name end
 end
 copy:SetAttribute("CoastCar",carName)
 copy:SetAttribute("CoastX",leading.Position.X)
	local top=coupler(copy,true)
	local n,y,z=0,0,0
	for _,p in copy:GetDescendants() do
		if isWheel(p) then
			n+=1
			y+=p.Position.Y-p.Size.Y*.5
			z+=p.Position.Z
		end
	end
	assert(n==8 or n==12)
	-- Translate only the detached template to the clear straight. Orientations stay authored.
	copy:PivotTo(copy:GetPivot()+Vector3.new(116-top.Position.X,rail+.05-y/n,center-z/n))
end
-- Original physical properties of just the four named cars, measured before installation.
local function own(model)
	local seen={}
	for _,p in model:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local root=assert(p.AssemblyRootPart)
		assert(root:IsDescendantOf(model) and not root.Anchored)
		if not seen[root] then
			seen[root]=true
			assert(root:CanSetNetworkOwnership())
			if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner() then root:SetNetworkOwner(nil) end
		end
	end
end
local function lineup(m)
 local lo,hi,count=math.huge,-math.huge,0
 for _,p in m:GetDescendants() do
  if p:IsA("Part") and p.CanCollide and p.CollisionGroup=="Default"
   and p.Shape==Enum.PartType.Cylinder and math.abs(p.CFrame.RightVector.Z)>.95
   and p.Position.Y-p.Size.Y*.5<2.5 then
   assert(math.abs(p.Size.X-7.2)<.01)
   count+=1
   lo=math.min(lo,p.Position.Z)
   hi=math.max(hi,p.Position.Z)
  end
 end
 assert(count==4 and hi-lo<.02,"Unexpected wheel gauge")
 local tip=coupler(m,false)
 m:PivotTo(m:GetPivot()+Vector3.new(118.4-tip.Position.X,0,center-(lo+hi)*.5))
end
local results={}
for _,request in plan do
 assert((request.lib=="RailroadStock" or request.lib=="RideOriginals") and
  (request.id=="stock-053" or request.id=="stock-065") and math.abs(request.forward)==1)
 lib=game.ServerStorage[request.lib]
 local row={test=request,stage="start",maxGap=0,drift=0,frames=0}
 local cleanup={}
 local function keep(obj)
  table.insert(cleanup,obj)
  return obj
 end
 local ok,err=pcall(function()
  clearLane()
  checkPlayers()
  local vehicle=keep(original(request.id):Clone())
  local copy=keep(original("stock-026"):Clone())
  truncate(copy,"stock-026")
  -- Rotate the complete detached template in world space, retaining its authored height.
  if request.flip then
   local p=vehicle:GetPivot()
   vehicle:PivotTo(CFrame.new(p.Position)*CFrame.Angles(0,math.pi,0)*p.Rotation)
  end
  lineup(vehicle)
  vehicle:SetAttribute("UsesStockMouse",nil)
  copy:SetAttribute("UsesStockMouse",nil)
  local coach=keep(assert(factory.spawn(copy,nil)))
  run.Heartbeat:Wait() own(coach)
  local engine=keep(assert(factory.spawn(vehicle,nil)))
  run.Heartbeat:Wait() own(engine)
  local seat
  for _,p in engine:GetDescendants() do
   if p:GetAttribute("StockCab") then assert(not seat) seat=p end
  end
  local proxy=assert(seat.Parent:FindFirstChild("GOING",true))
  local a,b=coupler(engine,false),coupler(coach,true)
  local other=coupler(engine,true)
  row.name=engine.Name
  row.engine=engine:GetAttribute("RailMeshVersion") or 0
  row.coach=coach:GetAttribute("RailMeshVersion") or 0
  row.car=coach:GetAttribute("CoastCar")
  row.authoredX=coach:GetAttribute("CoastX")
  row.canTouch=a.CanTouch
  local moving=request.forward*(if request.flip then -1 else 1)
  local function gear(notch,direction)
   proxy.MaxSpeed=seat.MaxSpeed*notch/8
   proxy.Torque=seat.Torque
   proxy.Throttle=direction*moving
   seat.Locotrol:Fire({Th=notch/8,Rev=direction*moving,Br=1})
  end
  local function linked()
   return (a.RopeConstraint.Enabled and a.RopeConstraint.Attachment0==a.Attachment
    and a.RopeConstraint.Attachment1==b.Attachment)
    or (b.RopeConstraint.Enabled and b.RopeConstraint.Attachment0==b.Attachment
    and b.RopeConstraint.Attachment1==a.Attachment)
  end
  local timer=0
  local function step(checkLink)
   local dt=run.PostSimulation:Wait()
   timer+=dt
   row.frames+=1
   checkPlayers()
   assert(timer<28 and engine.Parent==workspace and coach.Parent==workspace and
    not proxy:GetNetworkOwner() and not b:GetNetworkOwner() and not seat.Occupant and not proxy.Occupant,
    "Time limit, rider or train changed")
   row.drift=math.max(row.drift,math.abs(a.Position.Z-center),math.abs(b.Position.Z-center))
   assert(row.drift<2 and a.Position.Y>2.5 and a.Position.Y<10 and other.Position.X<515
    and b.Position.X>90 and b.Position.X<415,"Left test lane")
   if checkLink then
    assert(linked(),"Coupling opened during pull")
    row.maxGap=math.max(row.maxGap,(a.Attachment.WorldPosition-b.Attachment.WorldPosition).Magnitude)
   end
   return dt
  end
  row.stage="setup"
  while timer<1.8 do step(false) end
  assert(not linked(),"Started coupled")
  row.start={a.Position.X,a.Position.Y,a.Position.Z,b.Position.X,b.Position.Y,b.Position.Z}
  local first=timer
  local startX=a.Position.X
  gear(1,-1)
  row.stage="contact"
  while not linked() and timer-first<3 and a.Position.X>startX-5 and a.Position.X>b.Position.X-1 do step(false) end
  row.approach=startX-a.Position.X
  row.contactTime=timer-first
  row.coupled=linked()
  row.distance=(a.Position-b.Position).Magnitude
  gear(0,0)
  if not row.coupled then return end
  row.outgoing=a.RopeConstraint.Attachment1==b.Attachment
  row.incoming=b.RopeConstraint.Attachment1==a.Attachment
  local t=timer
  while timer-t<.9 do step(true) end
  row.stage="pull"
  gear(1,1)
  t=timer
  local at=b.Position.X
  while timer-t<4.5 do step(true) end
  row.travel=b.Position.X-at
  row.speed=proxy.AssemblyLinearVelocity.X
  row.trailing=b.AssemblyLinearVelocity.X
  row.pulled=row.travel>6 and math.min(row.speed,row.trailing)>1
  row.stage="brake"
  gear(0,0)
  t=timer
  local stable=0
  while timer-t<8 and stable<.4 do
   local dt=step(true)
   if math.max(proxy.AssemblyLinearVelocity.Magnitude,b.AssemblyLinearVelocity.Magnitude)<.45 then
    stable+=dt
   else stable=0 end
  end
  row.stopped=stable>=.4
  row.connected=linked()
  row.stopTime=timer-t
  row.stage="complete"
 end)
 for i=#cleanup,1,-1 do cleanup[i]:Destroy() end
 run.Heartbeat:Wait()
 row.cleaned=true
 for _,obj in cleanup do
  if obj.Parent or require(game.ServerScriptService.StockRetirement).tracked(obj) then row.cleaned=false end
 end
 if not ok then row.error=tostring(err) end
 row.passed=ok and row.cleaned and row.coupled and row.pulled and row.connected and row.stopped or false
 table.insert(results,row)
 if not row.cleaned or not ok then break end
 task.wait(.4)
end
return game:GetService("HttpService"):JSONEncode(results)
