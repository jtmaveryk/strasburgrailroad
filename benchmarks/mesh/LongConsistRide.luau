-- Paste into Strasburg's Studio Play Server command bar. Allow up to 300 seconds for a pair.
-- Each folder needs the selected set AND stock-083, identified by StockId. Use a fresh Play
-- session with the player off the route. Set catalogs={"RailroadStock"} for installed only.
-- IDs 026, 029, 056 and 028 use 7, 9, 5 and 3 cars respectively. All are retained.
-- The remaining rolling stock uses the same route. Paradise cars are leveled and
-- aligned to the lane on unparented copies. Leave candidate nil to test as installed.
-- By default cars start linked by their own ropes. No. 90 connects by contact.
-- Set pickupAll=true to collect each car in sequence by backing into it, including
-- the mixed and vintage freight sets with different original coupler offsets.
-- Candidate and mounts options apply to detached test copies of RailroadStock only.
-- For stock-032, 033 or 098 mounts=true mirrors the offset. A number sets local Z
-- to test a smaller correction. Do not apply this option to a corrected model.
-- On disposable copies, coach/coach05/coach08 test 3%, 5% and 8% transfers on 090.
-- truck05, truck12 and truck25 test 5%, 12% and 25% on 032, 033 or 098.
-- The rebound option suppresses bounce on the specified wheel cylinders.
-- boxes12 and allbox08/allbox12 vary the two Rutlands or all three heavy boxcars in 098.
-- rboxCab tests the four N5b cylinders. rboxSoft and rboxTread also lower friction.
-- rboxAlign tests low bounce plus centered RBOX wheel contacts. rboxCenter tests
-- centering alone for 004 or 061. Use these on copies without previously applied tuning.
-- pickupOnly requires pickupAll, stops after the first brake and logs each car's peak.
-- Set holdSeconds=15 to keep recording after the normal downhill stop and neutral shift.
-- Do not compare elapsed testing time with simulated time. The server can run below 60 Hz.
-- Rider speeds are RMS in the car's lateral/vertical plane. Timings are server milliseconds.
-- One complete trial per folder. Reverse folder order for a second paired run.
local config = {id="stock-026", notch=3, catalogs={"RideOriginals","RailroadStock"}, candidate=nil, pickupAll=false, mounts=false, pickupOnly=false}
local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning(),"Strasburg Play server only")
local storage=game:GetService("ServerStorage")
local stats=game:GetService("Stats")
local players=game:GetService("Players")
local factory=require(game.ServerScriptService.StockFactory)
local counts={["stock-026"]=7,["stock-029"]=9,["stock-056"]=5,["stock-028"]=3,
	["stock-004"]=4,["stock-018"]=3,["stock-019"]=5,["stock-020"]=4,["stock-032"]=4,["stock-033"]=5,
	["stock-058"]=4,["stock-061"]=1,["stock-090"]=4,["stock-098"]=7}
