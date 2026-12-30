-- Rail Drive passenger stock. Each vehicle owns its frame, two articulated
-- trucks where fitted, and two standard knuckles with replicated rope links.
local Track=require(game.ReplicatedStorage:WaitForChild("RerailTrack"))
local Cars={}
local ends={}
local byUnit={}
local cut={}
local gap=1.05
-- Passenger sets include some generically named and unseated coaches.
local passengerIds={
	[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[11]=true,[12]=true,[13]=true,
	[14]=true,[15]=true,[16]=true,[26]=true,[29]=true,[44]=true,[45]=true,[46]=true,
	[55]=true,[56]=true,[58]=true,[61]=true,[90]=true,
}

-- A character teleport can carry an anchored assembly with an active seat
-- weld. Hold only parked frames at the last pose chosen by the route.
local parked={}
local checking=false
local function checkParked()
	for root,goal in parked do
		if not root:IsDescendantOf(workspace) then
			parked[root]=nil
		elseif root.CFrame~=goal then
			root.CFrame=goal
		end
	end
	checking=next(parked)~=nil
	if checking then task.delay(.25,checkParked) end
end
local function hold(g)
	parked[g.root]=g.goal or g.root.CFrame
	if not checking then
		checking=true
		task.delay(.25,checkParked)
	end
end
function Cars.position(g,cf,stopped)
	g.root.CFrame=cf
	g.goal=g.root.CFrame
	if stopped then hold(g) else parked[g.root]=nil end
end


local function mate(port)
	local a=port.RopeConstraint.Attachment1
	if a and a~=port.Attachment and a.Parent and a.Parent:IsDescendantOf(workspace) then return a.Parent end
end
local function link(a,b)
	a.RopeConstraint.Attachment1=b.Attachment
	b.RopeConstraint.Attachment1=a.Attachment
end
local rebuild
local function changed(car)
	local group=car and car.group
	if not group or group.dirty then return end
	group.dirty=true
	-- Both reciprocal ropes are released in the same server callback.
	task.defer(function()
		if group.lead.group==group and group.lead.model.Parent==workspace then rebuild(group,group.lead) end
	end)
end
function Cars.release(a,b)
	if ends[a] or ends[b] then
		cut[a],cut[b]=b,a
		changed(ends[a] or ends[b])
	end
end
local function watchLink(port,car)
	ends[port]=car
	local last
	port.RopeConstraint:GetPropertyChangedSignal("Attachment1"):Connect(function()
		local other=mate(port)
		if not other and last then
			-- A rope may also clear when the opposite model is removed.
			if last:IsDescendantOf(workspace) then cut[port],cut[last]=last,port end
			changed(car)
		end
		last=other
	end)
end
local function rootFor(car,name,x,y,z)
	local root=Instance.new("Part")
	root.Name=name
	root.Size=Vector3.one
	root.Transparency=1
	root.CanCollide,root.CanQuery,root.CanTouch=false,false,false
	root.Anchored=true
	root.CFrame=CFrame.new(x,y,z)
	root.Parent=car
	return root
end
local function centerX(truck)
	local marker=truck:FindFirstChild("WheelTruck",true)
	return if marker then marker.WorldPosition.X else truck:GetPivot().X
end
-- Put each speaker over the middle of its own seating bay. The RailBody
-- origin is at rail height, with local X running along the car.
local function installSpeakers(body,half,open)
	local count=math.max(2,math.ceil(half*2/23))
	local spacing=half*2/count
	local curve=if open then {[0]=1,[8]=1,[14]=.62,[22]=.29,[36]=.12,[58]=.04,[88]=0}
		else {[0]=1,[8]=1,[14]=.58,[22]=.19,[36]=.065,[50]=.022,[70]=0}
	for i=1,count do
		local point=Instance.new("Attachment")
		point.Name="CoachPASpeaker"..i
		point.Position=Vector3.new((i-.5)*spacing-half,13,0)
		local speaker=Instance.new("AudioEmitter")
		speaker.Name="CoachPAEmitter"
		speaker.AudioInteractionGroup="Strasburg.CoachPA"
		speaker.DistanceAttenuationMode=Enum.DistanceAttenuationMode.Custom
		speaker:SetDistanceAttenuation(curve)
		speaker.Parent=point
		point.Parent=body
	end
	body:SetAttribute("CoachPASpeakers",count)
end
local function stockMass(unit)
	local mass=0
	for _,part in unit:GetDescendants() do
		if part:IsA("BasePart") and not part.Massless then mass+=part:GetMass() end
	end
	return math.max(1,mass)
end

-- Some freight axles are siblings of their trucks. On the older coaches
-- the two visible wheel discs and the steel shaft share an axle model.
-- Use the recovered axle parts in preference to turning the entire truck.
local bundled={
	["stock-004"]=true,["stock-018"]=true,["stock-019"]=true,["stock-020"]=true,
	["stock-028"]=true,["stock-098"]=true,["rail-stock-061"]=true,
}
local wheelStock={
	["rail-stock-026"]=true,["rail-stock-029"]=true,["rail-stock-056"]=true,
	["rail-stock-058"]=true,["rail-stock-061"]=true,["rail-stock-090"]=true,
	["stock-032"]=true,["stock-033"]=true,["stock-098"]=true,
}
local function wheelsets(objects,center,floor)
	local rows,seen={},{}
	for _,p in objects do
		if not p:IsA("BasePart") or p.Transparency>=.98 then continue end
		local position=p.Position
		local y=position.Y-floor
		if y<1.25 or y>2.25 or math.abs(position.Z-center.Z)>.55 then continue end
		local shaft=p:IsA("Part") and p.Shape==Enum.PartType.Cylinder and p.Size.X>8
			and math.abs(p.CFrame.RightVector.Z)>.99 and p.Parent.Name=="Model"
		if not shaft and p.Name~="Coach Axle" and not (p:IsA("UnionOperation")
			and (p.Name=="Axle" or p.Parent.Name=="Axle" or p.Parent.Name=="Truck")) then continue end
		local function extent(axis) return p.Size:Dot(p.CFrame:VectorToObjectSpace(axis):Abs()) end
		local x,h=extent(Vector3.xAxis),extent(Vector3.yAxis)
		-- Some hopper unions were stored 30 degrees into a turn. A
		-- rotated bounding box overstates the diameter of a round wheel.
		if p.Name=="Axle" and math.abs(p.CFrame.RightVector.Z)>.99 then x,h=p.Size.Y,p.Size.Z end
		if not shaft and (x<2.8 or x>5.2 or math.abs(x-h)>.24 or extent(Vector3.zAxis)<7) then continue end
		local row={hub=p,parts={p},x=position.X,r=y,front=position.X>center.X}
		if shaft then
			for _,disc in p.Parent:GetChildren() do
				if disc:IsA("UnionOperation") and disc.Transparency<.98
					and math.abs(disc.Position.X-position.X)<.08 and math.abs(disc.Position.Y-position.Y)<.08 then
					table.insert(row.parts,disc)
				end
			end
			if #row.parts~=3 then continue end
		end
		-- The hopper has a separate two-piece shaft through each axle.
		if p.Name=="Axle" and p.Parent.Name=="Truck" then
			for _,part in p.Parent:GetChildren() do
				if part.Name=="Axle detail" and (part.Position-position).Magnitude<.2 then
					table.insert(row.parts,part)
				end
			end
		end
		for _,part in row.parts do seen[part]=row end
		table.insert(rows,row)
	end
	return rows,seen
end

-- Some original cars are already pitched for their siding. Work in the
-- plane of the wheels so that Rail Drive only applies the grade once.
local function level(unit,rows)
	local fore,aft=Vector3.zero,Vector3.zero
	local n=0
	for _,row in rows do
		if row.front then fore+=row.hub.Position n+=1 else aft+=row.hub.Position end
	end
	if n==0 or n==#rows then return end
	fore/=n
	aft/=(#rows-n)
	local mid=(fore+aft)*.5
	local along=(fore-aft).Unit
	local side=along:Cross(Vector3.yAxis).Unit
	local datum=CFrame.fromMatrix(mid,along,side:Cross(along),side)
	unit:PivotTo(CFrame.new(mid)*datum:ToObjectSpace(unit:GetPivot()))
	return mid
end

local function wheelbase(rows,front,truck)
	local lo,hi=math.huge,-math.huge
	for _,row in rows do
		if row.front==front then lo=math.min(lo,row.x) hi=math.max(hi,row.x) end
	end
	if hi>lo then return (lo+hi)*.5,(hi-lo)*.5 end
	-- Fallback for old stock with only one free axle on the truck.
	local bolster=truck:FindFirstChild("Truck Connector")
	if hi==lo and bolster and bolster:IsA("BasePart") then
		return bolster.Position.X,math.abs(hi-bolster.Position.X)
	end
end

local function axleMotor(row,root)
	local j=Instance.new("Motor6D")
	local pivot=CFrame.new(row.hub.Position)
	j.Name="CoachAxle"
	j.Part0,j.Part1=root,row.hub
	j.C0,j.C1=root.CFrame:ToObjectSpace(pivot),row.hub.CFrame:ToObjectSpace(pivot)
	j:SetAttribute("Radius",row.r)
	j.Parent=root
end

local function rig(unit,model,basis)
	if basis then unit:PivotTo(basis:ToObjectSpace(unit:GetPivot())) end
	local ports,trucks={},{}
	local floor,tread=math.huge,0
	local id=model:GetAttribute("StockId")
	if bundled[id] and model:GetAttribute("RailDrive") then require(game.ServerScriptService.RailWheelsets)(unit) end
	local objects=unit:GetDescendants()
	for _,o in objects do
		if id=="rail-stock-026" and o:IsA("Decal") and o.Texture:match("5764369133$") then
			-- Use the matching landscape print from this car for the unavailable one.
			o.Texture="rbxassetid://3595850240"
		elseif id=="rail-stock-029" and o:IsA("Decal") and o.Texture:match("416350030$") then
			-- The ridges overlay is archived. Retain the finished wood panel.
			o:Destroy()
		elseif id=="stock-004" and o:IsA("ParticleEmitter") and o.Texture:match("5681013209$") then
			o.Texture="rbxasset://textures/particles/smoke_main.dds"
			-- A capped stove pipe has two side vents. Let smoke rise after clearing them.
			o.LockedToPart=false
			o.Acceleration=Vector3.new(0,9,0)
			o.VelocityInheritance=.4
			o.Speed=NumberRange.new(2.2,3.2)
			o.Drag=1.55
			o.Lifetime=NumberRange.new(.85,1.45)
			o.Color=ColorSequence.new(Color3.fromRGB(152,153,147),Color3.fromRGB(197,198,197))
			o.Size=NumberSequence.new(.36,2.7)
			o.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.75),NumberSequenceKeypoint.new(.28,.84),NumberSequenceKeypoint.new(1,1)})
		elseif o:IsA("BasePart") then
			if o.Name=="Connect" and o:GetAttribute("StockCoupler") then table.insert(ports,o) end
			if o:IsA("Part") and o.CanCollide and o.Shape==Enum.PartType.Cylinder and o.Size.Y>2
				and o.Size.X>.3 and math.abs(o.CFrame.RightVector.Z)>.95 then
				floor=math.min(floor,o.Position.Y-o.Size.Y*.5)
				tread=math.max(tread,o.Size.Y*.5)
			end
		elseif o:IsA("Model") and (o.Name=="Truck" or (basis and (o.Name=="Trucc" or o.Name=="Truck ")) or (o.Name=="Model" and o.Parent:GetAttribute("StockWeldRecipe"))) then
			table.insert(trucks,o)
		end
	end
	assert(#ports==2 and floor<math.huge,unit.Name.." has no rail datum")
	local a,b=ports[1],ports[2]
	if a.Position.X>b.Position.X then a,b=b,a end
	local center=(a.Position+b.Position)*.5
	local rows,spinning={},{}
	if wheelStock[id] or bundled[id] then rows,spinning=wheelsets(objects,center,floor) end
	local mid=if basis and #rows>0 then level(unit,rows) else nil
	if mid then
		center=Vector3.new((a.Position.X+b.Position.X)*.5,mid.Y,mid.Z)
		floor=mid.Y-tread
	end
	-- Use the rolling surface, excluding the flange. Some Valley View
	-- contact cylinders are smaller than their partners on the same car.
	for _,row in rows do
		local q=row.hub.Position
		local shift=Vector3.new(0,floor+tread-q.Y,center.Z-q.Z)
		if shift.Magnitude<.35 then
			for _,p in row.parts do p.Position+=shift end
			row.r=tread
		end
		row.x=row.hub.Position.X
	end
	local half=(b.Position.X-a.Position.X)*.5
	if basis then
		for i,p in {a,b} do
			p.CFrame=CFrame.lookAlong(Vector3.new(p.Position.X,floor+34.5*6.4/56,center.Z),Vector3.xAxis*(if i==1 then 1 else -1))
			p.Attachment.Position=Vector3.new(0,0,.525)
		end
	end
	local body=rootFor(unit,"RailBody",center.X,floor,center.Z)
	-- The passenger mix uses the same datum as the rendered car, not a
	-- bounding box including open doors, couplers, riders or the next car.
	if model:GetAttribute("RailDrive") then
		local open=unit:GetAttribute("OpenAir")
		if open==nil then
			open=unit.Name:find("Open Air",1,true)~=nil or unit.Name:find("Cinder Catcher",1,true)~=nil
		end
		body:SetAttribute("OpenAir",open)
		body:SetAttribute("CoachHalfLength",half)
		local id=tonumber((model:GetAttribute("StockId") or ""):match("stock%-(%d+)$"))
		if passengerIds[id] and not unit.Name:find("Baggage",1,true) then
			body:SetAttribute("CoachPA",true)
			installSpeakers(body,half,open)
		end
	end
	local car={unit=unit,model=model,back=a,front=b,half=half,frames={},center=center.X,body=body}
	byUnit[unit]=car
	local bases,roots={},{}
	local span=if a:FindFirstChild("WheelTruck") and b:FindFirstChild("WheelTruck") then math.abs(centerX(b)-centerX(a))*.5 else half*.70
	if #trucks==2 then
		for _,truck in trucks do
			local pivot=centerX(truck)
			local front=pivot>center.X
			local middle,base=wheelbase(rows,front,truck)
			local x=middle or pivot
			local root=rootFor(unit,if front then "RailFront" else "RailRear",x,floor,center.Z)
			bases[truck],roots[front]=root,root
			table.insert(car.frames,{root=root,offset=x-center.X,span=base or truck:GetAttribute("RailHalfSpan") or 3.8})
		end
		span=math.abs(car.frames[1].offset-car.frames[2].offset)*.5
	end
	table.insert(car.frames,{root=body,offset=0,span=span})
	if #rows>0 then
		body:SetAttribute("WheelsetCount",#rows)
		for _,row in rows do axleMotor(row,roots[row.front] or body) end
	end
	for _,o in objects do
		if not o:IsA("BasePart") then continue end
		local row=spinning[o]
		local parent=o.Parent
		while parent~=unit and not bases[parent] do parent=parent.Parent end
		local root=bases[parent] or body
		if row then
			root=row.hub
		elseif #rows>0 and o.Name=="Collider" and o.Parent.Name=="Axle" then
			root=roots[o.Position.X>center.X] or root
		end
		if root~=o then
			local w=Instance.new("WeldConstraint")
			w.Part0,w.Part1=root,o
			w.Parent=o
		end
		o.Anchored=false
		if o.Position.Y<floor+2.8 and o.Name~="Connect" then o.CanCollide=false end
	end
	car.mass=stockMass(unit)
	unit.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	unit:AddTag("RailCoach")
	for _,p in ports do
		p:SetAttribute("GuidedCoach",true)
		p:SetAttribute("RailSpeed",0)
		p.RopeConstraint.Attachment1=p.Attachment
		watchLink(p,car)
	end
	unit.Destroying:Connect(function()
		byUnit[unit]=nil
		changed(car)
		for _,p in ports do
			local other=cut[p]
			if other and cut[other]==p then cut[other]=nil end
			ends[p],cut[p]=nil,nil
		end
	end)
	return car
end

-- Follow the actual links, including cars from other spawns. Freight can
-- carry a connection through the train but never receives a PA speaker.
function Cars.passengerChain(unit)
	local first=byUnit[unit]
	local result={}
	if not first or not first.body:GetAttribute("CoachPA") then return result end
	local seen={}
	local stack={first}
	while #stack>0 do
		local car=table.remove(stack)
		if seen[car] or not car.unit:IsDescendantOf(workspace) then continue end
		seen[car]=true
		if car.body:GetAttribute("CoachPA") then result[car.unit]=true end
		for _,port in {car.front,car.back} do
			local other=mate(port)
			local neighbor=ends[other]
			if neighbor and not neighbor.isEngine and not seen[neighbor] and mate(other)==port then table.insert(stack,neighbor) end
		end
	end
	return result
end
local function setSpeed(car,speed)
	if car.speed==speed then return end
	car.speed=speed
	car.back:SetAttribute("RailSpeed",speed)
	car.front:SetAttribute("RailSpeed",speed)
	car.body:SetAttribute("RailSpeed",speed)
end
function Cars.assemble(model)
	local cars={}
	local basis
	if model:GetAttribute("FleetRig") then
		-- Paradise sidings are rotated. Project the whole set into one longitudinal basis.
		local ports={}
		for _,o in model:GetDescendants() do
			if o:IsA("BasePart") and o:GetAttribute("StockCoupler") then table.insert(ports,o.Position) end
		end
		table.sort(ports,function(a,b) return a.X<b.X end)
		local x=((ports[#ports]-ports[1])*Vector3.new(1,0,1)).Unit
		basis=CFrame.fromMatrix(ports[1],x,Vector3.yAxis)
	end
	for _,unit in model:GetChildren() do
		if unit:IsA("Model") then table.insert(cars,rig(unit,model,basis)) end
	end
	table.sort(cars,function(a,b) return a.center<b.center end)
	local x=cars[1].center
	for i,car in cars do
		if i>1 then
			local previous=cars[i-1]
			x+=previous.half+gap+car.half
			link(previous.front,car.back)
		end
		car.start=x
	end
	-- Keep both ends inside the original reserved berth.
	local adjust=(cars[#cars].center-x)*.5
	-- Resolve the whole berth before registration so a bad template fails atomically.
	for _,car in cars do
		for _,g in car.frames do
			local pos=Vector3.new(car.start+adjust+g.offset,g.root.Position.Y,g.root.Position.Z)
			local cf=assert(Track.snap(if basis then basis*pos else pos,if basis then basis.RightVector else Vector3.xAxis),model.Name.." missing berth")
			g.start=CFrame.fromMatrix(cf.Position,cf.LookVector,cf.UpVector,cf.RightVector)
		end
	end
	model:GetPropertyChangedSignal("Parent"):Once(function()
		if model.Parent~=workspace then return end
		for _,car in cars do
			for _,g in car.frames do Cars.position(g,g.start,true) end
			setSpeed(car,0)
		end
	end)
end
local function outward(p)
	return p.CFrame.ZVector*math.sign(p.Attachment.Position.Z)
end
-- Rebuild only after a link changes. Each train has one route owner, including
-- pushers coupled through a string of cars and engines facing the other way.
rebuild=function(previous,preferred)
	local pending={}
	if previous then
		for _,d in previous.engines do
			if not d.removed and d.model.Parent==workspace then pending[d]=true end
		end
		for car in previous.used do
			if car.group==previous then car.group=nil end
		end
	end
	if preferred then pending[preferred]=true end
	while next(pending) do
		local lead=preferred or next(pending)
		preferred=nil
		local group={revision={},lead=lead,engines={},edges={},order={},used={},cars=0,mass=0,engineMass=0}
		local function include(car,sign,offset)
			group.used[car]=true
			car.group=group
			if car.isEngine then
				local d=car
				pending[d]=nil
				d.sign,d.offset=sign,offset
				d.group=group
				group.engineMass+=car.mass
				table.insert(group.engines,d)
			else
				group.cars+=1
				group.mass+=car.mass
				table.insert(group.order,{car=car,sign=sign,offset=offset})
			end
		end
		include(lead,1,0)
		for _,dir in {-1,1} do
			local p=if dir==1 then lead.front else lead.back
			local offset=if dir==1 then lead.nose else lead.rear
			while true do
				local entry=mate(p)
				local car=ends[entry]
				if not car or group.used[car] or mate(entry)~=p then break end
				local back=entry==car.back
				local near=car.half or (if back then car.rear else car.nose)
				include(car,if back then dir else -dir,dir*(offset+gap+near))
				offset+=gap+(if car.isEngine then car.nose+car.rear else 2*car.half)
				p=if back then car.front else car.back
			end
			group.edges[dir]={port=p,length=offset}
		end
		local ready=0
		for _,d in group.engines do
			if d.ready and d.ready() then ready+=1 end
		end
		for _,d in group.engines do
			if d.status then d.status(ready) end
		end
		if previous and lead~=previous.lead then
			lead:takeRoute()
			-- A cut portion has lost its controlling cab. Hold it where it
			-- parted until a new engineer releases the brakes.
			if not group.used[previous.lead] then
				Cars.halt(group.order)
				for _,d in group.engines do
					d:halt()
					if d.reset then d.reset() end
				end
			end
		end
	end
	if previous then
		for car in previous.used do
			if not car.group and not car.isEngine and car.unit.Parent then
				setSpeed(car,0)
				for _,g in car.frames do
					g.root.AssemblyLinearVelocity=Vector3.zero
					hold(g)
				end
			end
		end
	end
end

local function freeChain(p,used)
	local seen={}
	while p do
		local car=ends[p]
		if not car or seen[car] or used[car] then return false end
		if car.isEngine and car.speed~=0 then return false end
		seen[car]=true
		p=mate(if p==car.back then car.front else car.back)
	end
	return true
end

-- Anchored vehicles never generate a physical touch against each other.
-- Walk both ends of the actual link chain, including cars cut from another set.
function Cars.train(drive,model,front,back,noseLength,rearLength)
	drive.model,drive.isEngine,drive.mass=model,true,stockMass(model)
	drive.front,drive.back,drive.nose,drive.rear=front,back,noseLength,rearLength
	for _,p in {front,back} do
		p:SetAttribute("GuidedEngine",true)
		p.RopeConstraint.Attachment1=p.Attachment
		watchLink(p,drive)
	end
	rebuild(nil,drive)
	function drive:claim()
		if self.group.lead~=self and self.group.lead.speed==0 then rebuild(self.group,self) end
	end
	model.Destroying:Connect(function()
		for _,p in {front,back} do
			ends[p]=nil
			if cut[p] then cut[cut[p]],cut[p]=nil,nil end
		end
		drive.removed=true
		local group=drive.group
		if not group then return end
		local lead=group.lead
		rebuild(group,if lead~=drive and lead.model.Parent==workspace then lead else nil)
	end)
	local function resetCut(p)
		local old=cut[p]
		if old and (not old.Parent or (old.Position-p.Position).Magnitude>2.05) then
			cut[p],cut[old]=nil,nil
		end
	end
	local function seek(edge,used,travel,speed)
		local p=edge.port
		if mate(p) then return end
		local axis=outward(p)
		for q,car in ends do
			if used[car] or not q:IsDescendantOf(workspace) or mate(q) then continue end
			local delta=q.Position-p.Position
			if delta.Magnitude>travel+2.6 then continue end
			local along=axis:Dot(delta)
			-- Clamp the approach to the actual contact plane. Never drag a car
			-- into alignment from an adjacent track or latch through its back.
			if along<0 or along>gap+math.max(.012,travel) then continue end
			local sideways=(delta-axis*along).Magnitude
			if sideways>2.25 then continue end
			if sideways>1.5 or axis:Dot(outward(q))>-.92 then return "blocked" end
			-- A bare pilot still stops the approach, from either direction.
			if p:GetAttribute("KnuckleStowed") or q:GetAttribute("KnuckleStowed") then return "blocked" end
			if cut[p]==q or not freeChain(q,used) then return "blocked" end
			if along<=gap+.012 then
				link(p,q)
				game.ReplicatedStorage.CouplerAudio:FireAllClients(p,q,math.abs(speed),false)
				return "linked"
			end
			return "approach",along-gap
		end
	end
	return function(speed,travel)
		local edges=drive.group.edges
		-- A cut can clear on the trailing end while running away from it.
		resetCut(edges[-1].port)
		resetCut(edges[1].port)
		if speed~=0 then
			local state,limit=seek(edges[math.sign(speed)],drive.group.used,math.abs(travel),speed)
			if state=="linked" then rebuild(drive.group,drive) edges=drive.group.edges
			elseif state=="blocked" then travel=0
			elseif limit then travel=math.sign(speed)*limit end
		end
		return drive.group.order,edges[-1].length,edges[1].length,travel
	end
end
function Cars.place(order,distance,speed,pose)
	for _,entry in order do
		local car,sign=entry.car,entry.sign
		local at=distance+entry.offset
		setSpeed(car,speed*sign)
		for _,g in car.frames do
			local cf=pose(at+sign*g.offset,g.span)
			if sign<0 then cf=cf*CFrame.Angles(0,math.pi,0) end
			Cars.position(g,cf,speed==0)
			if g.root~=car.body then g.root.AssemblyLinearVelocity=cf.RightVector*(speed*sign) end
		end
	end
end
function Cars.halt(order)
	for _,entry in order do
		setSpeed(entry.car,0)
		for _,g in entry.car.frames do
			g.root.AssemblyLinearVelocity=Vector3.zero
			hold(g)
		end
	end
end
return Cars
