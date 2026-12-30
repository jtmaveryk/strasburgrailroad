-- Play Server on the empty main. Measure an uncoupled car with one initial
-- forward impulse. The car uses ordinary friction after release. Rotating axles
-- start at matching speed. This is a coast sensitivity test, separate from the
-- locomotive-powered tests and independent of throttle or brake behavior.
local config = {id="stock-090", speed=-20, catalogs={"RideOriginals","RailroadStock"}, candidates={}}
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning())
assert(table.find({"stock-026","stock-029","stock-056","stock-090","stock-028"},config.id))
assert(config.speed<0 and config.speed>=-30)
local counts={["stock-026"]=7,["stock-029"]=9,["stock-056"]=5,["stock-090"]=4,["stock-028"]=3}
local factory=require(game.ServerScriptService.StockFactory)
local storage=game.ServerStorage
local players=game.Players
local json=game.HttpService
local rail,midZ=28.3448,.404
local function clear()
 for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId")) end
 for _,pl in players:GetPlayers() do assert(pl.Character.HumanoidRootPart.Position.X> -7000) end
 for _,p in workspace:GetPartBoundsInBox(CFrame.new(-9210,42,midZ),Vector3.new(740,24,15)) do
  assert(not p.CanCollide,"Obstruction in coast lane")
 end
 for x=-9540,-8880,30 do
  for _,side in {-1,1} do
   local hit=workspace:Raycast(Vector3.new(x,rail+1.5,midZ+side*3.328),Vector3.new(0,-3,0))
   assert(hit and hit.Instance.Name=="MeshRail" and math.abs(hit.Position.Y-rail)<.1,"Coast lane gap")
  end
 end
end
local function template(folder,id)
	local match
	for _,m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("StockId")==id then
			assert(not match,"Duplicate "..id)
			match=m
		end
	end
	assert(match and match:GetAttribute("StockBuild"),"No factory template for "..id)
	return match
end
local function wheel(p)
	return p:IsA("Part") and p.Shape==Enum.PartType.Cylinder and p.CanCollide
		and (p.Name=="Wheel Collide" or p.Name=="Collider" or p.Name=="N5bGlider") and p.Size.Y<5
