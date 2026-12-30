-- Conversion is confined to the detached spawn copy. The public board and V1 stock stay intact.
local profiles=require(script.Parent.RailProfiles)
local Fleet={}
local storage=game.ServerStorage
local stock=storage.RailroadStock
local native={["stock-083"]="stock-103"}
for _,template in stock:GetChildren() do
	local id=template:GetAttribute("StockId")
	if id and template:GetAttribute("RailCoachSet") then native[id:gsub("^rail%-","")]=id end
end
function Fleet.resolve(template,guided)
	local id=template:GetAttribute("StockId")
	if not guided then
		if id=="stock-765" then return nil end
		return template
	end
	if template:GetAttribute("RailDrive") then return template end
	if native[id] then
		for _,entry in stock:GetChildren() do
			if entry:GetAttribute("StockId")==native[id] and entry:GetAttribute("RailDrive") then return entry end
		end
		return nil
	end
	return template,true
end

-- Follow the original line through the guides between the bell and cab.
-- Each eye can have separate, slightly offset attachments for its two ropes.
local function keepBellRopes(ropes)
	local keep={}
	local function follow(rope)
		if keep[rope] then return end
		keep[rope]=true
		rope.Name="BellRope"
		for _,eye in {rope.Attachment0,rope.Attachment1} do
			for _,other in ropes do
				if keep[other] then continue end
				for _,a in {other.Attachment0,other.Attachment1} do
					if a.Parent==eye.Parent and (a.Position-eye.Position).Magnitude<.15 then
						follow(other)
						break
					end
				end
			end
		end
	end
	for _,rope in ropes do
		for _,a in {rope.Attachment0,rope.Attachment1} do
			if a.Name=="Bell Attach" or a:FindFirstAncestor("AnimatedBell Kit (Manual)") then follow(rope) end
		end
	end
	for _,rope in ropes do
		if not keep[rope] then rope:Destroy() end
	end
end

local function strip(model,keepGear,valves)
	local ropes={}
	for _,o in model:GetDescendants() do
		if o:IsA("BaseScript") then
			o.Enabled=false
		elseif keepGear and (o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint") or o:IsA("PrismaticConstraint")
			or (valves and (o:IsA("BallSocketConstraint") or o:IsA("RodConstraint")))) then
			-- RailRig reads the crank pins and guides before removing these on the detached copy.
			continue
		elseif o:IsA("RopeConstraint") and o.Parent.Name=="Connect" then
			-- Lady has a second, unconnected RopeConstraint under each
			-- coupler. Replication can put that copy first on a client.
			if valves and not o.Attachment0 and not o.Attachment1 then o:Destroy() end
			continue
		elseif keepGear and o:IsA("RopeConstraint") and o.Attachment0 and o.Attachment1 then
			table.insert(ropes,o)
		elseif o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("NoCollisionConstraint") or o:IsA("Constraint") then
			o:Destroy()
		elseif o.Name=="VehicleSeat2 Configuration" then
			o:SetAttribute("MotorVariant",nil)
		elseif o:IsA("Sound") and o:HasTag("RailRolling") then
			o:RemoveTag("RailRolling")
		end
	end
	keepBellRopes(ropes)
end

local function signal(seat,model)
	local whistle=seat.Parent:FindFirstChild("Whistle")
	local call=whistle and whistle:FindFirstChild("Sound")
	local bell=seat:FindFirstChild("BellSound")
	local ring=bell and bell.Value or seat:FindFirstChild("Bell1")
	if ring and ring.SoundId=="" then ring=nil end
	local stack
	for _,o in model:GetDescendants() do
		if o:IsA("Sound") and o.SoundId~="" then
			if o.Name=="BellLoop" and (not ring or o.Parent.Name=="BL" and o.Parent.Parent.Name=="Top") then ring=o end
		elseif o:IsA("BasePart") and (o.Name=="Idle_Smoke" or o.Name=="Chimney SteamFX"
			or o.Name=="steamemittor" or o.Name=="SmokeEmmiter" or o.Name=="SteamFX") then stack=o end
	end
	local proxy=seat.Parent.GOING
	local function port(key,sound)
		if not sound or sound.SoundId=="" then return end
		local parent=sound.Parent
		local point=if parent:IsA("Attachment") then parent.WorldPosition else parent.Position
		seat:SetAttribute(key.."Port",proxy.CFrame:PointToObjectSpace(point))
		seat:SetAttribute(key.."Asset",sound.SoundId)
		seat:SetAttribute(key.."Speed",sound.PlaybackSpeed)
	end
	port("Whistle",if call and call.SoundId~="" then call else seat:FindFirstChild("Horn1"))
	port("Bell",ring or seat:FindFirstChild("Bell1"))
	seat:SetAttribute("StackOffset",if stack then proxy.CFrame:PointToObjectSpace(stack.Position) else Vector3.new(0,9,-9))
