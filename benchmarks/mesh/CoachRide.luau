-- Run in a fresh Studio Play server, never Edit. Only detached copies are tuned.
-- Override the default cases with a list of {id, share, rebound, speed, ...} for paired passes.
-- "lower" moves freight body mass down into the truck on the two freight test models.
-- "share" transfers a fraction of hidden ballast to rotating cylinders on its own truck.
-- "rebound" requests low restitution on those same cylinders. Neither edits the rails.
-- To exercise the shipping candidate, replace the placeholder below with the contents of
-- RideBalance.luau except the final return statement, then set release=true on selected cases.
-- Use original templates. A template with RideBalance already set is not a valid control.
-- To measure an already prepared template, select installed=true without tuning options.
-- rider, vertical and lateral are RMS speeds (studs/s) at passenger head or freight frame
-- reference points. positionJitter is RMS deviation from linear interpolation (studs).
-- roll/pitch are RMS angular rates (degrees/s) on this east-west straight only.
local run = game:GetService("RunService")
assert(game.PlaceId == 5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning(), "Play server only")
local lib = game.ServerStorage.RailroadStock
local factory = require(game.ServerScriptService.StockFactory)
local cases = {
	{id="stock-026"},
	{id="stock-026", rebound=true},
	{id="stock-026", share=0.03},
	{id="stock-026", share=0.03, rebound=true},
}
-- END CASES
local flat = {["stock-019"]=true,["stock-028"]=true}
local allowed = {["stock-019"]=true,["stock-028"]=true,["stock-026"]=true, ["stock-029"]=true, ["stock-056"]=true}
local function rounded(x)
	return math.round(x * 1e6) / 1e6
end

local function wheelPart(p)
	return p:IsA("Part") and p.CanCollide and p.Shape == Enum.PartType.Cylinder
		and (p.Name == "Wheel Collide" or (p.Name=="Collider" and p.Size.Y < 5))
