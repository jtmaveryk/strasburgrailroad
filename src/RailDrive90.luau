-- Shared Rail Drive. A distance-indexed rail ribbon under the wheelsets.
-- Extend only the leading end, so a switch can't split the engine from its tender.
local track=require(game.ReplicatedStorage:WaitForChild("RerailTrack"))
local Cars=require(script.Parent:WaitForChild("RailCoaches"))
local Rail={}
local step=2
local function advance(cf,sign)
	local dir=cf.LookVector
	for gap=1,4 do
		local p=cf.Position+dir*(step*sign*gap)
		local nextFrame=track.snap(p,dir)
		if nextFrame and nextFrame.LookVector:Dot(dir)>.986 and (nextFrame.Position-p).Magnitude<.65
			and math.abs(nextFrame.Y-p.Y)<.30 then
			if gap==1 then return nextFrame end
			-- Only bridge a short frog gap when the same alignment resumes.
			if nextFrame.LookVector:Dot(dir)>.998 then return cf:Lerp(nextFrame,1/gap) end
			return nil
		end
	end
end
local function path(origin,rearLength,noseLength,nodes,first,last)
	local fresh=not nodes
	nodes=nodes or {[0]=origin}
	first,last=first or 0,last or 0
	local function extend(distance,rear,nose)
		local low=math.floor((distance-(rear or rearLength)-.55)/step)
		local high=math.ceil((distance+(nose or noseLength)+.5)/step)
		while first>low do
			local node=advance(nodes[first],-1)
			if not node then return false end
			first-=1
			nodes[first]=node
		end
		while last<high do
			local node=advance(nodes[last],1)
			if not node then return false end
			last+=1
			nodes[last]=node
		end
		while first<low do nodes[first]=nil first+=1 end
		while last>high do nodes[last]=nil last-=1 end
		return true
	end
	local function point(distance)
		local i=math.floor(distance/step)
		local t=distance/step-i
		local a,b=nodes[i].Position,nodes[i+1].Position
		-- Cubic Hermite using the directions of the two running faces.
		local v,w=nodes[i].LookVector*step,nodes[i+1].LookVector*step
		return a+(b-a)*(t*t*(3-2*t))+v*(t*(1-t)^2)-w*(t*t*(1-t))
	end
	local function pose(distance,half)
		local a,b=point(distance-half),point(distance+half)
		local x=(b-a).Unit
		local z=x:Cross(Vector3.yAxis).Unit
		return CFrame.fromMatrix((a+b)*.5,x,z:Cross(x),z)
	end
	if fresh then assert(extend(0),"Rail Drive needs a continuous starting track") end
	return {extend=extend,pose=pose,copy=function()
		return path(nil,nil,nil,table.clone(nodes),first,last)
	end}
end