end

-- Strasburg Thomas carries the removable pilot casting on a pin beside
-- the rear drawgear. Preserve the spare's exact pose on the rigid chassis.
local function removablePilot(model,proxy)
	local coupling=model:FindFirstChild("Coupling",true)
	local box=coupling["Switch Box"]
	local body=coupling.Parent
	local front
	for _,p in body:GetChildren() do
		if p.Name=="Connect" and p.StaticCasting.Value:IsDescendantOf(box.R) then front=p end
	end
	local spare=body:FindFirstChild("untitled 2")
	assert(front and spare and spare.MeshId=="rbxassetid://8185152062","Missing pilot or spare knuckle")
	local rack=Instance.new("Attachment")
	rack.Name="KnuckleRack"
	rack.CFrame=proxy.CFrame:ToObjectSpace(spare.CFrame)
	rack:SetAttribute("Length",spare.Size.Z)
	rack.Parent=proxy
	spare:Destroy()
	local ref=Instance.new("ObjectValue")
	ref.Name,ref.Value,ref.Parent="KnuckleRack",rack,front

	-- The old switch swaps the linkage and the cover. Its scripts are
	-- disabled on this copy, and StockControls hides the static casting.
	local linkage
	for _,part in box.R:GetChildren() do
		if part:GetAttribute("RailMeshParts") then linkage=part end
	end
	box.Button.ClickDetector:Destroy()
	local function prompt(parent,action)
		local p=Instance.new("ProximityPrompt")
		p.ObjectText="Front knuckle"
		p.ActionText=action
		p.MaxActivationDistance=9
		p.HoldDuration=.45
		p.RequiresLineOfSight=false
		p.Parent=parent
		return p
	end
	local pilot=prompt(front.Attachment,"Stow at rear")
	local rear=prompt(rack,"Refit at front")
	local rope=front.RopeConstraint
	local function available()
		return not model:GetAttribute("RailMoving") and
			(not rope.Attachment1 or rope.Attachment1==front.Attachment)
	end
	local function refresh()
		local stowed=front:GetAttribute("KnuckleStowed")
		pilot.Enabled=available()
		pilot.ActionText=if stowed then "Refit at front" else "Stow at rear"
		rear.Enabled=pilot.Enabled and stowed
	end
	local function setStowed(stowed)
		front:SetAttribute("KnuckleStowed",stowed)
		linkage.Transparency=if stowed then 1 else 0
		for _,part in box.N:GetChildren() do
			if part:IsA("BasePart") then
				part.Transparency=if stowed then 0 else 1
				part.CanCollide,part.CanQuery=stowed,stowed
			end
		end
		refresh()
	end
	local function interact(player,p)
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not p.Enabled or not available() or not model:IsDescendantOf(workspace) then return end
		if (root.Position-p.Parent.WorldPosition).Magnitude>p.MaxActivationDistance+1 then return end
		setStowed(p==pilot and not front:GetAttribute("KnuckleStowed"))
	end
	pilot.Triggered:Connect(function(player) interact(player,pilot) end)
	rear.Triggered:Connect(function(player) interact(player,rear) end)
	model:GetAttributeChangedSignal("RailMoving"):Connect(refresh)
	rope:GetPropertyChangedSignal("Attachment1"):Connect(refresh)
	setStowed(false)
end

