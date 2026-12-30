-- Studio Play Server only, one client parked outside Station 2. Run in the server command bar.
-- SRC 90 reverses into an open coupler. Only the game's Touched handlers may connect it.
-- Mimic the cab's output to GOING, not the client input UI. No auxiliary forces, wheel
-- spin injection, direct velocity edits, rope edits or scripts added to the train.
-- Run against RailroadStock and RideOriginals in opposite orders. The two
-- versions keep their own running gear, mesh layout and coach mass settings.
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
	local a,b,body
	local wheels,seats={},{}
	for _,p in coach:GetDescendants() do
		if p:IsA("Seat") then
			table.insert(seats,p)
			if not a or p.Position.X<a.Position.X then a=p end
			if not b or p.Position.X>b.Position.X then b=p end
		end
		-- 3701 has no passenger Seats. Its original thin level floor survives both conversions.
		-- Use the identical authored frame instead of the heaviest part, which changes.
		if p:IsA("Part") and p.Parent.Name=="PRR Passenger Coach 3701" and p.Name=="Part" and p.CanCollide
			and (p.Size-Vector3.new(11.6,.1,74.55)).Magnitude<.01 then
			assert(not body and math.abs(p.CFrame.UpVector.Y)>.99)
			body=p
		elseif p:IsA("BasePart") and p.Name=="Collider" and not p.Massless and p.Size.Magnitude>25 and (not body or p.Mass>body.Mass) then
			body=p
		end
		if isWheel(p) then table.insert(wheels,p) end
	end
	assert(#wheels==8)
	if a and b then
		local ends={}
		for _,p in seats do
			if p.Position.X<=a.Position.X+.12 or p.Position.X>=b.Position.X-.12 then
				table.insert(ends,p)
			end
		end
		return ends,wheels
	end
	assert(body,"Original frame reference missing")
	return {body},wheels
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
		row.carStopSpeed=body.AssemblyLinearVelocity.X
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
