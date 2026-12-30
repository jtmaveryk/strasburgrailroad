-- Bind the existing mesh groups to measured frames. The detached locomotive
-- templates are authored nose toward +X, including the reversed 611 motor proxy.
local profiles=require(script.Parent.RailProfiles)
local Rig={}
local function wheel(o)
	return o:IsA("Part") and o.CanCollide and o.Shape==Enum.PartType.Cylinder
		and o.Size.X>.3 and math.min(o.Size.Y,o.Size.Z)>2 and math.abs(o.CFrame.RightVector.Z)>.95 and o.Position.Y<7
end
local function motor(root,part,pivot,kind,radius)
	local joint=Instance.new("Motor6D")
	joint.Name=kind
	joint.Part0,joint.Part1=root,part
	joint.C0=root.CFrame:ToObjectSpace(CFrame.new(pivot))
	joint.C1=part.CFrame:ToObjectSpace(CFrame.new(pivot))
	joint:SetAttribute("Radius",radius)
	joint.Parent=root
	return joint
end
local function port(o,base,sign)
	o.CFrame=CFrame.lookAlong(Vector3.new(o.Position.X,base.Y+34.5*6.4/56,base.Z),-Vector3.xAxis*sign)
	o.Attachment.Position=Vector3.new(0,0,.525)
	o.RopeConstraint.Attachment1=o.Attachment