end
local balance = nil -- INSERT BALANCE
local function tune(sample, test)
	assert(not sample.Parent and allowed[sample:GetAttribute("StockId")])
	if test.release then
		assert(balance, "Insert RideBalance.luau before using release=true")
		return assert(balance(sample))
	end
	local share = test.share or 0
	assert(share >= 0 and share <= .1)
	local changed = {trucks=0,wheels=0,moved=0,massError=0}
	local function set(p, density, soft)
		local f = p.CurrentPhysicalProperties
		p.CustomPhysicalProperties = PhysicalProperties.new(density, f.Friction, soft and 0 or f.Elasticity,
			f.FrictionWeight, soft and 100 or f.ElasticityWeight, f.AcousticAbsorption)
	end
	for _, handle in sample:GetDescendants() do
		local legacy = flat[test.id]
		if handle.Name ~= (legacy and "Truck Holder" or "AHandle") or not handle:IsA("BasePart") then continue end
		if legacy and (handle.Parent.Name~="Truck" and handle.Parent.Name~="Trucc") then continue end
		local wheels, hinges, mass = {}, 0, 0
		for _, p in handle.Parent:GetDescendants() do
			if wheelPart(p) then
				assert(not p.Massless and p.Shape == Enum.PartType.Cylinder)
				table.insert(wheels, p)
				mass += p.Mass
			elseif legacy and p:IsA("Rotate") and p.Part0 and p.Part0.Name=="Collider" and p.Part1==handle then
				hinges+=1
			elseif p:IsA("HingeConstraint") and p.Name == "VS2Hinge" then
				assert(p.ActuatorType == Enum.ActuatorType.None and p.Attachment0.Parent == handle)
				hinges += 1
			end
		end
		if legacy then
			assert(#wheels==4 and hinges==4 and (share==0 or not handle.Massless))
		else
			assert((hinges==2 or hinges==3) and #wheels==2*hinges and not handle.Massless)
		end
		assert(not legacy or share == 0, "Legacy wheels are welded to the truck")
		local before = handle.Mass
		local scale = 1 + share * before / mass
		local moved = -mass
		for _, wheel in wheels do
			if share > 0 or test.rebound then
				set(wheel, math.min(100, wheel.CurrentPhysicalProperties.Density * scale), test.rebound)
			end
			moved += wheel.Mass
		end
		if share > 0 then set(handle, handle.CurrentPhysicalProperties.Density * (1 - moved / before), false) end
		changed.massError += math.abs(handle.Mass - before + moved)
		changed.trucks += 1
		changed.wheels += #wheels
		changed.moved += moved
	end
	if test.lower then
		assert(test.lower>0 and test.lower<=.5)
		assert(test.id=="stock-028" or test.id=="stock-019")
		for _,car in sample:GetChildren() do
			if not car:IsA("Model") then continue end
			local upper,weight=nil,{}
			for _,part in car:GetDescendants() do
				if not part:IsA("BasePart") or part.Massless then continue end
				if (test.id=="stock-028" and part.Name=="Collider" and part.Mass>50000) or (test.id=="stock-019" and part.Name=="Main Body") then
					assert(not upper)
					upper=part
				elseif test.id=="stock-028" and part.Name=="Truck Holder" then
					table.insert(weight,part)
				elseif test.id=="stock-019" and wheelPart(part) then
					table.insert(weight,part)
				end
			end
			assert(upper and #weight==(test.id=="stock-028" and 2 or 8))
			local before=upper.Mass
			local moved=0
			for _,p in weight do
				local f=p.CurrentPhysicalProperties
				local orig=p.Mass
				set(p, math.min(100, f.Density * (1 + before * test.lower / (#weight*orig))), false)
				moved+=p.Mass-orig
			end
			set(upper, upper.CurrentPhysicalProperties.Density*(1-moved/before),false)
			changed.moved+=moved
			changed.massError+=math.abs(upper.Mass-before+moved)
		end
	end
	assert(changed.massError < .25, "Ballast transfer changed train mass")
	return changed
end

-- Use two far-apart rider positions per seated car. For unseated cars use the largest frame. Taking velocity at head height includes
-- the motion from pitch and roll, which a center-of-mass reading alone would miss.
local function inspect(model)
	local roots, bodies, riders, wheels, rolling, ropes, seats = {}, {}, {}, {}, {}, {}, {}
	local counts = {mass=0,roots=0,cars=0,riders=0,axles=0,wheels=0,links=0}
	for _, car in model:GetChildren() do
		if not car:IsA("Model") then continue end
		local low, high, frame
		for _, p in car:GetDescendants() do
			if p:IsA("BasePart") and not p.Massless and p.Size.Magnitude>25 and (not frame or p.Mass>frame.Mass) then frame=p end
			if p:IsA("Seat") then
				table.insert(seats,p)
				if not low or p.Position.X < low.Position.X then low=p end
				if not high or p.Position.X > high.Position.X then high=p end
			end
		end
		if not low then low,high=frame,frame end
		assert(low, "No body reference for "..car.Name)
		if low then
			table.insert(bodies,low)
			table.insert(riders,low)
			if high ~= low then table.insert(riders,high) end
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local root = assert(p.AssemblyRootPart)
			assert(not root.Anchored and root:IsDescendantOf(model), "Detached or occupied copy")
			if not roots[root] then
				roots[root] = true
				counts.mass += root.AssemblyMass
				counts.roots += 1
			end
			if wheelPart(p) then
				table.insert(wheels,p)
				if not rolling[root] then
					rolling[root] = p
					counts.axles += 1
				end
			end
		elseif p:IsA("RopeConstraint") and p.Enabled and p.Attachment0 and p.Attachment1 then
			assert(p.Attachment0:IsDescendantOf(model) and p.Attachment1:IsDescendantOf(model))
			table.insert(ropes,p)
		end
	end
	counts.cars, counts.riders, counts.wheels, counts.links = #bodies, #riders, #wheels, #ropes
	assert(#riders>0 and (#wheels == 2*counts.axles or #wheels == counts.axles or #wheels == 4*counts.axles) and #wheels>0)
	for _, p in seats do assert(not p.Occupant) end
	-- Fix ownership for this measurement only. Do not change automatic ownership in play code.
	for root in roots do
		assert(root:CanSetNetworkOwnership())
		if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner() then root:SetNetworkOwner(nil) end
	end
	return {roots=roots,bodies=bodies,riders=riders,wheels=wheels,rolling=rolling,ropes=ropes,seats=seats,counts=counts}
end

local function accelerate(rig, speed)
	-- Initialize a freely rolling train once. Fixed freight sliders share their truck root.
	for _, seat in rig.seats do assert(not seat.Occupant) end
	for root in rig.roots do
		assert(not root:GetNetworkOwner())
		local axle = rig.rolling[root]
		if axle and rig.counts.wheels <= 2*rig.counts.axles then
			local axis = axle.CFrame.RightVector
			root.AssemblyAngularVelocity = axis * (-speed * math.sign(axis.Z) / (.5*axle.Size.Y))
		end
		root:ApplyImpulse(Vector3.new((speed - root.AssemblyLinearVelocity.X) * root.AssemblyMass,0,0))
	end
end

-- Set only longitudinal speed, using a line actuator at the body center of mass.
-- Templates have open couplers, so each car is drawn independently by default.
-- No actuator resists lateral, vertical or angular movement. coast=true skips them.
local function pull(rig,speed,test)
	if test.coast then return end
	local front=rig.bodies[1]
	for _,p in rig.bodies do
		if p.Position.X<front.Position.X then front=p end
	end
	for _,p in rig.bodies do
		if test.leadOnly and p~=front then continue end
		local a=Instance.new("Attachment")
		a.Position=p.CFrame:PointToObjectSpace(p.AssemblyCenterOfMass)
		a.Parent=p
		local motor=Instance.new("LinearVelocity")
		motor.RelativeTo=Enum.ActuatorRelativeTo.World
		motor.VelocityConstraintMode=Enum.VelocityConstraintMode.Line
		motor.LineDirection=Vector3.xAxis
		motor.LineVelocity=speed
		motor.ForceLimitsEnabled=false
		motor.Attachment0=a
		motor.Parent=a
	end
end
local function measure(rig,duration,detail)
	local clock = os.clock()
	local car = rig.bodies[1]
	local origin = car.Position
	local roll2,pitch2,side2,vert2,axle2,sidePeak,vertPeak = 0,0,0,0,0,0,0
	local yMin,yMax,zMax,stretch,frames,elapsed = math.huge,-math.huge,0,0,0,0
	local accel2,delta2,pulseTime,spikes,dtMax = 0,0,0,0,0
	local prevAt,prevStep,lastDt,position2,positionTime = {},{},0,0,0
	local samples,prev,initial,perRider = {},{},{},{}
	local startY, startX = {}, {}
	for _,p in rig.bodies do startX[p]=p.Position.X end
	for _, w in rig.wheels do startY[w]=w.Position.Y end
	for _, seat in rig.riders do initial[seat]=seat.Position perRider[seat]=0 end
	while elapsed < duration do
		local dt = run.PostSimulation:Wait()
		assert(os.clock()-clock < 15, "Low simulation rate, shorten test")
		frames += 1
		elapsed += dt
		dtMax = math.max(dtMax,dt)
		if dt > 1/30 then spikes+=1 end
		if frames>1 then pulseTime+=dt end
		if frames>2 then positionTime+=dt end
		for _, p in rig.bodies do
			local omega = p.AssemblyAngularVelocity
			roll2 += omega.X^2 * dt
			pitch2 += omega.Z^2 * dt
		end
		for _, p in rig.riders do
			local at = p.Position
			local head = at + p.CFrame.UpVector * 2.2
			local v = p:GetVelocityAtPosition(head)
			local last = prev[p]
			if last and dt>0 then
				local dv = v-last
				accel2 += (dv.Y^2 + dv.Z^2) / dt
				local step = head-prevAt[p]
				if prevStep[p] and lastDt>0 then
					-- Reject steady translation. Compare the middle head position with the
					-- line joining its surrounding frames using their actual simulation times.
					local residual = (prevStep[p] * dt - step * lastDt) / (lastDt+dt)
					position2 += (residual.Y^2+residual.Z^2) * dt
				end
				prevStep[p]=step
				delta2 += (dv.Y^2 + dv.Z^2) * dt
			end
			prev[p],prevAt[p]=v,head
			side2 += v.Z^2 * dt
			vert2 += v.Y^2 * dt
			local power = v.Z^2 + v.Y^2
			perRider[p] += power * dt
			table.insert(samples,power)
			vertPeak=math.max(vertPeak,math.abs(v.Y))
			sidePeak=math.max(sidePeak,math.abs(v.Z))
			zMax=math.max(zMax,math.abs(at.Z-initial[p].Z))
		end
		lastDt=dt
		for _, w in rig.wheels do
			local dy=w.Position.Y-startY[w]
			yMin=math.min(yMin,dy)
			yMax=math.max(yMax,dy)
			axle2 += w.AssemblyLinearVelocity.Y^2 * dt
		end
		for _, rope in rig.ropes do
			local a,b=rope.Attachment0,rope.Attachment1
			assert(a and b, "Coupler disconnected")
			stretch=math.max(stretch,(a.WorldPosition-b.WorldPosition).Magnitude-rope.Length)
		end
		assert(yMin > -1 and yMax < 1 and zMax < 2, "Coach moved outside the test lane")
	end
	table.sort(samples)
	local den,bodyDen = elapsed*#rig.riders, elapsed*#rig.bodies
	local links=0
	for _,r in rig.ropes do if r.Attachment0~=r.Attachment1 then links+=1 end end
	local row = {coupledRopes=links,frames=frames,simSec=elapsed,wallSec=os.clock()-clock,maxDtMs=1000*dtMax,longFrames=spikes,
		studs=car.Position.X-origin.X,endSpeed=car.AssemblyLinearVelocity.X,
		lateral=math.sqrt(side2/den),vertical=math.sqrt(vert2/den),
		rider=math.sqrt((side2+vert2)/den),p95=math.sqrt(samples[math.ceil(.95*#samples)]),
		roll=math.deg(math.sqrt(roll2/bodyDen)),pitch=math.deg(math.sqrt(pitch2/bodyDen)),
		wheelVertical=math.sqrt(axle2/(elapsed*#rig.wheels)),wheelRise=yMax,wheelDrop=-yMin,
		deltaV=math.sqrt(delta2/(pulseTime*#rig.riders)),accel=math.sqrt(accel2/(pulseTime*#rig.riders)),
		positionJitter=math.sqrt(position2/(positionTime*#rig.riders)),
		maxVertical=vertPeak,maxSide=sidePeak,sideDrift=zMax,maxRopeStretch=stretch}
	row.minStuds,row.maxStuds=math.huge,-math.huge
	for p,x in startX do
		row.minStuds=math.min(row.minStuds,math.abs(p.Position.X-x))
		row.maxStuds=math.max(row.maxStuds,math.abs(p.Position.X-x))
	end
	for k,v in row do row[k]=rounded(v) end
	if detail then
		row.byCar={}
		for _, p in rig.riders do
			local group=p.Parent
			while group.Parent and group.Parent.Parent ~= workspace do group=group.Parent end
			row.byCar[group.Name]=math.max(row.byCar[group.Name] or 0,rounded(math.sqrt(perRider[p]/elapsed)))
		end
	end
	return row
end

local results = {}
for _, test in cases do
	local sample,model
	local row = {test=test}
	local ok,err=pcall(function()
		assert(allowed[test.id])
		for _, m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),"Use a clear test track") end
		for _, template in lib:GetChildren() do
			if template:GetAttribute("StockId")==test.id then sample=template:Clone() break end
		end
		assert(sample,"Template missing")
		assert((not not sample:GetAttribute("RideBalance")) == (not not test.installed), "Check installed flag")
		assert(not test.installed or not (test.release or test.share or test.lower or test.rebound),"Already prepared")
		sample:SetAttribute("UsesStockMouse",nil)
		row.tune = tune(sample,test)
		model = assert(factory.spawn(sample,nil))
		sample:Destroy()
		sample = nil
		run.Heartbeat:Wait()
		local rig = inspect(model)
		row.rig = rig.counts
		assert(row.rig.wheels == row.tune.wheels)
		task.wait(test.settle or 2)
		if (test.idle or 1) > 0 then row.idle = measure(rig,test.idle or 1,test.detail) end
		local speed,seconds = test.speed or -20,test.seconds or 3
		assert(speed<0 and speed>=-45 and -speed * (seconds+.4) <= 75, "Keep the pass on straight track")
		accelerate(rig,speed)
		pull(rig,speed,test)
		task.wait(.25)
		row.roll = measure(rig,seconds,test.detail)
		for root in rig.roots do assert(not root:GetNetworkOwner(),"Authority changed") end
	end)
	if sample then sample:Destroy() end
	if model then model:Destroy() end
	row.cleaned=(not sample or not sample.Parent) and (not model or not model.Parent)
	if not ok then row.error=tostring(err) end
	table.insert(results,row)
	if not ok then break end
	task.wait(.25)
end
return game.HttpService:JSONEncode(results)
