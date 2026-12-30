-- Studio Play Server. Real engine pulls leading car on the station straight, then
-- both coupler ropes return to their own anchors. This mirrors physical uncoupling
-- without depending on the click UI. No impulses, wheel spin or force overrides.
-- Set the library to RideOriginals for the part-built control. Compare notch 1
-- and notch 3. The test terminates at 8 s if the car continues to roll.
local level=1
local cases = {
	{id="stock-026", variant="installed"},
	{id="stock-029", variant="installed"},
	{id="stock-056", variant="installed"},
	{id="stock-028", variant="installed"},
}
-- END CASES
local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer(), "Play server only")
local lib = game.ServerStorage.RailroadStock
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
	assert(best and best.CanTouch and best:FindFirstChild("RopeConstraint") and best:FindFirstChild("Attachment"))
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
local function variant(copy,test)
	assert(test.variant=="installed")
	return {installed=copy:GetAttribute("RideBalance") or 0}
end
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
local function references(coach)
 local wheels={}
 for _,p in coach:GetDescendants() do if isWheel(p) then table.insert(wheels,p) end end
 assert(#wheels==8 or #wheels==12)
 return {coupler(coach,true)},wheels
end

local results={}
for _,test in cases do
	local row={test=test,phases={},longFrames=0,elapsed=0,maxGap=0,maxDrift=0,maxWheelDeltaY=0}
	local garbage={}
	local function keep(obj)
		table.insert(garbage,obj)
		return obj
	end
	local ok,err=pcall(function()
		clearLane()
		checkPlayers()
		local coachCopy=keep(original(test.id):Clone())
		truncate(coachCopy,test.id)
		row.tuning=variant(coachCopy,test)
		local engineCopy=keep(original("stock-083"):Clone())
		local sourceProxy=assert(engineCopy:FindFirstChild("GOING",true))
		assert(sourceProxy.CFrame.LookVector.X>.99)
		local rear=coupler(engineCopy,false)
		engineCopy:PivotTo(engineCopy:GetPivot()+Vector3.new(118.4-rear.Position.X,0,center-sourceProxy.Position.Z))
		-- Suppress only the global input flag on temporary copies. Retain normal stock bindings.
		engineCopy:SetAttribute("UsesStockMouse",nil)
		coachCopy:SetAttribute("UsesStockMouse",nil)
		local coach=keep(assert(factory.spawn(coachCopy,nil)))
		run.Heartbeat:Wait()
		own(coach)
		local loco=keep(assert(factory.spawn(engineCopy,nil)))
		run.Heartbeat:Wait()
		own(loco)
		local driver=assert(loco:FindFirstChild("Drive",true))
		local proxy=assert(loco:FindFirstChild("GOING",true))
		assert(driver:GetAttribute("StockCab") and driver.MaxSpeed==18 and driver.Torque>0)
		local a,b=coupler(loco,false),coupler(coach,true)
		local ref,wheels=references(coach)
		local body=ref[1]
		row.probes=#ref row.body=body.Name row.catalog=lib.Name
		row.frameSize=tostring(body.Size)
  row.name=coach:GetAttribute("CoastCar") row.authoredX=coach:GetAttribute("CoastX") row.notch=level
		row.engineMeshVersion=loco:GetAttribute('RailMeshVersion') or 0
		for _,p in ref do assert(p.AssemblyRootPart==body.AssemblyRootPart) end
		local nose=coupler(loco,true)
		local motors={}
		for _,p in loco:GetDescendants() do
			if p:IsA("HingeConstraint") and p.ActuatorType==Enum.ActuatorType.Motor then
				table.insert(motors,p)
			end
		end
		assert(#motors==5)
		local function linked()
			return (a.RopeConstraint.Enabled and a.RopeConstraint.Attachment0==a.Attachment
				and a.RopeConstraint.Attachment1==b.Attachment)
				or (b.RopeConstraint.Enabled and b.RopeConstraint.Attachment0==b.Attachment
				and b.RopeConstraint.Attachment1==a.Attachment)
		end
		local function gear(notch,reverse)
			-- Same proxy and Locotrol values as StockControls.bindCab. This model has
			-- no separate Br listener. Zero commanded wheel speed keeps motor torque.
			assert(not driver.Occupant and not proxy.Occupant)
			proxy.MaxSpeed=driver.MaxSpeed*notch/8
			proxy.Torque=driver.Torque
			proxy.Throttle=reverse
			driver.Locotrol:Fire({Th=notch/8,Rev=reverse,Br=1})
		end
		local function checkMotors(notch,rev)
			for _,m in motors do
				assert(m.Enabled and math.abs(m.AngularVelocity+rev*driver.MaxSpeed*notch/8)<.01
					and m.MotorMaxTorque==driver.Torque,"Unexpected motor target")
			end
		end
		local wheelY={}
		local started=os.clock()
		local previous=started
		local function step(requireLink)
			local dt=run.PostSimulation:Wait()
			row.elapsed+=dt
			local now=os.clock()
			if now-previous>1/30 then row.longFrames+=1 end
			previous=now
			row.wall=now-started
			assert(row.wall<45,"Exceeded test time")
			assert(row.elapsed<30 and coach.Parent==workspace and loco.Parent==workspace,"Timeout or removal")
			assert(nose.Position.X<515 and body.Position.X>15 and body.Position.X<440,"Approaching end of lane")
			assert(not driver.Occupant and not proxy.Occupant and not proxy:GetNetworkOwner()
				and not body:GetNetworkOwner(),"Unexpected driver or network ownership")
			checkPlayers()
			if requireLink then
				assert(linked(),"Coupler opened")
				row.maxGap=math.max(row.maxGap,(a.Attachment.WorldPosition-b.Attachment.WorldPosition).Magnitude)
			end
			for _,w in wheels do
				if wheelY[w] then row.maxWheelDeltaY=math.max(row.maxWheelDeltaY,math.abs(w.Position.Y-wheelY[w])) end
			end
			row.maxDrift=math.max(row.maxDrift,math.abs(proxy.Position.Z-center),math.abs((a.Position.Z+b.Position.Z)/2-center))
			assert(row.maxDrift<2 and row.maxWheelDeltaY<1.2 and proxy.Position.Y>5 and proxy.Position.Y<12,"Left test rails")
			return dt
		end
		local function phase(label,seconds,connected)
			local t,n,vertical,lateral,roll,speed,carSpeed=0,0,0,0,0,0,0
			local samples={}
			local start=proxy.Position.X
			while t<seconds do
				local dt=step(connected)
				t+=dt
				n+=1
				speed+=dt*proxy.AssemblyLinearVelocity.X
				carSpeed+=dt*body.AssemblyLinearVelocity.X
				roll+=dt*body.AssemblyAngularVelocity.X^2
				for _,p in ref do
					local up=p.CFrame.UpVector
					if up.Y<0 then up=-up end
					local v=p:GetVelocityAtPosition(p.Position+up*2.2)
					vertical+=dt*v.Y^2
					lateral+=dt*v.Z^2
					table.insert(samples,v.Y^2+v.Z^2)
				end
			end
			table.sort(samples)
			local den=t*#ref
			local data={seconds=t,frames=n,engineSpeed=speed/t,carSpeed=carSpeed/t,studs=proxy.Position.X-start,
				vertical=math.sqrt(vertical/den),lateral=math.sqrt(lateral/den),roll=math.deg(math.sqrt(roll/t)),
				rider=math.sqrt((vertical+lateral)/den),p95=math.sqrt(samples[math.ceil(.95*#samples)])}
			row.phases[label]=data
			return data
		end

		row.stage="settle"
		phase("idle",1.8,false)
		assert(not linked(),"Test must start uncoupled")
		for _,p in wheels do wheelY[p]=p.Position.Y end
		row.stage="coupling"
		local oldX=proxy.Position.X
		row.coupleStartGap=(a.Position-b.Position).Magnitude
		gear(1,-1)
		local start=row.elapsed
		while not linked() do
			step(false)
			assert(row.elapsed-start<3 and proxy.Position.X>=oldX-5 and a.Position.X>=b.Position.X-1,
				"Reverse approach did not engage the original coupler")
		end
		row.reverseStuds=oldX-proxy.Position.X
		row.coupled=true
		gear(0,-1)
		phase("engaged",.7,true)
		checkMotors(0,-1)
		gear(0,0)
		step(true)
		row.stage="accelerate"
		local x0=body.Position.X
		for notch=1,level do
			gear(notch,1)
			phase("notch"..notch,1,true)
			checkMotors(notch,1)
		end
		row.stage="pull"
		local cruise=phase("cruise",2.25,true)
		row.pulledStuds=body.Position.X-x0
		assert(row.pulledStuds>10 and cruise.carSpeed>5 and cruise.engineSpeed>5,"No sustained pull")
		row.stage="disconnect"
  row.atRelease=body.AssemblyLinearVelocity.X
  local trigger=body.Position.X
  assert(linked() and math.abs(row.atRelease-7.2*level)<3)
  a.RopeConstraint.Attachment1=a.Attachment
  b.RopeConstraint.Attachment1=b.Attachment
  local elapsed,quiet,farthest=0,0,0
  row.motion={}
  while elapsed<8 and quiet<.5 do
   local dt=step(false)
   assert(not linked(),"Reconnected after release")
   elapsed+=dt
   farthest=math.max(farthest,body.Position.X-trigger)
   local v=body.AssemblyLinearVelocity
   if math.abs(v.X)<.35 then quiet+=dt else quiet=0 end
   if elapsed>=.25*(#row.motion+1) then
    table.insert(row.motion,{t=elapsed,x=body.Position.X-trigger,v=v.X})
   end
  end
  row.farthest=farthest row.seconds=elapsed
  row.stopped=quiet>=.5 row.clearance=a.Position.X-b.Position.X
  row.released=not linked() and a.RopeConstraint.Attachment1==a.Attachment and b.RopeConstraint.Attachment1==b.Attachment
  gear(0,1)
  phase("engineStop",.7,false)
  checkMotors(0,1)
  gear(0,0)
  row.stage="complete"
	end)
	for i=#garbage,1,-1 do garbage[i]:Destroy() end
	row.cleaned=true
	for _,obj in garbage do if obj.Parent then row.cleaned=false end end
	row.passed=ok and row.cleaned
	if not ok then row.error=tostring(err) end
	table.insert(results,row)
	task.wait(.3)
	if not row.passed then break end
end
return game.HttpService:JSONEncode(results)