-- 765 keeps the original fifty cab and Baker gear motors. The running
-- gear follows six independent chords of the same path used by No. 90.
local function rig765(model,frame,base)
	local targets={}
	local function mount(unit,name,x,half)
		local g=frame(unit,name,x,half)
		targets[unit]=g.root
		return g
	end
	local front,back=model.Connect,model.Tender.Connect
	local truck1,truck2=model["Tender truck 1"],model["Tender truck 2"]
	local x1,x2=truck1.AHandle.Position.X,truck2.AHandle.Position.X
	local body=mount(model,"RailEngine",base.X,math.abs(model["Driver0 axle"].AHandle.Position.X-base.X))
	local tank=mount(model.Tender,"RailTender",(x1+x2)*.5,math.abs(x1-x2)*.5)
	local pilot=mount(model["Leading truck"],"RailPilot",model["Lead axle"].AHandle.Position.X,2.5)
	local trail=mount(model["Trailing truck"],"RailTrailing",model["Trailing truck"].AHandle.Position.X,
		math.abs(model["Trail0 axle"].AHandle.Position.X-model["Trail1 axle"].AHandle.Position.X)*.5)
	local first=mount(truck1,"RailFront",x1,6.86)
	local last=mount(truck2,"RailRear",x2,6.86)
	local function axle(name,g)
		local unit=model[name.." axle"]
		local shaft=unit.AHandle
		local bearing=Instance.new("Motor6D")
		bearing.Name="RailAxle"
		bearing.Part0,bearing.Part1=g.root,shaft
		bearing.C0=g.root.CFrame:ToObjectSpace(CFrame.new(shaft.Position))
		bearing.C1=shaft.CFrame:ToObjectSpace(CFrame.new(shaft.Position))
		bearing:SetAttribute("Radius",unit.Collider.Size.Y*.5)
		bearing.Parent=g.root
		targets[unit]=shaft
	end
	axle("Lead",pilot)
	axle("Trail0",trail)
	axle("Trail1",trail)
	for i=0,5 do axle("TankWheel"..i,if i<3 then first else last) end
	for _,joint in model.AHandle:GetChildren() do
		if joint:IsA("Motor6D") then targets[joint.Part1.Parent]=joint.Part1 end
	end
	local roots={}
	for _,root in targets do roots[root]=true end
	for _,part in model:GetDescendants() do
		if not part:IsA("BasePart") or roots[part] then continue end
		local unit=part.Parent
		while not targets[unit] do unit=unit.Parent end
		-- Let the 765 flame layers sway around the grate without displacing the engine.
		local weld
		if model:GetAttribute("NKP765Furnace") and part.Name:match("^NKP_Flame[123]$") then
			weld=Instance.new("Weld")
			weld.Name="FireDraft"
			weld.C0=targets[unit].CFrame:ToObjectSpace(part.CFrame)
		elseif model:GetAttribute("NKP765Graphite") and unit==model.Tender and (part.Name:match("^NKP_Hatch[123]$") or part.Name=="NKP_TankWater") then
			weld=Instance.new("Weld")
			local hinge=part:GetAttribute("Hinge")
			weld.Name=if hinge then "FillerHinge" else "WaterLevel"
			weld.C1=hinge or CFrame.identity
			weld.C0=targets[unit].CFrame:ToObjectSpace(part.CFrame*weld.C1)
			weld:SetAttribute("Rest",weld.C0)
		else
			weld=Instance.new("WeldConstraint")
		end
		weld.Part0,weld.Part1=targets[unit],part
		weld.Parent=part
		part.Anchored=false
	end
	for root in roots do
		if root.Parent~=model then root.Anchored=false end
	end
	return body,tank,front,back,front.Position.X-base.X,base.X-back.Position.X
end