assert(counts[config.id] and (config.notch==3 or config.notch==4))
assert(#config.catalogs>0 and #config.catalogs<=2)
local nominal=config.notch*7.2
local rail=28.3448
local midZ=.404
local noseX=-9610
local entry,exit=-9732.23,-10222.904
local forward=Vector3.new(-1,0,0)
-- Centerline through the 24 paired rail segments. Last straight descends at 0.25 degrees.
local path = {
	Vector3.new(-8400.000, 28.3448, 0.404),
	Vector3.new(-9732.230, 28.3448, 0.404),
	Vector3.new(-9742.829, 28.3448, 0.543),
	Vector3.new(-9764.154, 28.3448, 0.962),
	Vector3.new(-9785.471, 28.3448, 1.660),
	Vector3.new(-9806.776, 28.3448, 2.637),
	Vector3.new(-9828.066, 28.3448, 3.893),
	Vector3.new(-9849.338, 28.3448, 5.427),
	Vector3.new(-9870.592, 28.3448, 7.240),
	Vector3.new(-9891.820, 28.3448, 9.331),
	Vector3.new(-9912.972, 28.3448, 11.741),
	Vector3.new(-9934.035, 28.3448, 14.561),
	Vector3.new(-9954.982, 28.3448, 17.878),
	Vector3.new(-9975.833, 28.3448, 21.743),
	Vector3.new(-9996.579, 28.3448, 26.154),
	Vector3.new(-10017.200, 28.3448, 31.104),
	Vector3.new(-10037.684, 28.3448, 36.593),
	Vector3.new(-10058.019, 28.3448, 42.617),
	Vector3.new(-10078.189, 28.3448, 49.170),
	Vector3.new(-10098.180, 28.3448, 56.250),
	Vector3.new(-10117.981, 28.3448, 63.851),
	Vector3.new(-10137.576, 28.3448, 71.968),
	Vector3.new(-10156.953, 28.3448, 80.595),
	Vector3.new(-10176.097, 28.3448, 89.727),
	Vector3.new(-10194.997, 28.3448, 99.356),
	Vector3.new(-10213.639, 28.3448, 109.477),
	Vector3.new(-10222.904, 28.3448, 114.670),
	Vector3.new(-11170.000, 23.5713, 661.471),
}
local outgoing=(path[#path]-path[#path-1]).Unit
local function segment(x)
	if x>=entry then return 1 end
	if x<=exit then return #path-1 end
	local lo,hi=2,#path-1
	while hi-lo>1 do
		local j=math.floor((lo+hi)*.5)
		if x>path[j].X then hi=j else lo=j end
	end
	return lo
end
local function railAt(p)
	local i=segment(p.X)
	local a,b=path[i],path[i+1]
	local d=b-a
	local center=a+d*((p.X-a.X)/d.X)
	return center.Y, math.abs((p-center):Dot(Vector3.yAxis:Cross(d).Unit))
end
-- Estimate the local direction separately at each measurement point. A
-- centered 24-stud chord smooths the change between short rail segments.
local function centerline(x)
	local i=segment(x)
	local a,b=path[i],path[i+1]
	return a+(b-a)*((x-a.X)/(b.X-a.X))
end
local function trackAxes(x)
	if x>=entry+12 then return Vector3.yAxis,Vector3.zAxis end
	local f=(centerline(x-12)-centerline(x+12)).Unit
	local side=Vector3.yAxis:Cross(f).Unit
	return f:Cross(side).Unit,side
end
local function checkPlayers()
	for _,player in players:GetPlayers() do
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local p=root.Position
		if p.X<path[#path].X-20 or p.X>path[1].X+20 then continue end
		local h,z=railAt(p)
		assert(z>16 or math.abs(p.Y-h)>40,"Player entered test corridor")
	end
end
local function checkLane()
	for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Clear active trains first") end
	checkPlayers()
	for i=1,#path-1 do
		local a,b=path[i],path[i+1]
		local d=b-a
		local normal=Vector3.yAxis:Cross(d).Unit
		local box=CFrame.lookAt((a+b)*.5+Vector3.yAxis*14,b+Vector3.yAxis*14)
		for _,part in workspace:GetPartBoundsInBox(box,Vector3.new(15.5,25,d.Magnitude+1)) do
			assert(not part.CanCollide,"Route obstructed by "..part:GetFullName())
		end
		for _,sign in {-1,1} do
			local ray=(a+b)*.5+normal*sign*3.328
			local h=workspace:Raycast(ray+Vector3.yAxis*1.7,-Vector3.yAxis*3)
			assert(h and h.Instance.Name=="MeshRail" and math.abs(h.Position.Y-ray.Y)<.12,
				"Missing rail on route segment "..i)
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
local function pair(a,b)
	assert(a.RopeConstraint.Attachment1==a.Attachment and b.RopeConstraint.Attachment1==b.Attachment,
		"Expected open couplers on detached source copies")
	assert((a.Attachment.WorldPosition-b.Attachment.WorldPosition).Magnitude<math.min(a.RopeConstraint.Length,b.RopeConstraint.Length),
		"Couplers would spawn under tension")
	a.RopeConstraint.Attachment1=b.Attachment
	b.RopeConstraint.Attachment1=a.Attachment
end
local function connected(a,b)
	local function oneWay(x,y)
		local r=x.RopeConstraint
		return r.Enabled and r.Attachment0==x.Attachment and r.Attachment1==y.Attachment
	end
	return oneWay(a,b) or oneWay(b,a)
end
local function positionCopies(train,engine)
	assert(not train.Parent and not engine.Parent)
	-- Rotate unparented copies to face the negative-X approach. Nothing is repositioned
	-- after it enters Workspace. Reproduce the slight initial clearance of the shed berth.
	local turn=CFrame.Angles(0,math.pi,0)
	local back,front=ends(engine)
	local proxy=assert(engine:FindFirstChild("GOING",true))
	assert(proxy.CFrame.LookVector.X>.99 and back.RopeConstraint.Attachment1==back.Attachment)
	local pivot=CFrame.new(noseX,rail-1.3284,midZ)*turn*CFrame.new(-front.Position.X,0,-proxy.Position.Z)
	engine:PivotTo(pivot*engine:GetPivot())
	local x=back.Position.X+2.4
	local last
	for _,c in carsInOrder(train,false) do
		if table.find({"stock-018","stock-020","stock-033"},config.id) then
			local axis=(c.front.Position-c.back.Position).Unit
			local across=axis:Cross(Vector3.yAxis).Unit
			local reset=CFrame.fromMatrix(c.front.Position,axis,across:Cross(axis),across):Inverse()
			c.model:PivotTo(reset*c.model:GetPivot())
		end
		local h,z=math.huge,0
		for _,w in c.wheels do
			local radius=w.Size.Y*.5
			h=math.min(h,w.Position.Y-radius)
			z+=w.Position.Z
		end
		local shift=CFrame.new(x,rail+.04,midZ)*turn*CFrame.new(-c.front.Position.X,-h,-z/#c.wheels)
		c.model:PivotTo(shift*c.model:GetPivot())
		if last and not config.pickupAll then pair(last,c.front) end
		last=c.back
		x=last.Position.X+1.28
	end
	assert(x<path[1].X-20,"Consist exceeds verified approach length")
	train:SetAttribute("UsesStockMouse",nil)
	engine:SetAttribute("UsesStockMouse",nil)
end

-- Derive body references only once. Preserve the positions of seatless car probes
-- relative to their body even if the mesh conversion changed the assembly root.
local function inspectCars(train)
	local cars=carsInOrder(train,true)
	for _,c in cars do
		local low,high,frame
		for _,p in c.model:GetDescendants() do
			-- Vintage freight has legacy audio emitters implemented as Seats on swinging trucks.
			if p:IsA("Seat") and p.Name~="Sounds" then
				if not low or p.Position.X<low.Position.X then low=p end
				if not high or p.Position.X>high.Position.X then high=p end
			elseif p:IsA("BasePart") and not p.Massless and p.Name~="DetailMass" and p.Size.Magnitude>25
				and (not frame or p.Mass>frame.Mass) then frame=p end
		end
		c.body=assert(low or frame,"Car has no body reference")
		-- The vintage boxcars and flats have couplers on swiveling trucks. Resolve
		-- the central body by assembly mass rather than using a truck as a reference.
		if config.id=="stock-098" then
			for _,part in c.model:GetDescendants() do
				if part:IsA("BasePart") and part.AssemblyMass>c.body.AssemblyMass then c.body=part end
			end
			assert(c.body.Parent.Name~="Truck" and c.body.AssemblyMass>5000)
		end
		local cf=c.body.CFrame
		c.fwdLocal=cf:VectorToObjectSpace(forward)
		c.probes={}
		if low then
			-- Include both sides of tied end rows. A tiny yaw should not
			-- switch which side is sampled between matched trials.
			for _,seat in c.model:GetDescendants() do
				if not seat:IsA("Seat") or seat.Name=="Sounds" or (seat.Position.X>low.Position.X+.12 and seat.Position.X<high.Position.X-.12) then continue end
				assert(seat.AssemblyRootPart==c.body.AssemblyRootPart,"Seat detached from car body")
				table.insert(c.probes,{offset=cf:PointToObjectSpace(seat.Position+seat.CFrame.UpVector*2.2)})
			end
		else
			local midpoint=(c.front.Position+c.back.Position)*.5
			local spread=(c.back.Position.X-c.front.Position.X)*.3
			for _,dir in {-1,1} do
				local p=Vector3.new(midpoint.X+spread*dir,rail+8.5,midZ)
				table.insert(c.probes,{offset=cf:PointToObjectSpace(p)})
			end
		end
		table.sort(c.wheels,function(a,b) return a.Position.X<b.Position.X end)
		-- The N5B caboose rides on two full-width cylinders instead of wheel pairs.
		c.wide=#c.wheels==2 and c.wheels[1].Name=="N5bGlider"
		for i=1,(if c.wide then 0 else #c.wheels),2 do
			local a,b=c.wheels[i],c.wheels[i+1]
			assert(math.abs(a.Position.X-b.Position.X)<.5 and math.abs(a.Position.Z-b.Position.Z)>4,
				"Could not pair wheel cylinders")
		end
	end
	return cars
end
local function own(model)
	local seen={}
	local n,mass,parts,meshes=0,0,0,0
	for _,p in model:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		parts+=1
		if p:GetAttribute("RailMeshParts") then meshes+=1 end
		local root=assert(p.AssemblyRootPart)
		assert(root:IsDescendantOf(model) and not root.Anchored,"Assembly not released")
		if not seen[root] then
			seen[root]=true
			assert(root:CanSetNetworkOwnership())
			if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner() then root:SetNetworkOwner(nil) end
			n+=1
			mass+=root.AssemblyMass
		end
	end
	return {roots=n,parts=parts,mass=mass,meshes=meshes,version=model:GetAttribute("RailMeshVersion") or 0,
		balance=model:GetAttribute("RideBalance") or 0}
end
local function percentile(list,fraction)
	if #list==0 then return nil end
	table.sort(list)
	return list[math.max(1,math.ceil(#list*fraction))]
end
local function bucket()
	return {speeds={},v=0,s=0,bodyMotion=0,roll=0,along=0,carTime=0,pointTime=0,delta=0,deltaTime=0}
end
local function sample(data,c,dt,which)
	local sub=c.details[which]
	local body=c.body
	local cf=body.CFrame
	local axis=cf:VectorToWorldSpace(c.fwdLocal).Unit
	local side=Vector3.yAxis:Cross(axis).Unit
	local up=axis:Cross(side).Unit
	data.roll+=body.AssemblyAngularVelocity:Dot(axis)^2*dt
	data.along+=body.AssemblyLinearVelocity:Dot(axis)*dt
	data.carTime+=dt
	for _,point in c.probes do
		local pos=cf*point.offset
		local vel=body:GetVelocityAtPosition(pos)
		local railUp,railSide=trackAxes(pos.X)
		local y,z=vel:Dot(railUp),vel:Dot(railSide)
		data.bodyMotion+=(vel:Dot(up)^2+vel:Dot(side)^2)*dt
		sub.v+=y*y*dt sub.s+=z*z*dt sub.t+=dt
		data.v+=y*y*dt
		data.s+=z*z*dt
		data.pointTime+=dt
		table.insert(data.speeds,y*y+z*z)
		if point.prev==data then
			data.delta+=((y-point.y)^2+(z-point.z)^2)*dt
			data.deltaTime+=dt
		end
		point.y,point.z,point.prev=y,z,data
	end
end
local function finish(data)
	assert(data.deltaTime>0,"Insufficient ride samples")
	return {samples=#data.speeds,speed=data.along/data.carTime,
		rider=math.sqrt((data.s+data.v)/data.pointTime),
		bodyMotion=math.sqrt(data.bodyMotion/data.pointTime),p95=math.sqrt(percentile(data.speeds,.95)),
		vertical=math.sqrt(data.v/data.pointTime),lateral=math.sqrt(data.s/data.pointTime),
		deltaV=math.sqrt(data.delta/data.deltaTime),roll=math.deg(math.sqrt(data.roll/data.carTime))}
end
local function measure(row,train,engine,deadline)
	local cars=inspectCars(train)
	row.probes={}
	for i,car in cars do
  row.probes[i]=#car.probes assert(row.probes[i]>=1)
  car.details={straight={v=0,s=0,t=0},curve={v=0,s=0,t=0}}
 end
	local driver=assert(engine:FindFirstChild("Drive",true))
	local proxy=assert(engine:FindFirstChild("GOING",true))
	local nose,tender=ends(engine)
	local lead,tail=cars[1].front,cars[#cars].back
	assert(driver:GetAttribute("StockCab") and driver.MaxSpeed==18 and driver.Torque>0)
	assert(proxy.CFrame.LookVector.X<-.99)
	local motors={}
	for _,p in engine:GetDescendants() do
		if p:IsA("HingeConstraint") and p.ActuatorType==Enum.ActuatorType.Motor then table.insert(motors,p) end
	end
	assert(#motors==5)
	local function gear(notch,reverse)
		assert(not driver.Occupant and not proxy.Occupant)
		-- Mirror StockControls.bindCab. No. 90 stops by commanding zero speed with torque.
		proxy.MaxSpeed=driver.MaxSpeed*notch/8
		proxy.Torque=driver.Torque
		proxy.Throttle=reverse
		driver.Locotrol:Fire({Th=notch/8,Rev=reverse,Br=1})
	end
	local function checkMotors(notch,reverse)
		for _,m in motors do
			assert(m.Enabled and math.abs(m.AngularVelocity+reverse*driver.MaxSpeed*notch/8)<.01
				and m.MotorMaxTorque==driver.Torque,"Unexpected powered hinge state")
		end
	end
	local function link(a,b,index)
		assert(connected(a,b),"Disconnected at coupling "..index)
		row.maxGap=math.max(row.maxGap,(a.Attachment.WorldPosition-b.Attachment.WorldPosition).Magnitude)
	end
	local function envelope()
		checkPlayers()
		assert(not proxy:GetNetworkOwner() and not driver.Occupant and not proxy.Occupant,
			"Engine ownership or driver changed")
		assert(nose.Position.X>path[#path].X+20 and tail.Position.X<path[1].X-10,"Train left checked corridor")
		local y,z=railAt(proxy.Position)
		assert(z<4 and math.abs(proxy.Position.Y-y-6.2)<3,"Engine left track")
		for n,c in cars do
			assert(not c.body:GetNetworkOwner(),"Unexpected owner on car "..n)
			for i=1,#c.wheels,(if c.wide then 1 else 2) do
				local a,b=c.wheels[i],c.wheels[if c.wide then i else i+1]
				local pos=(a.Position+b.Position)*.5
				local height,lateral=railAt(pos)
				local vertical=math.abs(pos.Y-height-(a.Size.Y+b.Size.Y)*.25)
				row.maxWheelY=math.max(row.maxWheelY,vertical)
				row.maxAxleOffset=math.max(row.maxAxleOffset,lateral)
				assert(lateral<2.5 and vertical<1.5,"Wheel outside track envelope on car "..n)
			end
		end
	end
	local physics,heartbeat,frames={},{},{}
	local serverTiming=pcall(function() return stats.PhysicsStepTime+stats.HeartbeatTime end)
	local prevWall=os.clock()
	local nextEnvelope=0
	local picked=false
	local count=0
	row.pickups={}
	row.approachPeak=0
 row.pickupPeaks={}
 row.pickupMotion={}
	local function approach(a,b,i)
		if connected(a,b) then
			if not row.pickups[i] then
				row.pickups[i]={time=row.simSec,distance=(a.Position-b.Position).Magnitude,
					gap=(a.Attachment.WorldPosition-b.Attachment.WorldPosition).Magnitude}
				count+=1
			end
			link(a,b,i-1)
		elseif row.pickups[i] then
			error("Lost a connection during pickup")
		end
	end
	local function step(profile)
		local dt=run.PostSimulation:Wait()
		local wall=os.clock()
		assert(wall<deadline,"Trial time budget exceeded")
		assert(train.Parent==workspace and engine.Parent==workspace,"Train removed during trial")
		row.simSec+=dt
		if not config.pickupAll or picked then
			if picked then link(tender,lead,0) end
			for i=2,#cars do link(cars[i-1].back,cars[i].front,i-1) end
		else
			approach(tender,lead,1)
			for i=2,#cars do approach(cars[i-1].back,cars[i].front,i) end
			for i,c in cars do
    local v=c.body.AssemblyLinearVelocity
    local speed=v.Magnitude
    if row.stage=="couple" then
     local obs=row.pickupMotion[i] or {samples=0,seconds=0,peakSide=0,peakVertical=0,peakAngular=0,energy=0,span=0}
     obs.samples+=1
     obs.seconds+=dt
     obs.peakSide=math.max(obs.peakSide,math.abs(v.Z))
     obs.peakVertical=math.max(obs.peakVertical,math.abs(v.Y))
     obs.peakAngular=math.max(obs.peakAngular,c.body.AssemblyAngularVelocity.Magnitude)
     obs.energy+=(v.Z*v.Z+v.Y*v.Y)*dt
     obs.span=math.max(obs.span,math.abs(c.front.Position.Z-midZ))
     row.pickupMotion[i]=obs
    end
    local p=row.pickupPeaks[i]
    if not p or p.speed<speed then
     row.pickupPeaks[i]={car=i,speed=speed,phase=row.stage,when=row.simSec,x=v.X,y=v.Y,z=v.Z,
      linked=count,joint=c.front.Position.X,angular=c.body.AssemblyAngularVelocity.Magnitude,
      mass=c.body.AssemblyMass,name=c.body:GetFullName():sub(-85)}
    end
    row.approachPeak=math.max(row.approachPeak,speed)
   end
		end
		if row.simSec>=nextEnvelope then
			envelope()
			nextEnvelope=row.simSec+.1
		end
		if profile then
			local ms=(wall-prevWall)*1000
			table.insert(frames,ms)
			if serverTiming then
				table.insert(physics,stats.PhysicsStepTime*1000)
				table.insert(heartbeat,stats.HeartbeatTime*1000)
			end
			if ms>1000/30 then row.slowFrames+=1 end
		end
		prevWall=wall
		return dt
	end
	local function forTime(seconds)
		local untilTime=row.simSec+seconds
		repeat step(false) until row.simSec>=untilTime
	end
	row.stage="settle"
	forTime(2)
	assert(not connected(tender,lead),"Engine must start clear of the train")
	row.stage="couple"
	local reverseX=proxy.Position.X
	local start=row.simSec
	row.startGap=(tender.Position-lead.Position).Magnitude
	gear(1,-1)
	while not connected(tender,lead) or (config.pickupAll and count<#cars) do
		step(false)
		local limit=if config.pickupAll then #cars*2+8 else 6
		assert(row.simSec-start<(if config.pickupAll then 8 else 4) and proxy.Position.X-reverseX<limit
			and tender.Position.X<lead.Position.X+1,"Normal contact failed after "..count.." pickups")
	end
	picked=true
	row.reverseStuds=proxy.Position.X-reverseX
	gear(0,-1)
	forTime(.85)
	checkMotors(0,-1)
	gear(0,0)
	step(false)
	if config.pickupOnly then
  assert(config.pickupAll and count==#cars)
  row.stage="pickupComplete"
  row.settled={}
  for i,c in cars do row.settled[i]=c.body.AssemblyLinearVelocity.Magnitude end
  return
 end
 row.stage="accelerate"
	local tailStart=tail.Position.X
	for notch=1,config.notch do
		gear(notch,1)
		forTime(1.15)
		checkMotors(notch,1)
	end

	-- Each car contributes its own complete pass around the bend, from the switch-free
	-- level approach to the descending straight. Do not count normal turning as shake.
	row.stage="travel"
	local straight,curve=bucket(),bucket()
	row.nearestCenters=if #cars==1 then 0 else math.huge
	row.farthestCenters=0
	row.maxBufferSpeed=0
	local lastProgress,started=proxy.Position.X,row.simSec
	local lastCheck=started
	local crossed=0
	while tail.Position.X>exit-18 do
		local dt=step(true)
		for i=2,#cars do
			local a,b=cars[i-1].back,cars[i].front
			local sep=a.Position-b.Position
			row.nearestCenters=math.min(row.nearestCenters,sep.Magnitude)
			row.farthestCenters=math.max(row.farthestCenters,sep.Magnitude)
			local relative=a:GetVelocityAtPosition(a.Position)-b:GetVelocityAtPosition(b.Position)
			row.maxBufferSpeed=math.max(row.maxBufferSpeed,math.abs(relative:Dot(a.CFrame.LookVector)))
		end
		if row.simSec-lastCheck>=5 then
			assert(lastProgress-proxy.Position.X>3,"Train stalled before curve exit")
			lastProgress,lastCheck=proxy.Position.X,row.simSec
		end
		for _,c in cars do
			local x=(c.front.Position.X+c.back.Position.X)*.5
			if x>entry then
				sample(straight,c,dt,"straight")
			elseif x>exit then
				c.entered=true
				sample(curve,c,dt,"curve")
			elseif c.entered and not c.cleared then
				c.cleared=true
				crossed+=1
				row.carsThrough=crossed
			end
		end
	end
	assert(crossed==#cars,"Missing curve samples")
	envelope()
	checkMotors(config.notch,1)
	row.travelSec=row.simSec-started
	row.exitTailX=tail.Position.X
	row.tailTravel=tailStart-entry+509.99+(exit-tail.Position.X)/math.abs(outgoing.X)
	row.stage="brake"
	local engineStart,carStart=proxy.Position,tail.Position
	local brake={speed=proxy.AssemblyLinearVelocity:Dot(outgoing),tailSpeed=cars[#cars].body.AssemblyLinearVelocity:Dot(outgoing),
		engineStuds=0,tailStuds=0,seconds=0}
	row.brake=brake
	gear(0,1)
	local sec,quiet=0,0
	while quiet<.4 do
		local dt=step(false)
		sec+=dt
		brake.engineStuds=math.max(brake.engineStuds,(proxy.Position-engineStart):Dot(outgoing))
		brake.tailStuds=math.max(brake.tailStuds,(tail.Position-carStart):Dot(outgoing))
		local fastest=math.abs(proxy.AssemblyLinearVelocity:Dot(outgoing))
		for _,c in cars do fastest=math.max(fastest,math.abs(c.body.AssemblyLinearVelocity:Dot(outgoing))) end
		if fastest<.4 then quiet+=dt else quiet=0 end
		brake.seconds=sec-quiet
		if sec>12 then break end
	end
	brake.settled=quiet>=.4
	checkMotors(0,1)
	gear(0,0)
	forTime(.6)
	envelope()
	-- Optional extension on the downhill straight. This changes neither the
	-- 12-second settle criterion nor the measured stopping distances above.
	if config.holdSeconds then
		assert(config.holdSeconds == 15 and tail.Position.X < exit and proxy.Position.X > path[#path].X)
		local watch={seconds=0,frames=0,engine=0,tail=0,speed=0,lateSpeed=0,
			grade=math.deg(math.asin(-outgoing.Y)),history={}}
		local e0,t0=proxy.Position,tail.Position
		local stable,first=0,nil
		row.hold=watch
		while watch.seconds < config.holdSeconds do
			local dt=step(false)
			watch.seconds+=dt
			watch.frames+=1
			local e=(proxy.Position-e0):Dot(outgoing)
			local t=(tail.Position-t0):Dot(outgoing)
			local speed=math.abs(proxy.AssemblyLinearVelocity:Dot(outgoing))
			for _, car in cars do speed=math.max(speed,math.abs(car.body.AssemblyLinearVelocity:Dot(outgoing))) end
			watch.engine=math.max(watch.engine,math.abs(e))
			watch.tail=math.max(watch.tail,math.abs(t))
			watch.speed=math.max(watch.speed,speed)
			if watch.seconds>=10 then watch.lateSpeed=math.max(watch.lateSpeed,speed) end
			if speed<.4 then stable+=dt else stable=0 end
			if stable>=1 and not first then first=watch.seconds end
			if watch.seconds>=#watch.history+1 then
				table.insert(watch.history,{at=watch.seconds,engine=e,tail=t,speed=speed})
			end
		end
		watch.firstSecond=first
		watch.quietEnd=stable
		assert(proxy.MaxSpeed==0 and proxy.Throttle==0)
		checkMotors(0,0)
		envelope()
	end
	row.linksAtStop=#cars
	row.straight=finish(straight)
	row.curve=finish(curve)
 row.individual={}
 for i,c in cars do
  local entry={name=c.model.Name,frame=c.body.Parent.Name.."."..c.body.Name}
  for key,b in c.details do
   assert(b.t>0)
   entry[key]={vertical=math.sqrt(b.v/b.t),lateral=math.sqrt(b.s/b.t),rider=math.sqrt((b.s+b.v)/b.t)}
  end
  table.insert(row.individual,entry)
 end
	row.reachedSpeed=row.curve.speed>=nominal*.85
	row.server={frames=#frames,frameMedian=percentile(frames,.5),frame95=percentile(frames,.95),
		physicsMedian=percentile(physics,.5),physics95=percentile(physics,.95),
		heartbeatMedian=percentile(heartbeat,.5),heartbeat95=percentile(heartbeat,.95)}
	assert(brake.settled,"Car or locomotive still moving after 12 s")
	row.stage="complete"
end

-- Physics candidates are only tested on a detached copy of the indicated rolling stock.
-- Centering trials move only invisible RBOX or lounge car wheel contacts. Friction trials
-- affect the N5b. Neither trial touches visible geometry, motors or network ownership.
local function centerBoxcars(copy)
 local lounge=copy:GetAttribute("StockId")=="stock-061"
 local wheels=0
 local total=0
 local seen=0
 for _,car in copy:GetChildren() do
  if car.Name~=(if lounge then 'SRC "Cinder Catcher" Lounge Car' else "RBOX 50FT w/ regen") or not car:IsA("Model") then continue end
  local contacts={}
  local gliders={}
  local center,axle=0,0
  for _,p in car:GetDescendants() do
   if not p:IsA("Part") or not p.CanCollide then continue end
   if p.Name=="Glider" then
    table.insert(gliders,p)
    center+=p.Position.Z
   elseif p.Name=="Collider" then
    assert(p.Anchored and p.Transparency==1 and p.Shape==Enum.PartType.Cylinder
       and p.Size:FuzzyEq(Vector3.new(1.9,3.7,3.7),.001) and not p.Massless and #p:GetChildren()==0)
    table.insert(contacts,p)
    axle+=p.Position.Z
   end
  end
  assert(#gliders==2 and #contacts==8)
  local shift=center/2-axle/8
  assert(shift>.415 and shift<.421 and math.abs(gliders[1].Position.Z-gliders[2].Position.Z)<.003)
  for _,p in contacts do
   assert(math.abs(math.abs(p.Position.Z-axle/8)-3.2)<.002)
   p.CFrame+=Vector3.new(0,0,shift)
   total+=shift
   wheels+=1
  end
  seen+=1
 end
 assert(seen==(if lounge then 1 else 3) and wheels==8*seen)
 return {changed=wheels,average=total/wheels}
end
local function adjustTrial(copy,setting)
 local id=copy:GetAttribute("StockId")
 assert(copy and not copy.Parent and not copy:FindFirstChildWhichIsA("VehicleSeat",true))
 local trucks,wheels,total,delta=0,0,0,0
 local requested=setting
 local aligned
 if setting=="rboxAlign" or setting=="rboxCenter" or setting=="rboxAlignedSoft" then
  assert((id=="stock-004" or (id=="stock-061" and setting=="rboxCenter")) and not copy:GetAttribute("RideBalance"))
  aligned=centerBoxcars(copy)
  if setting=="rboxCenter" then return {id=id,setting=setting,trucks=0,wheels=0,moved=0,massError=0,aligned=aligned} end
  setting=if setting=="rboxAlignedSoft" then "rboxSoft" else "rboxCab"
 end
 local function soft(p,value,friction)
  local f=p.CurrentPhysicalProperties
  local old=p.Mass
  p.CustomPhysicalProperties=PhysicalProperties.new(value or f.Density,friction or f.Friction,0,f.FrictionWeight,100,f.AcousticAbsorption)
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
 elseif setting=="truck12" or setting=="truck25" or setting=="truck05" or setting=="boxes12" or setting=="boxes08" or setting=="allbox08" or setting=="allbox12" then
  local expected={["stock-098"]=5,["stock-032"]=4,["stock-033"]=5}
  local cv=setting:sub(1,6)=="allbox"
  local boxOnly=setting:sub(1,5)=="boxes" or cv
  if boxOnly then assert(id=="stock-098") expected[id]=if cv then 3 else 2 end
  assert(expected[id] and not copy:GetAttribute("RideBalance"))
  local fraction=assert(tonumber(setting:sub(-2)))/100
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
   if cv and holders[1].Name=="Swivel Part" and holders[1].Massless then
    assert(holders[2].Massless and body.Name=="Union" and body.Parent.Name=='SRC Vintage Set "CV" Boxcar')
    local applied=0
    local amount=body.Mass*fraction/4
    for _,pivot in holders do
     local count=0
     for _,p in pivot.Parent:GetDescendants() do
      if p.Name~="Truck Frames" then continue end
      assert(p:IsA("UnionOperation") and not p.Massless and p.Mass>60 and p.Mass<70 and p.CanCollide)
      applied+=add(p,amount)
      count+=1
     end
     assert(count==2)
    end
    local removed=add(body,-applied)
    trucks+=2
    total+=applied
    delta+=math.abs(removed+applied)
    continue
   end
   if boxOnly and (holders[1].Name~="Swivel Part" or holders[1].Massless) then continue end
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
 elseif setting=="rboxCab" or setting=="rboxBase" or setting=="rboxAll" or setting=="rboxGuide" or setting=="rboxWheel" or setting=="rboxSoft" or setting=="rboxTread" then
  assert(id=="stock-004" and not copy:GetAttribute("RideBalance"))
  local counts={N5bGlider=0,Glider=0,Collider=0}
  for _,p in copy:GetDescendants() do
   if not p:IsA("Part") or not p.CanCollide or counts[p.Name]==nil then continue end
   assert(p.Shape==Enum.PartType.Cylinder and not p.Massless and p.Transparency==1)
   counts[p.Name]+=1
   if (setting=="rboxCab" or setting=="rboxSoft" or setting=="rboxTread") and p.Name~="N5bGlider" then continue end
   if setting=="rboxBase" and p.Name=="N5bGlider" then continue end
   if setting=="rboxGuide" and p.Size.Y<5 then continue end
   if setting=="rboxWheel" and p.Size.Y>=5 then continue end
   local lowFriction=setting=="rboxTread" or (setting=="rboxSoft" and p.Size.Y>=5)
   delta+=math.abs(soft(p,nil,if lowFriction then .02 else nil))
  end
  assert(counts.N5bGlider==4 and counts.Glider==6 and counts.Collider==24 and delta<.001)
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
 return {id=id,setting=requested,aligned=aligned,trucks=trucks,wheels=wheels,moved=total,massError=delta}
end

-- Return a reversible change list. Move only the lengthwise offset of the attachment.
-- Never change a contact shape, rope length, existing weld, script or signal.
local function orientMounts(m,commit,inset)
 local id=m:GetAttribute("StockId")
 local expected={["stock-032"]=8,["stock-033"]=10,["stock-098"]=4}
 local changes,log={},{}
 assert(expected[id])
 for _,car in m:GetChildren() do
  if not car:IsA("Model") then continue end
  local ends={}
  for _,v in car:GetDescendants() do
   if v:IsA("BasePart") and v:GetAttribute("StockCoupler") then table.insert(ends,v) end
  end
  assert(#ends==2)
  for i,v in ends do
   local a=v.Attachment local r=v.RopeConstraint
   local away=(v.Position-ends[3-i].Position).Unit
   local before=(a.WorldPosition-v.Position):Dot(away)
   if before>0 then continue end
   local orig=a.Position
   local new=Vector3.new(orig.X,orig.Y,if inset then inset else -orig.Z)
   local correct=v.CFrame:VectorToWorldSpace(new):Dot(away)
   assert(v.Name=="Connect" and v.CanTouch and not v.CanCollide and r.Enabled
      and a==r.Attachment0 and a==r.Attachment1 and math.abs(r.Length-.996)<.001)
   assert(before<-.32 and before>-.33 and math.abs(orig.Z-.325)<.001 and math.abs(correct+(inset or -.325))<.003 and math.abs(orig.Y)<.01)
   table.insert(changes,{a,new})
   table.insert(log,{id=id,car=car.Name,position={v.Position.X,v.Position.Y,v.Position.Z},before=before,
     after=correct,targetZ=new.Z,offset={orig.X,orig.Y,orig.Z},length=r.Length})
  end
 end
 assert(expected[id]==#changes)
 if commit then for _,pair in changes do pair[1].Position=pair[2] end end
 return log
end
local function test(name,deadline)
	local row={catalog=name,stage="preflight",carsThrough=0,simSec=0,maxGap=0,maxWheelY=0,maxAxleOffset=0,slowFrames=0}
	local owned={}
	local function release(item)
		item:Destroy()
		table.remove(owned,assert(table.find(owned,item)))
	end
	local function keep(item)
		table.insert(owned,item)
		return item
	end
	local ok,err=pcall(function()
		assert(name=="RideOriginals" or name=="RailroadStock")
		local folder=assert(storage:FindFirstChild(name),"Missing ServerStorage."..name)
		checkLane()
		row.stage="prepare"
		local stockCopy=keep(template(folder,config.id):Clone())
		local engineCopy=keep(template(folder,"stock-083"):Clone())
		if config.candidate and name=="RailroadStock" then row.candidate=adjustTrial(stockCopy,config.candidate) end
		if config.mounts and name=="RailroadStock" then
			local inset=if type(config.mounts)=="number" then config.mounts else nil
			assert(not inset or (inset>=0 and inset<.30))
			row.mounts=orientMounts(stockCopy,true,inset)
		end
		positionCopies(stockCopy,engineCopy)
		row.stage="spawn"
		local start=os.clock()
		local train=keep(assert(factory.spawn(stockCopy,nil)))
		run.Heartbeat:Wait()
		row.train=own(train)
		release(stockCopy)
		local engine=keep(assert(factory.spawn(engineCopy,nil)))
		run.Heartbeat:Wait()
		row.loco=own(engine)
		release(engineCopy)
		row.spawnSec=os.clock()-start
		measure(row,train,engine,deadline)
	end)
	row.cleaned=true
	for i=#owned,1,-1 do
		local item=owned[i]
		if not pcall(function() item:Destroy() end) or item.Parent then row.cleaned=false end
	end
	row.passed=ok and row.cleaned
	if not ok then row.error=tostring(err) elseif not row.cleaned then row.error="Cleanup failed" end
	return row
end

local results={id=config.id,pickupOnly=config.pickupOnly,cars=counts[config.id],notch=config.notch,nominal=nominal,rows={},pickupAll=config.pickupAll,candidate=config.candidate,mounts=config.mounts}
local cutoff=os.clock()+260
for _,name in config.catalogs do
	if os.clock()>cutoff-10 then results.truncated=true break end
	local row=test(name,math.min(cutoff,os.clock()+125))
	table.insert(results.rows,row)
	if not row.cleaned then break end
	task.wait(.75)
end
local before,after
for _,row in results.rows do
	if not row.passed then continue end
	if row.catalog=="RideOriginals" then before=row else after=row end
end
if before and after and not config.pickupOnly then
	local delta={}
	local function diff(k,u,v)
		if u and v and math.abs(u)>.000001 then delta[k]=100*(v/u-1) end
	end
	local cruiseMatched=math.abs(after.curve.speed-before.curve.speed)<=math.abs(before.curve.speed)*.03
	for i,n in before.probes do assert(after.probes[i]==n,"Unmatched sample positions in car "..i) end
	local brakingMatched=math.abs(after.brake.speed-before.brake.speed)<=math.abs(before.brake.speed)*.03
		and math.abs(after.brake.tailSpeed-before.brake.tailSpeed)<=math.abs(before.brake.tailSpeed)*.03
		and math.min(before.brake.speed,before.brake.tailSpeed,after.brake.speed,after.brake.tailSpeed)>nominal*.8
	results.comparison={
		curveSpeedMatched=cruiseMatched and before.reachedSpeed and after.reachedSpeed,
		stopSpeedMatched=brakingMatched and before.brake.speed>nominal*.8,
		meshCountsChanged=(before.train.meshes~=after.train.meshes or before.loco.meshes~=after.loco.meshes),
		changePct=delta,
	}
	if results.comparison.curveSpeedMatched then
		for _,k in {"rider","p95","roll","vertical","lateral"} do diff(k,before.curve[k],after.curve[k]) end
		diff("physicsMedian",before.server.physicsMedian,after.server.physicsMedian)
		diff("physics95",before.server.physics95,after.server.physics95)
	end
	if results.comparison.stopSpeedMatched then
		for _,k in {"engineStuds","tailStuds","seconds"} do diff(k,before.brake[k],after.brake[k]) end
	end
end
return game:GetService("HttpService"):JSONEncode(results)