-- The J's imported yoke was hinged to both the bell crank and the
-- upper end of the gear connecting rod. Those three pins made a rigid
-- triangle with the frame. In Baker gear the crank and connecting rod
-- share a pin, and a radius bar supports the connecting rod at midspan.
local function baker(model)
	for _,side in {"L","R"} do
		local yoke=model:FindFirstChild("Reverse Yoke "..side,true)
		local crank,rod
		for _,joint in model:GetDescendants() do
			if joint:IsA("HingeConstraint") and joint.Attachment0 and joint.Attachment1
				and joint.Attachment0.Parent.Parent==yoke then
				local name=joint.Attachment1.Parent.Parent.Name
				if name=="Bell Crank" then crank=joint end
				if name=="Eccentric Gear Rod" then rod=joint end
			end
		end
		assert(crank and rod,"J reversing gear incomplete")
		local tip=rod.Attachment1
		local pivot=rod.Attachment0
		local foot
		for _,p in tip.Parent.Parent:GetDescendants() do
			if p:IsA("Attachment") and p.WorldPosition.Y<tip.WorldPosition.Y-2 then foot=p end
		end
		assert(foot,"J missing eccentric pin")
		-- At mid gear the radius and bell crank centers coincide in
		-- side view. The two bars straddle the connecting rod.
		local center=crank.Attachment0.WorldPosition
		local high=Vector3.new(center.X,center.Y,pivot.WorldPosition.Z)
		pivot.WorldPosition=high
		local half=(foot.WorldPosition-tip.WorldPosition)*.5
		local low=high+half
		local function pin(p,point)
			local at=Instance.new("Attachment")
			at.Position=p.CFrame:PointToObjectSpace(point)
			at.Axis=p.CFrame:VectorToObjectSpace(Vector3.zAxis)
			at.Parent=p
			return at
		end
		-- Match the two end faces through the existing cross pin.
		local toCrank=tip.WorldPosition
		crank.Attachment0=pin(tip.Parent,Vector3.new(toCrank.X,toCrank.Y,crank.Attachment1.WorldPosition.Z))
		local assembly=Instance.new("Model")
		assembly.Name="Radius Bar"
		assembly.Parent=yoke.Parent
		local middle=high:Lerp(low,.5)
		local angle=math.atan2(high.Y-low.Y,high.X-low.X)
		local ref
		for _,sign in {-1,1} do
			local bar=Instance.new("Part")
			bar.Name="Radius Bar"
			bar.Size=Vector3.new((high-low).Magnitude+.13,.16,.075)
			bar.CFrame=CFrame.new(middle+Vector3.zAxis*(sign*.22))*CFrame.Angles(0,0,angle)
			bar.Material=Enum.Material.Metal
			bar.Color=Color3.fromRGB(76,73,65)
			bar.CanCollide,bar.CanQuery,bar.CanTouch=false,false,false
			bar.Anchored,bar.Massless=true,true
			bar.Parent=assembly
			ref=bar
		end
		local bearing=foot.Parent:Clone()
		bearing:ClearAllChildren()
		bearing.Name="Radius Pin"
		bearing.Position=low
		bearing.Size=Vector3.new(.62,.29,.29)
		bearing.CanCollide,bearing.CanQuery,bearing.CanTouch=false,false,false
		bearing.Anchored,bearing.Massless=true,true
		bearing.Parent=assembly
		rod.Attachment1=pin(ref,high)
		local link=Instance.new("HingeConstraint")
		link.Attachment0,link.Attachment1=pin(bearing,low),pin(tip.Parent,tip.WorldPosition+half)
		link.Parent=bearing
		-- Extend the crosshead wrist pin to the union link's plane.
		-- The valve-end and crosshead-end caps must sit on the same line.
		local wrist,other
		for _,joint in model:GetDescendants() do
			if not joint:IsA("HingeConstraint") or not joint.Attachment0 or not joint.Attachment1 then continue end
			local g=joint.Attachment1.Parent.Parent
			if g.Name~="Union Link" or g.Parent.Name~=side then continue end
			local at=joint.Attachment0
			if at.Parent.Parent.Name=="Valve Rod" then other=at else wrist=at end
		end
		local pin=wrist.Parent
		local pos=wrist.WorldPosition
		local depth=other.WorldPosition.Z-pos.Z
		pin.Size+=Vector3.xAxis*math.abs(depth)
		pin.Position+=Vector3.zAxis*(depth*.5)
		wrist.WorldPosition=pos+Vector3.zAxis*depth
	end