end
-- Read the physical linkage while both halves of every joint still exist.
-- A coupling rod joins multiple drivers. The main rod joins a driver (or
-- coupling rod) to a guided crosshead. Names vary even within one family.
local function linkages(objects,wheels)
	local edges,guides,parts={},{},{}
	local function group(a)
		local g=a.Parent.Parent
		-- The rear half on the Decapods is nested under the front half.
		return if g.Name=="Antijack" then g.Parent else g
	end
	local function edge(a,b,joint)
		local g,h=group(a),group(b)
		if g==h then return end
		local p,q=a.WorldPosition,b.WorldPosition
		if math.abs(a.WorldAxis.X)>.9 then
			if joint:IsA("PrismaticConstraint") or joint:IsA("CylindricalConstraint") then
				guides[g]=Vector3.new(0,q.Y-p.Y,q.Z-p.Z)
			end
			return
		end
		if joint:IsA("PrismaticConstraint") then return end
		if not edges[g] then edges[g]={} end
		table.insert(edges[g],{other=h,p=p,q=q})
	end
	for _,o in objects do
		if o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint") or o:IsA("PrismaticConstraint") then
			local a,b=o.Attachment0,o.Attachment1
			if a and b and o.Enabled then edge(a,b,o) edge(b,a,o) end
		end
	end
	local function crank(e)
		local w=wheels[e.other]
		if w and w.drive then
			local center=Vector3.new(w.x,w.part.Position.Y,e.q.Z)
			return e.q-center,e.q-e.p
		end
	end
	for g,links in edges do
		-- Exclude the chassis itself, which also connects to every axle.
		if wheels[g] or not g:IsA("Model") or g:FindFirstChildWhichIsA("VehicleSeat",true) then continue end
		local pins,seen={},{}
		local throw,offset=Vector3.zero,Vector3.zero
		for _,e in links do
			local r,d=crank(e)
			if r and r.Magnitude>.1 and not seen[e.other] then
				seen[e.other]=true
				table.insert(pins,e)
				throw+=r
				offset+=d
			end
		end
		if #pins>=2 then
			-- Average small differences in the original axle spacing.
			local shared=throw/#pins
			parts[g]={kind="SideRod",pivot=pins[1].p,throw=shared,offset=offset/#pins}
		end
	end
	for g,links in edges do
		if parts[g] or wheels[g] or not g:IsA("Model") or g:FindFirstChildWhichIsA("VehicleSeat",true) then continue end
		local pin,slide,throw,offset
		for _,e in links do
			local side=parts[e.other]
			if side and side.kind=="SideRod" then
				pin,throw,offset=e,side.throw,side.offset+(e.q-e.p)
			elseif guides[e.other] then
				slide=e
			else
				local r,d=crank(e)
				if r then pin,throw,offset=e,r,d end
			end
		end
		if not pin or not slide or slide.p.X<=pin.p.X then continue end
		local span=slide.p-pin.p
		local guide=guides[slide.other]
		local reach=(slide.q-pin.p)+guide-offset
		local arm=Vector3.new(span.X,span.Y,0)
		if arm.Magnitude<=math.abs(reach.Y+throw.Y)+throw.Magnitude then continue end
		parts[g]={kind="MainRod",pivot=pin.p,throw=throw,offset=offset,arm=arm,reach=reach}
		parts[slide.other]={kind="Crosshead",pivot=slide.q,throw=throw,offset=guide,arm=arm,reach=reach}
	end
	return parts
end
local function axles(model,objects)
	local wheels,drivers={},{}
	local byRadius=profiles[model:GetAttribute("StockId")].findDriversByRadius
	local powered={}
	for _,o in objects do
		if o:IsA("HingeConstraint") and o.Name:find("VS2Motor",1,true) and o.Attachment1 then
			powered[o.Attachment1.Parent.Parent]=true
		end
	end
	for _,o in objects do
		if not wheel(o) then continue end
		local r=math.min(o.Size.Y,o.Size.Z)*.5
		local g=o.Parent
		if o.Position.Y-r>2.5 then continue end
		local drive=powered[g] or g:GetAttribute("PoweredGroup") or (byRadius and r>byRadius)
		local w=wheels[g]
		if not w then
			w={unit=g,low=o.Position.X,high=o.Position.X,part=o,r=r,drive=drive}
			wheels[g]=w
			if drive then table.insert(drivers,w) end
		end
		w.low=math.min(w.low,o.Position.X)
		w.high=math.max(w.high,o.Position.X)
	end
	table.sort(drivers,function(a,b) return a.low<b.low end)
	for _,w in wheels do w.x=(w.low+w.high)*.5 end
	return wheels,drivers
end

-- Legacy constraints remain authoritative. Store the rest geometry before
-- physics settles the parts so observers can draw all rods at one wheel angle.
function Rig.legacy(model)
	local profile=profiles[model:GetAttribute("StockId")]
	if not profile or profile.hp then return end
	local proxy=model:FindFirstChild("GOING",true)
	if not proxy then return end
	local objects=model:GetDescendants()
	local wheels,drivers=axles(model,objects)
	if not drivers[1] then return end
	local gear=linkages(objects,wheels)
	if not next(gear) then return end
	-- Separate axle assemblies can arrive a frame apart as well.
	for _,w in drivers do
		gear[w.unit]={kind="Driver",pivot=Vector3.new(w.x,w.part.Position.Y,proxy.Position.Z),offset=Vector3.zero}
	end
	local count=0
	for group,link in gear do
		local origin=CFrame.new(link.pivot)
		group:SetAttribute("RodBase",proxy.CFrame:ToObjectSpace(origin+link.offset))
		group:SetAttribute("RodSlider",link.kind=="Crosshead")
		group:SetAttribute("Crank",link.throw)
		group:SetAttribute("Arm",link.arm)
		group:SetAttribute("Reach",link.reach)
		for _,part in group:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency<1 then
				part:SetAttribute("RodLocal",origin:ToObjectSpace(part.CFrame))
				count+=1
			end
		end
	end
	if count==0 then return end
	local axle=Instance.new("ObjectValue")
	axle.Name,axle.Value="RodAxle",drivers[1].part
	axle:SetAttribute("Basis",axle.Value.CFrame.Rotation:Inverse())
	axle:SetAttribute("Frame",proxy.CFrame.Rotation:Inverse())
	axle:SetAttribute("Parts",count)
	axle.Parent=proxy
	model:AddTag("LegacyRodGear")
end

-- Many rigs call every lever "Model". Identify each rigid group by its
-- original bearings, independent of child order, mesh bounds and berth.
local function secondaryGear(model,objects,base,gear)
	local rows=require(game.ReplicatedStorage.RailValveCurves)[model:GetAttribute("ValvePattern") or model:GetAttribute("RailCalibration")]
	if not rows then return end
	local centers={}
	for _,joint in objects do
		if not (joint:IsA("HingeConstraint") or joint:IsA("CylindricalConstraint")
			or joint:IsA("PrismaticConstraint") or joint:IsA("RodConstraint") or joint:IsA("BallSocketConstraint"))
			or not joint.Enabled or not joint.Attachment0 or not joint.Attachment1 then continue end
		if joint.Attachment0.Parent.Parent==joint.Attachment1.Parent.Parent then continue end
		for _,a in {joint.Attachment0,joint.Attachment1} do
			local g=a.Parent.Parent
			local c=centers[g]
			if not c then c={sum=Vector3.zero,n=0} centers[g]=c end
			c.sum+=a.WorldPosition-base
			c.n+=1
		end
	end
	local matched={}
	for i,row in rows do
		local group
		for g,c in centers do
			if (c.sum/c.n-row[1]).Magnitude<.025 then
				assert(not group and not gear[g],"Ambiguous valve bearing on "..model.Name)
				group=g
			end
		end
		if not group then
			warn("Check "..model.Name.." valve gear against tools/valves/Measure.luau",i)
			return
		end
		matched[i]=group
	end
	for i,g in matched do
		local row=rows[i]
		gear[g]={kind="ValveGear",pivot=base+row[1],offset=Vector3.zAxis*row[2],curve=i}
	end
	model:SetAttribute("ValveLinks",#rows)
end

-- Several imported trucks keep both ends (or all three wheelsets) in
-- one model. Only the circular parts belong on the rotating frames.
local function wheelsets(w,root,moving,mounts,z)
	local sets={}
	local function axle(part)
		local q=part.Position
		for _,a in sets do
			if math.abs(a.origin.X-q.X)<.45 and math.abs(a.origin.Y-q.Y)<.35 then return a end
		end
		local set={origin=Vector3.new(q.X,q.Y,z),ref=part}
		table.insert(sets,set)
		return set
	end
	local parts=w.unit:GetDescendants()
	for _,part in parts do
		if not part:IsA("BasePart") or part.Transparency>=1 then continue end
		local name=part.Name
		if name=="Tire" or name=="Rims" or name=="Union" or name=="Axle" then
			local cf,s=part.CFrame,part.Size
			local sz=cf.RightVector:Abs()*s.X+cf.UpVector:Abs()*s.Y+cf.LookVector:Abs()*s.Z
			if sz.Y<3.4 or sz.Y>5.5 or math.abs(sz.X-sz.Y)>.18 then continue end
			if name=="Union" and sz.Z<7 then continue end
			axle(part)
		end
	end
	for _,a in sets do
		local ref=a.ref
		motor(root,ref,a.origin,"RailAxle",w.r)
		moving[ref]=true
		for _,p in parts do
			if not p:IsA("BasePart") or p==ref then continue end
			local d=p.Position-a.origin
			if math.abs(d.X)>.45 or math.abs(d.Y)>.35 then continue end
			local name=p.Name
			if name=="Wheel Insides" or name=="Tire" or name=="Axle" or name=="Yellow Rings" or name=="White Ring"
				or name=="Centers" or name=="Rims" or wheel(p) then
				-- The J's two wheel centres were eccentric to the visible rims.
				if name=="Centers" and w.trailing then p.Position-=Vector3.new(d.X,d.Y,0) end
				mounts[p]=ref
			end
		end
	end
end

function Rig.measure(model,seat)
	local ports={}
	local diesel=seat:GetAttribute("Diesel")
	local objects=model:GetDescendants()
	local wheels,drivers=axles(model,objects)
	assert(#drivers>0,model.Name.." missing powered wheel groups")
	local first,last=drivers[1],drivers[#drivers]
	local gear=if diesel then {} else linkages(objects,wheels)
	local swings={}
	local x=(first.low+last.high)*.5
	local y=first.part.Position.Y-first.r
	local z=seat.Parent.GOING.Position.Z
	local base=Vector3.new(x,y,z)
	if model:GetAttribute("RailCalibration") then
		model:SetAttribute("RollingRadius",first.r)
		if model:GetAttribute("RailCalibration")=="J" then
			-- Just one axle on the trailing truck has colliders. Using it as
			-- the pivot for the whole truck flipped the frame under the cab.
			for g,w in wheels do
				if w.drive then continue end
				for _,p in g:GetChildren() do
					if p:IsA("BasePart") and p.Name=="Rims" then
						w.trailing=true
						w.low=math.min(w.low,p.Position.X)
						w.high=math.max(w.high,p.Position.X)
						w.x=(w.low+w.high)*.5
					end
				end
			end
		end
		if not diesel then secondaryGear(model,objects,base,gear) end
		-- The Mogul pilot and the trailing trucks of the J and K4 pivot
		-- on a long arm. Keep the original pin before removing constraints.
		local family=model:GetAttribute("RailCalibration")
		if family=="E-10-a" or family=="J" or family=="K4s" then
			for _,joint in objects do
				if not (joint:IsA("CylindricalConstraint") or joint:IsA("BallSocketConstraint"))
					or not joint.Enabled or not joint.Attachment0 or not joint.Attachment1 then continue end
				local a,b=joint.Attachment0,joint.Attachment1
				if seat:IsDescendantOf(b.Parent.Parent) then a,b=b,a end
				local arm=b.Parent.Parent
				local pin=a.WorldPosition-base
				if seat:IsDescendantOf(a.Parent.Parent) and not seat:IsDescendantOf(arm)
					and math.abs(pin.Z)<1 and (if family=="E-10-a" then pin.X>10 else pin.X< -10) then
					swings[arm]=pin
				end
			end
		end
	end
	for _,o in objects do
		if o:IsA("BasePart") and o.Name=="Connect" and o:GetAttribute("StockCoupler") then table.insert(ports,o) end
		if o:IsA("HingeConstraint") or o:IsA("CylindricalConstraint") or o:IsA("PrismaticConstraint")
			or o:IsA("RodConstraint") or o:IsA("BallSocketConstraint") then o:Destroy() end
	end
	assert(#ports==2,model.Name.." invalid knuckles")
	table.sort(ports,function(a,b) return a.Position.X<b.Position.X end)
	-- Several pilot and tender truck assemblies were stored clear of
	-- the track. Seat each rigid truck at the rolling radius before its
	-- welds and axle motors capture the authored relative positions.
	if model:GetAttribute("RailCalibration") and not diesel then
		for g,w in wheels do
			if w.drive or seat:IsDescendantOf(g) then continue end
			local lift=y+w.r-w.part.Position.Y
			if math.abs(lift)>.0001 then
				for _,p in g:GetDescendants() do
					if p:IsA("BasePart") then p.Position+=Vector3.yAxis*lift end
				end
			end
		end
	end
	local back,front=ports[1],ports[2]
	port(back,base,-1)
	port(front,base,1)
	back:AddTag("V2TenderEnd")
	local proxy=seat.Parent.GOING
	local function offset(dx,dy,dz)
		return proxy.CFrame:PointToObjectSpace(base+Vector3.new(dx,dy,dz))
	end
	local stack=proxy.CFrame:PointToWorldSpace(seat:GetAttribute("StackOffset"))
	local cylinder=math.clamp(stack.X-x,last.high-x+2,front.Position.X-x-2)
	seat:SetAttribute("GearPort",offset(0,first.r,0))
	seat:SetAttribute("CylinderPort",offset(cylinder,first.r,0))
	seat:SetAttribute("GratePort",offset(seat.Position.X-x+3,7,0))
	for _,side in {-1,1} do seat:SetAttribute("DrainPort"..side,offset(cylinder,1.6,4.6*side)) end
	if model:GetAttribute("RailCalibration") then
		require(script.Parent.RailOutlets)(model,seat,base,first,last,objects)
	end
	local axle=Instance.new("ObjectValue")
	axle.Name,axle.Value,axle.Parent="DriverAxle",first.part,seat
	local half=math.max((last.high-first.low)*.5,2)
	model:SetAttribute("PoweredAxles",#drivers)
	local function build(_,frame)
		local body=frame(model,"RailEngine",x,half)
		local tank=body
		local mounts={[model]=body.root}
		local moving={}
		local tender={}
		local function truck(parent,name,c,h)
			local t=frame(parent,name,c,h)
			mounts[parent]=t.root
			return t
		end
		for g,w in wheels do
			if w.drive then continue end
			local group=if g.Name=="Axle" or g.Name=="Leading Truck Axle" then g.Parent else g
			if w.x<first.low-6 and w.r<2.4 and not diesel and x-back.Position.X>22 then
				tender[group]=true
			end
		end
		local function span(group)
			local a,b=math.huge,-math.huge
			for g,w in wheels do
				if g==group or g:IsDescendantOf(group) then a=math.min(a,w.low) b=math.max(b,w.high) end
			end
			return (a+b)*.5,math.max(2,(b-a)*.5)
		end
		local lo,hi=math.huge,-math.huge
		for g in tender do
			local c=span(g)
			lo,hi=math.min(lo,c),math.max(hi,c)
		end
		if hi>lo then
			local parent=back.Parent
			while parent~=model and not seat:IsDescendantOf(parent) do
				if parent.Parent==model or seat:IsDescendantOf(parent.Parent) then break end
				parent=parent.Parent
			end
			tank=frame(parent,"RailTender",(lo+hi)*.5,(hi-lo)*.5)
			if not seat:IsDescendantOf(parent) then mounts[parent]=tank.root end
			mounts[back]=tank.root
			for g in tender do
				local c,h=span(g)
				truck(g,if c<tank.root.Position.X then "RailRear" else "RailFront",c,h)
			end
		end
		local truckCount=0
		for g,w in wheels do
			local group=if g.Name=="Axle" or g.Name=="Leading Truck Axle" or diesel or swings[g.Parent] then g.Parent else g
			if not tender[group] and (not w.drive or diesel) and not mounts[group] and not seat:IsDescendantOf(group) then
				local c,h=span(group)
				truckCount+=1
				local t=truck(group,"RailTruck"..truckCount,c,h)
				local pin=swings[group]
				if pin and math.abs(c-x-pin.X)>h+1 then
					t.swingPin=pin
					t.root:SetAttribute("SwingPin",pin)
				end
			end
		end
		local function owner(o)
			if o==back then return tank.root end
			if o==front then return body.root end
			local g=o
			while g and not mounts[g] do g=g.Parent end
			return mounts[g] or body.root
		end
		for g,w in wheels do
			if seat:IsDescendantOf(g) then continue end
			if w.high-w.low>.5 then
				if model:GetAttribute("RailCalibration") then wheelsets(w,owner(g),moving,mounts,z) end
				continue
			end
			local ref=w.part
			local root=owner(g)
			local radius=if w.drive and not diesel then first.r else w.r
			motor(root,ref,Vector3.new(w.x,ref.Position.Y,z),if w.drive then "Driver" else "RailAxle",radius)
			moving[ref]=true
			mounts[g]=ref
		end
		for group,link in gear do
			local ref=group:FindFirstChildWhichIsA("BasePart",true)
			local joint=motor(body.root,ref,link.pivot,link.kind,first.r)
			-- Some stored rods start out of position and normally settle under physics.
			joint.C0*=CFrame.new(link.offset)
			if link.curve then joint:SetAttribute("ValveIndex",link.curve) end
			joint:SetAttribute("Crank",link.throw)
			if link.arm then
				joint:SetAttribute("Arm",link.arm)
				joint:SetAttribute("Reach",link.reach)
			end
			moving[ref]=true
			mounts[group]=ref
		end
		-- The rope end is on the swinging yoke. Keep the frame and guides
		-- fixed to the boiler and rotate only the kit's two moving groups.
		local kit=model:FindFirstChild("AnimatedBell Kit (Manual)",true)
		local bell=kit and kit:FindFirstChild("Bell")
		if bell and model:FindFirstChild("BellRope",true) then
			local function hinge(group,ref,name)
				motor(body.root,ref,ref.Position,name)
				moving[ref]=true
				mounts[group]=ref
			end
			hinge(bell.Top,bell.Top.BL,"Bell")
			hinge(bell.Clanger,bell.Clanger.CL,"Clapper")
		end
		for _,o in objects do
			if not o:IsA("BasePart") then continue end
			if not moving[o] then
				local root=owner(o)
				local weld=Instance.new("WeldConstraint")
				weld.Part0,weld.Part1=root,o
				weld.Parent=o
			end
			o.Anchored=false
			if o.Position.Y<y+3.7 and o.Name~="Connect" then o.CanCollide=false end
		end
		local cab=seat.Position.X-x
		local tankHalf=if tank==body then 0 else tank.root.Position.X-back.Position.X
		body.root:SetAttribute("BodyBounds",Vector3.new(if tank==body then back.Position.X-x else cab-6,front.Position.X-x,seat.Position.Y-y+7))
		body.root:SetAttribute("CabBounds",Vector3.new(cab-5,cab+5,tankHalf))
		return body,tank,front,back,front.Position.X-x,x-back.Position.X
	end
	return base,build
end
return Rig