end
local function ends(model)
	local list={}
	for _,p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name=="Connect" and p:GetAttribute("StockCoupler") then
			local rope=p:FindFirstChild("RopeConstraint")
			assert(p.CanTouch and rope and rope.Enabled and rope.Attachment0 and rope.Attachment0==p:FindFirstChild("Attachment"))
			table.insert(list,p)
		end
	end
	assert(#list==2,"Expected two stock couplers on "..model.Name)
	if list[1].Position.X<list[2].Position.X then return list[1],list[2] end
	return list[2],list[1]
end
local function carsInOrder(train,turned)
	local cars={}
	for _,car in train:GetChildren() do
		if not car:IsA("Model") then continue end
		local low,high=ends(car)
		local data={model=car,front=turned and low or high,back=turned and high or low,wheels={}}
		for _,p in car:GetDescendants() do
			if wheel(p) then table.insert(data.wheels,p) end
		end
		assert(#data.wheels==8 or #data.wheels==12 or (#data.wheels==4 and config.id=="stock-098")
			or (#data.wheels==2 and config.id=="stock-004" and data.wheels[1].Name=="N5bGlider"),"Unexpected wheel count")
		table.insert(cars,data)
	end
	assert(#cars==counts[config.id],"Incomplete consist")
	table.sort(cars,function(a,b)
		if turned then return a.front.Position.X<b.front.Position.X end
		return a.front.Position.X>b.front.Position.X
	end)
	return cars
end

-- Physics candidates are only tested on a detached copy of the indicated rolling stock.
-- Leave original geometry, hinges, motor settings, wheel traction and network ownership alone.
local function adjustTrial(copy,setting)
 local id=copy:GetAttribute("StockId")
 assert(copy and not copy.Parent and not copy:FindFirstChildWhichIsA("VehicleSeat",true))
 local trucks,wheels,total,delta=0,0,0,0
 local function soft(p,value)
  local f=p.CurrentPhysicalProperties
  local old=p.Mass
  p.CustomPhysicalProperties=PhysicalProperties.new(value or f.Density,f.Friction,0,f.FrictionWeight,100,f.AcousticAbsorption)
  wheels+=1
  return p.Mass-old
 end
 if setting=="coach" or setting=="coach05" or setting=="coach08" then
  local share=if setting=="coach05" then .05 elseif setting=="coach08" then .08 else .03
  assert(id=="stock-090" and not copy:GetAttribute("RideBalance"))
  for _,holder in copy:GetDescendants() do
   if holder.Name~="Wheel Holder" or not holder:IsA("BasePart") then continue end
   assert(not holder.Massless and holder.Mass>25000 and holder.Transparency==1)
   local hits,mass={},0
   for _,o in holder.Parent:GetDescendants() do
    if o.Name=="Wheel Collide" and o:IsA("Part") then
     assert(o.Shape==Enum.PartType.Cylinder and o.CanCollide and not o.Massless)
     table.insert(hits,o)
     mass+=o.Mass
    end
   end
   assert(#hits==4 or #hits==6)
   local base=holder.Mass
   local scale=1+base*share/mass
   local extra=0
   for _,p in hits do
    extra+=soft(p,math.min(100,p.CurrentPhysicalProperties.Density*scale))
   end
   local f=holder.CurrentPhysicalProperties
   holder.CustomPhysicalProperties=PhysicalProperties.new(f.Density*(1-extra/base),f.Friction,
      f.Elasticity,f.FrictionWeight,f.ElasticityWeight,f.AcousticAbsorption)
   delta+=math.abs(holder.Mass-base+extra)
   total+=extra
   trucks+=1
  end
  assert(trucks==8 and wheels==40 and delta<.05)
 elseif setting=="truck12" or setting=="truck25" or setting=="truck05" then
  local expected={["stock-098"]=5,["stock-032"]=4,["stock-033"]=5}
  assert(expected[id] and not copy:GetAttribute("RideBalance"))
  local fraction=assert(tonumber(setting:sub(6)))/100
  local function add(part,surplus)
   assert(not part.Massless)
   local f,old=part.CurrentPhysicalProperties,part.Mass
   local density=math.min(100,f.Density*(1+surplus/old))
   assert(density>0)
   part.CustomPhysicalProperties=PhysicalProperties.new(density,f.Friction,f.Elasticity,f.FrictionWeight,f.ElasticityWeight,f.AcousticAbsorption)
   return part.Mass-old
  end
  for _,car in copy:GetChildren() do
   if not car:IsA("Model") then continue end
   local holders,body={},nil
   for _,p in car:GetDescendants() do
    if not p:IsA("BasePart") then continue end
    if p.Name=="Swivel Part" or p.Name=="Truck Holder" then
     table.insert(holders,p)
    elseif not p.Massless and not p:FindFirstAncestor("Truck") and not p:FindFirstAncestor("Truck ")
        and not p:FindFirstAncestor("Axle") and (not body or p.Mass>body.Mass) then
     body=p
    end
   end
   assert(#holders==2 and body)
   -- Leave the light flat and the legacy massless swivels as authored.
   if id=="stock-098" and (holders[1].Massless or body.Mass<2000) then
    assert((holders[1].Massless and holders[2].Massless) or body.Name=="Deck")
    continue
   end
   assert(not holders[1].Massless and not holders[2].Massless and not holders[1].CanCollide and not holders[2].CanCollide)
   assert(math.abs(holders[1].Mass-holders[2].Mass)<.1)
   assert(body.Position.Y>holders[1].Position.Y and body.Position.Y>holders[2].Position.Y)
   local amount=body.Mass*fraction/2
   local applied=add(holders[1],amount)+add(holders[2],amount)
   local removed=add(body,-applied)
   trucks+=2
   total+=applied
   delta+=math.abs(removed+applied)
  end
  assert(trucks==expected[id]*2 and delta<.1)
 elseif setting=="rebound" then
  local whitelist={["stock-058"]=32,["stock-090"]=40,["stock-028"]=24,["stock-032"]=32,
     ["stock-033"]=40,["stock-098"]=40,["stock-018"]=24,["stock-019"]=40,["stock-020"]=32}
  assert(whitelist[id])
  for _,p in copy:GetDescendants() do
   if p:IsA("Part") and p.CanCollide and p.Shape==Enum.PartType.Cylinder and p.Size.Y<5 and
     (p.Name=="Wheel Collide" or p.Name=="Collider") then
    delta+=math.abs(soft(p))
   end
  end
  assert(wheels==whitelist[id] and delta<.05)
 else
  error("Unknown candidate")
 end
 return {id=id,setting=setting,trucks=trucks,wheels=wheels,moved=total,massError=delta}
end

local function trial(name,candidate)
 local sample,model
 local row={id=config.id,catalog=name,speed=config.speed,candidate=candidate}
 local ok,err=pcall(function()
  clear()
  sample=template(storage[name],config.id):Clone()
  sample:SetAttribute("UsesStockMouse",nil)
  if candidate then
   assert(name=="RailroadStock")
   row.tune=adjustTrial(sample,candidate)
  end
  local list=carsInOrder(sample,false)
  local selected=list[1]
  for i,c in list do if i~=1 then c.model:Destroy() end end
  row.name=selected.model.Name
  row.authoredX=selected.front.Position.X
  local height,average=math.huge,0
  for _,p in selected.wheels do
   height=math.min(height,p.Position.Y-p.Size.Y*.5)
   average+=p.Position.Z
  end
  row.wheels=#selected.wheels
  sample:PivotTo(sample:GetPivot()+Vector3.new(-8990-selected.front.Position.X,rail+.035-height,midZ-average/row.wheels))
  model=assert(factory.spawn(sample,nil))
  sample:Destroy() sample=nil
  run.Heartbeat:Wait()
  local roots,axle={},{}
  local body
  local wheels=0
  for _,p in model:GetDescendants() do
   if p:IsA("BasePart") then
    local root=assert(p.AssemblyRootPart)
    assert(root:IsDescendantOf(model) and not root.Anchored and root:CanSetNetworkOwnership())
    if not roots[root] then
     if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner() then root:SetNetworkOwner(nil) end
     roots[root]=true
    end
    if wheel(p) then
     wheels+=1
     axle[root]=p
    elseif p:GetAttribute("StockCoupler") then
     if not body or p.Position.X>body.Position.X then body=p end
    end
    assert(not p:IsA("Seat") or not p.Occupant)
   end
  end
  assert(wheels==row.wheels and body)
  task.wait(1.7)
  row.start=body.Position.X row.z=body.Position.Z row.idle=body.AssemblyLinearVelocity.Magnitude
  assert(row.idle<1,"Car must start settled")
  local moving=0
  for root in roots do
   assert(root.Parent and not root:GetNetworkOwner())
   local p=axle[root]
   if p and config.id~="stock-028" then
    local axis=p.CFrame.RightVector
    assert(math.abs(axis.Z)>.98 and body.AssemblyRootPart~=root)
    root.AssemblyAngularVelocity=axis*(-config.speed*math.sign(axis.Z)/(.5*p.Size.Y))
    moving+=1
   end
   root:ApplyImpulse(Vector3.new((config.speed-root.AssemblyLinearVelocity.X)*root.AssemblyMass,0,0))
  end
  assert(config.id=="stock-028" or moving*2==wheels)
  row.rollingAxles=moving
  row.track={}
  local elapsed,quiet=0,0
  local checkpoints={.25,1,3.25,5,10,15,20}
  local peak=0
  while elapsed<20 and quiet<.5 do
   local dt=run.PostSimulation:Wait() elapsed+=dt
   local v=body.AssemblyLinearVelocity
   local pos=body.Position
   assert(pos.X> -9500 and pos.X< -8900 and math.abs(pos.Z-row.z)<3 and not body:GetNetworkOwner())
   peak=math.max(peak,row.start-pos.X)
   if math.abs(v.X)<.35 then quiet+=dt else quiet=0 end
   local j=#row.track+1
   if checkpoints[j] and elapsed>=checkpoints[j] then
    table.insert(row.track,{t=elapsed,v=v.X,x=row.start-pos.X})
   end
  end
  row.speedAtEnd=body.AssemblyLinearVelocity.X
  row.travel=peak row.elapsed=elapsed row.stopped=quiet>=.5
  row.balance=model:GetAttribute("RideBalance") or 0
  row.version=model:GetAttribute("RailMeshVersion") or 0
 end)
 if sample then sample:Destroy() end
 if model then model:Destroy() end
 row.cleaned=not model or model.Parent==nil
 row.pass=ok and row.cleaned
 if not ok then row.error=tostring(err) end
 return row
end
local out={}
for _,name in config.catalogs do
 local result=trial(name)
 table.insert(out,result)
 if not result.pass then return json:JSONEncode(out) end
end
for _,setting in config.candidates do
 local result=trial("RailroadStock",setting)
 table.insert(out,result)
 if not result.pass then break end
end
return json:JSONEncode(out)