end

-- The Porter has a rocker between its Stephenson links and valve stems.
-- Set both pairs off the same quartered driver, with mirrored lead and
-- return on each side. Keep the modeled throw and the individual discs.
local function stephenson(model)
	local axle=model:FindFirstChild("Driving Wheel w/ Eccentric Wheels",true)
	local center
	for _,p in axle:GetChildren() do
		if p:IsA("UnionOperation") and p.Size.X>4 then center=p.Position break end
	end
	assert(center,"Missing Porter shaft")
	local count=0
	for _,p in axle:GetChildren() do
		if not p:IsA("UnionOperation") or p.Size.X>.2 then continue end
		local offset=p.Position-center
		local crank=if offset.Z<0 then 0 else -math.pi*.5
		local advance=math.rad(20)
		local phase=crank+(if math.abs(offset.Z)<1 then 1 else -1)*(math.pi*.5-advance)
		local turn=phase-math.atan2(offset.Y,offset.X)
		p.CFrame=CFrame.new(center)*CFrame.Angles(0,0,turn)*(p.CFrame-center)
		count+=1
	end
	assert(count==4,"Missing Porter eccentrics")
end

-- E-10-a. All three wheel meshes have 1.75 stud throws. The original
-- rear pin markers were .05 short. Seat their actual bearing pieces on
-- the mesh centers and preserve the axle spacing and the rigid rod.
local function mogul(model)
	local rods={}
	for _,joint in model:GetDescendants() do
		if not joint:IsA("HingeConstraint") or not joint.Enabled then continue end
		local pin,box=joint.Attachment0,joint.Attachment1
		if not pin or not box or box.Parent.Parent.Name~="main pain" then continue end
		local wheel=pin.Parent.Parent
		if not wheel:GetAttribute("PoweredGroup") then continue end
		local center=wheel.Wheel.Position
		local r=pin.WorldPosition-center
		local throw=if r.Y>1 then Vector3.yAxis*1.75 else Vector3.xAxis*1.75
		pin.Parent.Position+=throw-Vector3.new(r.X,r.Y,0)
		local rod=box.Parent.Parent
		local row=rods[rod] or {}
		local target=center+Vector3.xAxis*1.75
		table.insert(row,{part=box.Parent,x=target.X,y=target.Y})
		rods[rod]=row
	end
	for rod,row in rods do
		assert(#row==3,"E-10-a crank count")
		table.sort(row,function(a,b) return a.x<b.x end)
		local middle=row[2]
		local d=middle.part.Position
		rod:PivotTo(rod:GetPivot()+Vector3.new(middle.x-d.X,middle.y-d.Y,0))
		for _,p in row do p.part.Position=Vector3.new(p.x,p.y,p.part.Position.Z) end
	end
end

-- The J's imported roller caps were spaced independently of the wheel
-- centers. Register each group of small bearing pieces to its own pin in
-- the rod's stored (bottom center) pose. Keep the machined rods rigid.
local function rollerCaps(model)
	for _,joint in model:GetDescendants() do
		if not joint:IsA("HingeConstraint") or not joint.Enabled then continue end
		local crank,cap=joint.Attachment0,joint.Attachment1
		if not crank or not cap or cap.Parent.Name~="Roller Bearings Cap" then continue end
		local wheel=crank.Parent.Parent
		if not wheel:GetAttribute("PoweredGroup") then continue end
		local axle=wheel.Wheel.Position
		local center=crank.WorldPosition
		local dx,dy=center.X-axle.X,center.Y-axle.Y
		local x,y=axle.X,axle.Y-math.sqrt(dx*dx+dy*dy)
		for _,part in wheel:GetChildren() do
			if part:IsA("BasePart") and part.Name:find("Roller",1,true)
				and math.abs(part.Position.Z-center.Z)<1 then
				part.Position=Vector3.new(center.X,center.Y,part.Position.Z)
			end
		end
		for _,part in cap.Parent.Parent:GetChildren() do
			if part:IsA("BasePart") and math.abs(part.Position.X-x)<.35 and math.abs(part.Position.Y-y)<.1
				and part.Size.Magnitude<4 then
				part.Position=Vector3.new(x,y,part.Position.Z)
			end
		end
		cap.WorldPosition=Vector3.new(x,y,center.Z)
	end
end

-- Forward view through each cab window. In the detached source, +X
-- points toward the pilot. X and height are relative to the seat, Z
-- is measured out from the track centerline. Pitch is in radians.
local cabViews={
	M={0.96,3.89,4.85,-0.095},
	["E-10-a"]={1.15,4.12,5.02,-0.092},
	Dummy={1.68,4.36,3.53,-0.04},
	D16sb={1.08,3.84,5.19,-0.092},
	Lady={1.31,4.21,2.37,-0.065},
	J={1.91,3.21,6.045,-0.04},
	K4s={1.07,3.93,5.08,-0.092},
	Atlantic={1.37,3.38,5.5,-0.065},
	["GE 44-ton"]={0.65,3.69,4.68,-0.095},
	A5s={1.09,4.12,4.95,-0.07},
	Percy={1.32,3.84,3.96,-0.04},
	A4b={1.19,3.61,4.68,-0.07},
	["O-9-a"]={1.13,4.11,4.95,-0.092},
	SW8={0.76,3.8,4.96,-0.094},
	Porter={1.16,4.76,3.52,-0.027},
}
-- Some engines were built with vehicle seats as sound or speed probes.
-- Leave their descendants in place, but keep the active crew positions
-- from competing with a second seat on the same cushion.
local probes={GOING=true,Sounds=true,["Truck Sounds"]=true,Chuffing=true,Clanking=true}
local function cabSupport(chair,depth,color)
	local block=Instance.new("Part")
	block.Name="SeatBox"
	block.Size=Vector3.new(chair.Size.X-.12,depth,chair.Size.Z-.12)
	block.CFrame=chair.CFrame*CFrame.new(0,-(chair.Size.Y+depth)*.5,0)
	block.Material,block.Color=Enum.Material.Wood,color
	block.TopSurface,block.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
	block.Anchored,block.Massless=true,true
	block.CanTouch,block.CanCollide,block.CanQuery=false,false,false
	block.Parent=chair.Parent
end

local function crewMount(seat,crew,spec,block)
	local kind=spec.family
	if kind=="Atlantic" then
		-- The driver's eyes were above the top of the window. Keep
		-- the bottom on the original wooden plinth and thin the cushion.
		local size=seat.Size
		seat.Size=Vector3.new(size.X+.3,.28,size.Z)
		seat.CFrame+=Vector3.new(0,(.28-size.Y)*.5,-.35)
		crew.CFrame=seat.CFrame+Vector3.zAxis*(2*(seat.Parent.GOING.Position.Z-seat.Position.Z))
	end
	crew.Size=seat.Size
	if kind=="Atlantic" then
		cabSupport(crew,if spec.class=="E2" then 1.57 else 1.51,Color3.fromRGB(215,207,198))
	elseif kind=="K4s" then
		-- The existing seat bottom clears the raised floor by .40 stud.
		local stain=Color3.fromRGB(86,57,43)
		cabSupport(seat,.41,stain)
		cabSupport(crew,.41,stain)
	end
	if block then
		-- Keep the lower face on its bench, bring the top up to the
		-- sitting plane and leave one functional seat at this position.
		local bottom=block.Position.Y-block.Size.Y*.5
		local height=crew.Position.Y+crew.Size.Y*.5-bottom
		block.Size=Vector3.new(block.Size.X,height,block.Size.Z)
		block.CFrame=crew.CFrame+Vector3.yAxis*(crew.Size.Y-height)*.5
	elseif kind~="J" then
		-- The J already has a separate built-in cushion on each side.
		crew.Material,crew.Color,crew.Transparency=seat.Material,seat.Color,seat.Transparency
	end
end

local function fitCab(seat,spec,block)
	local z=seat.Parent.GOING.Position.Z
	local crew=seat.Parent:FindFirstChild("FiremanSeat")
	if spec.family=="A4b" then
		-- Angle the engineer toward the controls inside the narrow sill.
		seat.CFrame=(seat.CFrame+Vector3.new(0,.19,-.2))*CFrame.Angles(0,math.rad(18),0)
	elseif spec.family=="E-10-a" and seat.Position.Z-z>4.65 then
		-- On some liveries the seat reaches through the side sheet.
		seat.CFrame+=Vector3.zAxis*(z+4.65-seat.Position.Z)
		if crew then crew.CFrame+=Vector3.zAxis*(z-4.65-crew.Position.Z) end
	end
	if crew then crewMount(seat,crew,spec,block) end
	local v=cabViews[spec.family]
	if not v then return end
	local function eye(chair,side)
		local center=chair.Position
		local pt=Vector3.new(center.X+v[1],center.Y+v[2],z+v[3]*side)
		local forward=chair.CFrame:VectorToObjectSpace(Vector3.xAxis)
		chair:SetAttribute("CabEye",chair.CFrame:PointToObjectSpace(pt))
		chair:SetAttribute("CabYaw",math.atan2(-forward.X,-forward.Z))
		chair:SetAttribute("CabPitch",v[4])
	end
	eye(seat,1)
	if crew then eye(crew,-1) end
end

-- A few storage names do not match their spawner plates. Keep the
-- original model names for identity, including on Legacy Physics.
local plates={
	["stock-027"]='PRR 1223 "Hello Dolly"',
	["stock-059"]="RDG 1187",
	["stock-073"]="CN 7312",
}

function Fleet.prepare(model)
	local id=model:GetAttribute("StockId")
	local seat=model:FindFirstChild("Drive",true)
	model:SetAttribute("RailDrive",true)
	model:SetAttribute("FleetRig",true)
	if not seat then
		model:SetAttribute("RailCoachSet",true)
		strip(model)
		return
	end
	local spec=assert(profiles[id],"Missing Rail profile "..id)
	assert(seat:FindFirstChild("Controller") and seat.Parent:FindFirstChild("GOING"),"Missing controls "..id)
	model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	model:SetAttribute("EngineerV2",true)
	model:SetAttribute("RailFamily",spec.family)
	if spec.weight then
		model:SetAttribute("RailCalibration",spec.family)
		model:SetAttribute("EngineWeightLb",spec.weight)
		model:SetAttribute("AdhesiveWeightLb",spec.drivers)
		model:SetAttribute("RailHorsepower",spec.railHP)
		model:SetAttribute("PrototypeClass",spec.class or spec.family)
		if spec.hp then
			seat:SetAttribute("FuelCapacityGal",spec.tankGal)
			seat:SetAttribute("FuelGallons",spec.tankGal)
			seat:SetAttribute("FuelGPH",0)
			seat:SetAttribute("ContinuousPull",spec.continuous)
			seat:SetAttribute("BrakeSchedule",spec.brakeSchedule)
			seat:SetAttribute("MotorLoadPct",0)
			seat:SetAttribute(if spec.transitionUp then "SeriesParallel" else "ReducedField",false)
		end
		if spec.gallons then
			seat:SetAttribute("WaterCapacityGal",spec.gallons)
			seat:SetAttribute("CoalCapacityLb",spec.coal)
			if spec.tank then seat:SetAttribute("TankEngine",true) end
		end
		if spec.replica then
			model:SetAttribute("DisplayReplica",true)
			seat:SetAttribute("RequiresHelper",true)
		end
		seat:SetAttribute("AirCutOut",if spec.replica then 90 elseif spec.hp then 135 else 115)
	end
	model:SetAttribute("WorkingPSI",spec.psi)
	model:SetAttribute("Horsepower",spec.hp)
	model:SetAttribute("TractiveEffort",spec.pull)
	model:SetAttribute("LightEngineMPH",spec.limit)
	model:SetAttribute("DriverRadius",spec.inches*3.2/56)
	model:SetAttribute("DriverInches",spec.inches)
	local display=model.Name
	if spec.weight then
		display=plates[id] or display:gsub("%s+"," "):gsub(" $","")
		if display~=model.Name then model:SetAttribute("RailDisplayName",display) end
	end
	local number=display:match("(%d%d+)") or display:match("(%d)")
	seat:SetAttribute("CabNameplate",if number and not display:find("GMR") then "Nº "..number else display)
	seat:SetAttribute("CabRailroad",spec.family.."   /   "..display)
	seat:SetAttribute("EngineerV2",true)
	seat:SetAttribute("FleetRig",true)
	seat:SetAttribute("Diesel",spec.hp~=nil)
	seat:SetAttribute("Horsepower",spec.hp)
	seat:SetAttribute("StockCab",true)
	seat:AddTag("EngineerCab")
	signal(seat,model)
	if spec.crew then
		-- Mirror across the longitudinal centerline in conventional side-by-side cabs.
		local other=Instance.new("Seat")
		other.Name="FiremanSeat"
		other.Massless,other.Transparency=true,1
		other.CanCollide,other.CanTouch=false,true
		other.Size=Vector3.new(2,2,2.15)
		other.CFrame=seat.CFrame+Vector3.zAxis*(2*(seat.Parent.GOING.Position.Z-seat.Position.Z))
		other:SetAttribute("EngineerFireman",true)
		other:SetAttribute("EngineerV2",true)
		other:SetAttribute("CabEye",Vector3.new(.28,3.86,-.5))
		other.Parent=seat.Parent
	end
	local old=seat.Car.Frame:FindFirstChild("LocalScript")
	if old then old:Destroy() end
	local block
	-- Preserve axle identity before discarding the original motors.
	for _,o in model:GetDescendants() do
		if spec.weight and (o:IsA("VehicleSeat") or o:IsA("Seat")) then
			if probes[o.Name] then
				o.Disabled,o.CanTouch=true,false
			elseif spec.crew and o:IsA("VehicleSeat") and (o.Name=="Fireman" or o.Name=="Seat")
				and o.Transparency<1 and math.abs(o.Position.X-seat.Position.X)<1 and o.Position.Z<seat.Parent.GOING.Position.Z then
				o.Disabled,o.CanTouch=true,false
				block=o
			end
		elseif o:IsA("HingeConstraint") and o.Name:find("VS2Motor",1,true) and o.Attachment1 then
			o.Attachment1.Parent.Parent:SetAttribute("PoweredGroup",true)
		elseif spec.weight and o:IsA("ParticleEmitter") and (o.Parent.Name=="Whistle Emitter" or o.Texture:match("5681013209$")) then
			-- The client owns all pressure-driven steam on this rig.
			o:Destroy()
		elseif spec.weight and o:IsA("Sound") and o.Playing then
			o:Stop()
		elseif spec.weight and o:IsA("Decal") and (o.Texture:match("24295218$") or o.Texture:match("283361523$")) then
			-- Unavailable overlays. Retain the modeled snow, glass and textured face below.
			o:Destroy()
		elseif spec.family=="A4b" and o:IsA("MeshPart") and o.MeshId:match("7132769403$") then
			-- The current A4b body meshes already contain both brass fittings.
			-- The retired loose copies overlap and flicker on cached clients.
			o:Destroy()
		elseif o:IsA("ParticleEmitter") and o.Parent.Name~="Whistle Emitter" then
			o.Enabled=false
			o:RemoveTag("RailSteam")
		end
	end
	strip(model,not spec.hp,spec.weight)
	if spec.weight then fitCab(seat,spec,block) end
	if spec.family=="M" or spec.family=="E-10-a" then
		require(game.ServerScriptService.RailWheelsets)(model)
	end
	if spec.weight then require(script.Parent.RailReversing)(model,seat,spec.family) end
	if spec.family=="J" then
		baker(model)
		rollerCaps(model)
	end
	if spec.family=="E-10-a" then mogul(model) end
	if id=="stock-094" then
		stephenson(model)
		removablePilot(model,seat.Parent.GOING)
	end
	if spec.addPilotPort then
		-- The cutaway has only a tender casting. Match its intact sister's pilot length.
		local p=model:FindFirstChild("Connect",true):Clone()
		local ref=p:FindFirstChild("StaticCasting")
		if ref then ref:Destroy() end
		p.Position=seat.Position+Vector3.xAxis*42.2
		p.Parent=model
	end
end
return Fleet
