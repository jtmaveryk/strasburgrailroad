-- Studio Play Server only, one client parked outside Station 2. Run in the server command bar.
-- SRC 90 reverses into an open coupler. Only the game's Touched handlers may connect it.
-- Mimic the cab's output to GOING, not the client input UI. No auxiliary forces, wheel
-- spin injection, direct velocity edits, rope edits or scripts added to the train.
-- For a quick smoke check, use only the first case. "installed" leaves properties as found.
-- The three coach IDs accept control, balanced, light (1%) and rebound (0%).
-- Hopper stock-028 supports control or balanced. All four also accept installed.
local cases = {
	{id="stock-026", variant="control"},
	{id="stock-026", variant="balanced"},
	{id="stock-026", variant="rebound"},
	{id="stock-026", variant="light"},
}
-- END CASES
local run = game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer(), "Play server only")
local lib = game.ServerStorage.RailroadStock
local factory = require(game.ServerScriptService.StockFactory)
local cars = {
	["stock-026"]='SRC "Cherry Crest" Coach Car w/ regen',
	["stock-029"]='SRC "Walnut Hollow" Coach Car w/ regen',
	["stock-056"]="PRR Passenger Coach 3701",
	["stock-028"]="CEFX 3 bay round hatch",
}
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
	for _,child in copy:GetChildren() do
		if child:IsA("Model") then
			if child.Name==cars[id] or child:FindFirstChild(cars[id]) then
				assert(not choice)
				choice=child
			else
				child:Destroy()
			end
		end
	end
	assert(choice, "Expected single car missing")
	local top=coupler(copy,true)
	local n,y,z=0,0,0
	for _,p in copy:GetDescendants() do
		if isWheel(p) then
			n+=1
			y+=p.Position.Y-p.Size.Y*.5
			z+=p.Position.Z
		end
	end
	assert(n==8)
	-- Translate only the detached template to the clear straight. Orientations stay authored.
	copy:PivotTo(copy:GetPivot()+Vector3.new(116-top.Position.X,rail+.05-y/n,center-z/n))
end
-- Original physical properties of just the four named cars, measured before installation.
-- This also makes the control reproducible from an already-prepared catalog.
local function variant(copy,test)
	local tag=test.variant
	if tag=="installed" then return {installed=copy:GetAttribute("RideBalance") or 0} end
	local hopper=test.id=="stock-028"
	assert(tag=="control" or tag=="balanced" or (not hopper and (tag=="rebound" or tag=="light")))
	local holders,wheels,upper={},{},nil
	for _,p in copy:GetDescendants() do
		if not p:IsA("BasePart") or p.Massless then continue end
		if isWheel(p) then
			assert(math.abs(p.Size.Y-(hopper and 3.7 or 3.4))<.01)
			table.insert(wheels,p)
			if not hopper then
				p.CustomPhysicalProperties = if test.id=="stock-056" then PhysicalProperties.new(7.85,.01,.25,1,1,1) else nil
				assert(math.abs(p.CurrentPhysicalProperties.Density-7.85)<.01)
			end
		elseif p.Name==(hopper and "Truck Holder" or "AHandle") then
			p.CustomPhysicalProperties = if hopper then nil else PhysicalProperties.new(100,.4,.25,1,1,1)
			assert(math.abs(p.Mass-(hopper and 1727 or 44485))<2)
			table.insert(holders,p)
		elseif hopper and p.Name=="Collider" and p:IsA("Part") and p.Shape==Enum.PartType.Block and p.Size.X>69 then
			assert(not upper)
			p.CustomPhysicalProperties=nil
			assert(math.abs(p.Mass-56195)<2)
			upper=p
		end
	end
	assert(#holders==2 and #wheels==8 and (not hopper or upper))
	local moved,err=0,0
	local function density(p,d,soft)
		local f=p.CurrentPhysicalProperties
		p.CustomPhysicalProperties=PhysicalProperties.new(d,f.Friction,soft and 0 or f.Elasticity,
			f.FrictionWeight,soft and 100 or f.ElasticityWeight,f.AcousticAbsorption)
	end
	local function transfer(from,parts,share,soft)
		local old,total=from.Mass,0
		for _,p in parts do total+=p.Mass end
		local scale=1+old*share/total
		local delta=-total
		for _,p in parts do
			density(p,math.min(100,p.CurrentPhysicalProperties.Density*scale),soft)
			delta+=p.Mass
		end
		if delta>0 then density(from,from.CurrentPhysicalProperties.Density*(1-delta/old),false) end
		moved+=delta
		err+=math.abs(from.Mass-old+delta)
	end
	if hopper and tag=="balanced" then
		transfer(upper,holders,.35,false)
	elseif not hopper and tag~="control" then
		local share=if tag=="balanced" then .03 elseif tag=="light" then .01 else 0
		for _,h in holders do
			local ws={}
			for _,p in wheels do
				if p:IsDescendantOf(h.Parent) then table.insert(ws,p) end
			end
			assert(#ws==4)
			transfer(h,ws,share,true)
		end
	end
	assert(err<.1)
	return {shift=moved,massError=err}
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
	local a,b,body
	local wheels={}
	for _,p in coach:GetDescendants() do
		if p:IsA("Seat") then
			if not a or p.Position.X<a.Position.X then a=p end
			if not b or p.Position.X>b.Position.X then b=p end
		end
		if p:IsA("BasePart") and not p.Massless and p.Size.Magnitude>25 and (not body or p.Mass>body.Mass) then body=p end
		if isWheel(p) then table.insert(wheels,p) end
	end
	assert(#wheels==8)
	if a and b and a~=b then return {a,b},wheels end
	return {assert(body)},wheels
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
		local function step(requireLink)
			local dt=run.PostSimulation:Wait()
			row.elapsed+=dt
			if dt>1/30 then row.longFrames+=1 end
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
					local v=p:GetVelocityAtPosition(p.Position+p.CFrame.UpVector*2.2)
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
		for notch=1,3 do
			gear(notch,1)
			phase("notch"..notch,1,true)
			checkMotors(notch,1)
		end
		row.stage="pull"
		local cruise=phase("cruise",2.5,true)
		row.pulledStuds=body.Position.X-x0
		assert(row.pulledStuds>10 and cruise.carSpeed>5 and cruise.engineSpeed>5,"No sustained pull")
		row.stage="stop"
		local stopX,carX=proxy.Position.X,body.Position.X
		local quiet,sec,far,carFar=0,0,0,0
		row.stopStartSpeed=proxy.AssemblyLinearVelocity.X
		gear(0,1)
		while quiet<.4 do
			local dt=step(true)
			sec+=dt
			far=math.max(far,proxy.Position.X-stopX)
			carFar=math.max(carFar,body.Position.X-carX)
			if math.abs(proxy.AssemblyLinearVelocity.X)<.4 and math.abs(body.AssemblyLinearVelocity.X)<.4 then
				quiet+=dt
			else
				quiet=0
			end
			row.brake={seconds=sec-quiet,engineStuds=far,carStuds=carFar}
			assert(sec<8,"Stop exceeded eight seconds")
		end
		checkMotors(0,1)
		gear(0,0)
		phase("stopped",.65,true)
		row.linkedAtStop=linked()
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