local function rig90(model,frame,base,groups)
	local engine,tender=model.Model.Locomotive,model.Model.Tender
	local axle=engine["Eccentric Axle"].Wheel.Position
	local body=frame(engine,"RailEngine",base.X,13.6)
	local trucks={}
	for _,o in tender:GetChildren() do
		if o.Name=="Truck" then table.insert(trucks,o:GetPivot().Position) end
	end
	assert(#trucks==2)
	local mid=(trucks[1]+trucks[2])*.5
	local tank=frame(tender,"RailTender",mid.X,math.abs(trucks[1].X-mid.X),mid.Z)
	local pilot=engine["Leading Truck"]
	frame(pilot,"RailPilot",pilot.Axle.Axle.Position.X,2.5)
	for _,o in tender:GetChildren() do
		if o.Name=="Truck" then
			local p=o:GetPivot().Position
			frame(o,if p.X<mid.X then "RailRear" else "RailFront",p.X,3.8,p.Z)
		end
	end
	local function joint(container,group,name,pivot)
		local ref
		for _,part in container:GetDescendants() do
			if part:IsA("BasePart") then ref=part break end
		end
		if not ref then return end
		local motor=Instance.new("Motor6D")
		motor.Name=name
		motor.Part0,motor.Part1=group.root,ref
		motor.C0=group.root.CFrame:ToObjectSpace(CFrame.new(pivot))
		motor.C1=ref.CFrame:ToObjectSpace(CFrame.new(pivot))
		motor.Parent=group.root
		groups[container]={root=ref}
	end
	for _,o in engine:GetChildren() do
		if o.Name=="Driving Axle" or o.Name=="Eccentric Axle" then
			joint(o,body,"Driver",o.Wheel.Position)
		elseif o.Name=="Rod" then
			joint(o,body,if o:GetPivot().Z<base.Z then "LeftRod" else "RightRod",axle)
		elseif o.Name=="Valve Gear" then
			local side=if o:GetPivot().Z<base.Z then "Left" else "Right"
			for _,link in o:GetChildren() do
				if link:IsA("Model") then joint(link,body,side..link.Name,axle) end
			end
		end
	end
	joint(pilot.Axle,groups[pilot],"PilotWheel",pilot.Axle.Axle.Position)
	local bell=engine["AnimatedBell Kit (Manual)"].Bell
	joint(bell.Top,body,"Bell",bell.Top.BL.Position)
	joint(bell.Clanger,body,"Clapper",bell.Clanger.CL.Position)
	for _,o in model:GetDescendants() do
		if o:IsA("BasePart") and (o.Parent~=model or o.Name=="Delete") then
			local parent=o.Parent
			while parent~=model and not groups[parent] do parent=parent.Parent end
			local group=groups[parent] or tank
			if group.root~=o then
				local weld=Instance.new("WeldConstraint")
				weld.Part0,weld.Part1=group.root,o
				weld.Parent=o
			end
			o.Anchored=false
			if o.Position.Y<base.Y+3.7 and o.Name~="Connect" then o.CanCollide=false end
		end
	end
	return body,tank,engine.Connect,tender.Connect,30.5,65.45
end

function Rail.new(model,seat,proxy)
	local berkshire=model:HasTag("Berkshire765")
	local base,custom
	if model:GetAttribute("FleetRig") then
		base,custom=require(script.Parent.RailRig).measure(model,seat)
	elseif berkshire then
		base=(model["Driver0 axle"].AHandle.Position+model["Driver3 axle"].AHandle.Position)*.5
			-Vector3.yAxis*model:GetAttribute("DriverRadius")
	else
		base=model.Model.Locomotive["Eccentric Axle"].Wheel.Position-Vector3.yAxis*model:GetAttribute("DriverRadius")
	end
	local origin=assert(track.snap(base,if custom then Vector3.xAxis else proxy.CFrame.LookVector),model.Name.." berth is off track")
	local groups,targets={},{}
	local function frame(parent,name,x,half,z)
		local root=Instance.new("Part")
		root.Name=name
		root.Size=Vector3.one
		root.Transparency=1
		root.CanCollide,root.CanQuery,root.CanTouch=false,false,false
		root.Anchored=true
		root.CFrame=CFrame.new(x,base.Y,z or base.Z)
		root.Parent=model
		local info={root=root,offset=x-base.X,half=half}
		groups[parent]=info
		table.insert(targets,info)
		return info
	end
	local rig=custom or (if berkshire then rig765 else rig90)
	local body,tank,front,back,noseLength,rearLength=rig(model,frame,base,groups)
	model:SetAttribute("RailFrames",#targets)
	-- The route coordinate can run either way. Keep local odometers continuous
	-- across coupling, uncoupling, and a change of controlling cab.
	local drive={speed=0,rim=0,distance=0,rotation=0,at=0,axis=1,
		route=path(origin,rearLength,noseLength)}
	local function pose(distance,half)
		local cf=drive.route.pose(drive.at+drive.axis*distance,half)
		return if drive.axis==1 then cf else cf*CFrame.Angles(0,math.pi,0)
	end
	function drive:takeRoute()
		self.route=self.route.copy()
	end
	local function place()
		for _,g in targets do
			local cf=pose(g.offset,g.half)
			if g.swingPin then
				-- The rail gives the truck's aim. Rotate around the chassis
				-- pin instead of letting the support slide away on a curve.
				local pin=g.swingPin
				local pivot=body.root.CFrame*pin
				local arm=g.offset-pin.X
				local aim=cf*Vector3.new(0,pin.Y,pin.Z)
				local x=(aim-pivot).Unit*math.sign(arm)
				local z=x:Cross(Vector3.yAxis).Unit
				cf=CFrame.fromMatrix(pivot,x,z:Cross(x),z)*CFrame.new(arm,-pin.Y,-pin.Z)
			end
			Cars.position(g,cf,drive.speed==0)
			if g~=body and g~=tank then g.root.AssemblyLinearVelocity=cf.RightVector*drive.speed end
		end
		body.root:SetAttribute("Odometer",Vector3.new(drive.distance,drive.rotation,drive.rim))
	end
	function drive:setSpeed(speed,rim)
		self.speed,self.rim=speed,rim
		seat:SetAttribute("RailSpeed",speed)
		proxy:SetAttribute("RailSpeed",speed)
		back:SetAttribute("RailSpeedX",speed*tank.root.CFrame.RightVector.X)
		model:SetAttribute("RailMoving",speed~=0)
	end
	function drive:halt()
		self:setSpeed(0,0)
		self.rimOverride=nil
		for _,g in targets do
			g.root.AssemblyLinearVelocity=Vector3.zero
			Cars.position(g,g.goal or g.root.CFrame,true)
		end
	end
	function drive:follow(lead,travel,speed,rim,dt)
		self.route=lead.route
		self.at=lead.at+lead.axis*self.offset
		self.axis=lead.axis*self.sign
		self.distance+=travel*self.sign
		-- Pickup can shorten the step to the coupler face and then reduce
		-- speed before follow(). A rolling tire covers the measured distance.
		if model:GetAttribute("RailCalibration") and rim==speed*self.sign and self.rim==self.speed then
			self.rotation+=travel*self.sign
		else
			self.rotation+=(rim+self.rim)*dt*.5
		end
		self:setSpeed(speed*self.sign,rim)
		place()
	end
	local consist=Cars.train(drive,model,front,back,noseLength,rearLength)
	function drive:move(speed,rim,dt)
		if self.group.lead~=self or model:GetAttribute("DisplayReplica") then return false end
		if speed==0 and self.speed==0 and self.rim==0 and rim==0 then
			local turning=false
			for _,d in self.group.engines do
				if d.rim~=0 or (d.rimOverride or 0)~=0 then turning=true break end
			end
			if not turning then return true end
		end
		local previous=self.group
		local amount=(speed+self.speed)*dt*.5
		local cars,rear,nose,travel=consist(speed,amount)
		local nextAt=self.at+self.axis*travel
		if self.axis<0 then rear,nose=nose,rear end
		local clear=(amount==0 or travel~=0) and self.route.extend(nextAt,rear,nose)
		if clear then
			self.at=nextAt
			if self.group~=previous then
				-- A moving cut shares momentum with a stationary pickup. Keep
				-- the two weight systems separate for mixed native consists.
				local before,after
				if model:GetAttribute("RailCalibration") then
					local perf=require(script.Parent.RailPerformance)
					before,after=perf.consist(previous),perf.consist(self.group)
				end
				if before and after and after.total>before.total then
					local fraction=before.total/after.total
					speed,rim=speed*fraction,rim*fraction
				elseif #self.group.engines>#previous.engines then
					local fraction=(previous.engineMass+previous.mass)/(self.group.engineMass+self.group.mass)
					speed,rim=speed*fraction,rim*fraction
				end
			end
			for _,d in self.group.engines do
				local wheel=if d==self then rim else d.rimOverride or speed*d.sign
				d:follow(self,travel,speed,wheel,dt)
			end
			Cars.place(cars,0,speed,pose)
		else
			for _,d in self.group.engines do d:halt() end
			Cars.halt(cars)
		end
		return clear
	end
	-- Wait for the welds to become active before positioning the five frames.
	model:GetPropertyChangedSignal("Parent"):Once(function()
		if model.Parent==workspace then place() end
	end)
	seat:SetAttribute("RailSpeed",0)
	proxy:SetAttribute("RailSpeed",0)
	model:AddTag("RailGuided90")
	return drive
end
return Rail
