-- Restore the loose bearings needed for variable valve travel. Operates
-- only on a detached Rail Drive copy, before RailRig reads the pivots.
local X,Y,Z=Vector3.xAxis,Vector3.yAxis,Vector3.zAxis
local function metal(parent,name,cf,size)
	local p=Instance.new("Part")
	p.Name=name
	p.Size,p.CFrame=size,cf
	p.Color=Color3.fromRGB(73,71,65)
	p.Material=Enum.Material.Metal
	p.Anchored,p.Massless=true,true
	p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
	p.Parent=parent
	return p
end
local function journal(parent,where,length,diameter)
	local p=metal(parent,"Trunnion",CFrame.new(where)*CFrame.Angles(0,math.pi/2,0),Vector3.new(length,diameter,diameter))
	p.Shape=Enum.PartType.Cylinder
	return p
end
local function pin(part,pos)
	local a=Instance.new("Attachment")
	a.Position=part.CFrame:PointToObjectSpace(pos)
	a.Axis=part.CFrame:VectorToObjectSpace(Z)
	a.Parent=part
	return a
end
local function hinge(left,right,pos)
	local h=Instance.new("HingeConstraint")
	h.Attachment0,h.Attachment1=pin(left,pos),pin(right,pos)
	h.Parent=left
end
local function crossShaft(supports,diameter)
	local p,q=supports[1][2],supports[2][2]
	local cross=journal(supports[1][3],p:Lerp(q,.5),math.abs(p.Z-q.Z)+.2,diameter)
	for _,s in supports do hinge(s[1],cross,s[2]) end
end
local function arm(parent,name,a,b,height,depth)
	local d=b-a
	local cf=CFrame.new((a+b)*.5)*CFrame.Angles(0,0,math.atan2(d.Y,d.X))
	return metal(parent,name,cf,Vector3.new(d.Magnitude,height,depth))
end

-- The M's original reverse yoke was part of the fixed chassis. Pivot it
-- on the bottom trunnion and keep both upper bearings with the casting.
local function baker(frame,housing,mount)
	local center=mount.Parent.Position
	local yoke
	for _,p in frame:GetChildren() do
		if not p:IsA("BasePart") or (p.Position-center).Magnitude>1.4 then continue end
		if p.Name=="Reverse Yoke G1" then
			yoke=p
			p.Parent=housing
		elseif p.Name=="Reverse Yoke Connector G1" then
			p.Position+=X*.05-Y*.10
			p.Parent=housing
		end
	end
	assert(yoke and mount.Parent.Parent==housing,"M reversing yoke")
	local pivot=yoke.Position+Y*(center.Y-1.85-yoke.Position.Y)
	local boss=journal(frame,pivot,1.34,.28)
	hinge(yoke,boss,pivot)
end

-- PRR Form 109-J gives six inches of valve travel on the D16sb. Move
-- the two pairs of eccentrics with their bearings and lengthen the upper
-- rocker arms. Both of the original output pins keep their guide heights.
local function american(model,center)
	local discs,arms,bearings=0,0,0
	local drop=.49
	for _,p in model:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local v=p.Position-center
		if p.Parent.Name=="Drivers" and p.Name=="Part" and v.X>8
			and math.abs(p.Size.Y-1.6)<.01 and p:FindFirstChildOfClass("Attachment") then
			-- The opposite side is quartered. Fit a .35 stud throw. The
			-- original eccentrics had .20 longitudinal and .10 advance.
			if v.Z>0 then
				p.Position+=X*(if v.X>8.51 then .15 else -.15)-Y*.10
			else
				p.Position+=Y*(if v.Y> -1.83 then .15 else -.15)+X*.10
			end
			discs+=1
		elseif math.abs(v.X-15.51)<.015 then
			if p.Parent.Name=="Crank" and p:IsA("UnionOperation") then
				p.Size+=Y*(if v.Y> -1.03 then drop else -drop)
				p.Position-=Y*(drop*.5)
				arms+=1
			elseif (p.Parent.Name=="Crank" or p.Parent.Name=="Locomotive") and math.abs(v.Y+1.03)<.01 then
				p.Position-=Y*drop
				if p.Parent.Name=="Locomotive" then bearings+=1 end
			end
		end
	end
	assert(discs==4 and arms==4 and bearings==2,"D16sb rocker geometry")
end

-- Match the five-inch valve stroke of the A5s. The original combination
-- lever has an .80 stud gap between the two pins at the top. Shorten
-- it on both cheeks and leave the crosshead connection at the bottom.
local function combination(model,center)
	local cheeks=0
	for _,p in model:GetDescendants() do
		if not p:IsA("BasePart") or p.Parent.Name~="Combo Link" then continue end
		local height=p.Position.Y-center.Y
		if p.Name=="Connector" and height>1 then
			p.Size=Vector3.new(p.Size.X,.31,.31)
			if height<2 then p.Position+=Y*.472 end
			cheeks+=1
		end
	end
	assert(cheeks==8,"A5s combination lever")
end

-- PRR 94 had the two return arms merged into the rear wheel mesh. One
-- return pointed into the opposite quadrant. Use the same separate pair
-- of wheels as the front axle and key both returns to the main pins.
local function switcher(model,center)
	local mesh=model:FindFirstChild("PRR 94 Wheels V2",true)
	local rear=mesh.Parent
	local front
	for _,o in model:GetDescendants() do
		if o~=rear and o:GetAttribute("PoweredGroup") then front=o break end
	end
	local axle=rear.Wheel.Position
	local tires=0
	for _,p in front:GetChildren() do
		if p:IsA("UnionOperation") and p.Size.Y>6 then
			local wheel=p:Clone()
			wheel:ClearAllChildren()
			wheel.Position+=axle-front.Wheel.Position
			wheel.Parent=rear
			tires+=1
		end
	end
	assert(tires==2,"A5s driver castings")
	mesh:Destroy()
	for _,side in {-1,1} do
		local main,tip,head
		for _,p in rear:GetChildren() do
			if not p:IsA("BasePart") or (p.Position.Z-center.Z)*side<4 then continue end
			if p.Name=="Connector" then tip=p
			elseif p.Name=="Pin" then main=p
			elseif p.Name=="Eccentric 1" then head=p end
		end
		local pivot=main.Position+Z*(head.Position.Z-main.Position.Z)
		local throw=if side>0 then X*.81-Y*.127 else -X*.127-Y*.81
		local pos=axle+throw+Z*(tip.Position.Z-axle.Z)
		local before,after=tip.Position-pivot,pos-pivot
		local angle=math.atan2(after.Y,after.X)-math.atan2(before.Y,before.X)
		head.CFrame=CFrame.new(pivot)*CFrame.Angles(0,0,angle)*(head.CFrame-pivot)
		tip.Position=pos
		local stem=arm(rear,"Return Crank",pivot+after*.21,pos,.24,.16)
		stem.Color=head.Color
	end
end

-- The Reading hanger had been pinned to the sliding die and the rocker
-- to the expansion link. The hanger must lift the link around the block,
-- which transmits motion to the rocker, for the reverser to work.
local function reading(joints,hanger,center)
	local rise,tap,block,link
	for _,h in joints do
		local a,b=h.Attachment0,h.Attachment1
		if b.Parent.Parent==hanger and a.Parent.Parent.Name=="Model" then
			rise=a
			block=a.Parent.Parent
		end
	end
	assert(block,"Reading hanger")
	for _,o in block:GetDescendants() do
		if o:IsA("PrismaticConstraint") then link=o.Attachment1.Parent.Parent break end
	end
	-- The guide may be stored on either half of the joint.
	if not link then
		for _,o in hanger.Parent:GetDescendants() do
			if o:IsA("PrismaticConstraint") and o.Attachment0 and o.Attachment0.Parent.Parent==block then
				link=o.Attachment1.Parent.Parent break
			end
		end
	end
	for _,h in joints do
		local a,b=h.Attachment0,h.Attachment1
		if b.Parent.Parent==link and (b.WorldPosition-rise.WorldPosition).Magnitude<.65
			and math.abs(b.WorldPosition.Y-rise.WorldPosition.Y-.20)<.03 then tap=b break end
	end
	assert(tap and link,"Reading valve rocker")
	local point=rise.WorldPosition
	local carrier=rise.Parent
	local bearing
	for _,p in link:GetChildren() do
		if p:IsA("BasePart") and (p.Position-point).Magnitude<.85 and math.abs(p.Position.Y-point.Y)<.01 then
			bearing=p break
		end
	end
	assert(bearing,"Reading link bearing")
	local boss=journal(link,(bearing.Position+point)*.5,math.abs(point.Z-bearing.Position.Z)+.1,.19)
	rise.Parent=boss
	rise.WorldPosition=point
	tap.Parent.Parent=block
	carrier.Position+=Y*.2

	-- Quarter both sets of internal eccentrics to their own crank. The
	-- imported disc throw stays within the straps at each end of travel.
	local side=math.sign(point.Z-center.Z)
	local count=0
	for _,h in joints do
		local a,b=h.Attachment0,h.Attachment1
		if b.Parent.Parent:GetAttribute("PoweredGroup") then a,b=b,a end
		if not a.Parent.Parent:GetAttribute("PoweredGroup") or (a.WorldPosition.Z-center.Z)*side<=0 then continue end
		local pivot=a.Parent.Parent.Wheel.Position
		local crank=a.WorldPosition-pivot
		local r=Vector2.new(crank.X,crank.Y).Magnitude
		if math.abs(crank.Z)>2.2 or r<.10 or r>.4 then continue end
		local lower=b.WorldPosition.Y<pivot.Y
		local phi=(if side>0 then 0 else math.pi*.5)+(if lower then -1 else 1)*math.rad(67)
		a.WorldPosition=pivot+Vector3.new(.19*math.cos(phi),.19*math.sin(phi),crank.Z)
		count+=1
	end
	assert(count==2,"Reading eccentric pair")
end

-- The two Canadian classes had only one virtual rod per side. On the
-- Atlantics it ran through the outside of the wheel to the upper slide.
-- Use two eccentrics between the frames, a suspended link and a sliding
-- die on the lower arm of each existing rocker. The link works square to
-- the line between the driving shaft and the rocker pin at mid gear.
-- Entries give eccentric radius, strap outside diameter, and the two
-- crank phases in degrees in the template's stored wheel position.
local inside={
	["E-10-a"]={.22,2.72,0,90},
	["O-9-a"]={.17,1.92,-90,180},
	Atlantic={.33,2.22,180,-90},
}
local function body(frame,name)
	local m=Instance.new("Model")
	m.Name=name
	m.Parent=frame
	return m
end
local function lowerRocker(model,slide,tip,z)
	for _,h in model:GetDescendants() do
		if not h:IsA("CylindricalConstraint") or not h.Attachment0 or not h.Attachment1 then continue end
		local a,b=h.Attachment0.Parent.Parent,h.Attachment1.Parent.Parent
		if a==slide then a,b=b,a end
		if b~=slide or a.Name~="Lever" then continue end
		local lower=Vector3.new(tip.X,tip.Y-2.4,z)
		local pivot=lower+Y*1.2
		local shaft=Vector3.new(pivot.X,pivot.Y,tip.Z)
		journal(a,pivot:Lerp(shaft,.5),math.abs(shaft.Z-z)+.18,.28)
		local lever=arm(a,"Rocker",pivot,lower,.25,.17)
		return lever,lower
	end
	error("Atlantic rocker missing")
end
local function stephenson(model,center,family)
	local spec=inside[family]
	local reverse=family=="Atlantic" and model:GetAttribute("PrototypeClass")~="E7s"
	if family=="Atlantic" and not reverse then model:SetAttribute("ValvePattern","E7s") end
	local shafts={}
	for _,o in model:GetDescendants() do
		if not o:IsA("RodConstraint") or not o.Enabled or not o.Attachment0 or not o.Attachment1 then continue end
		local p,q=o.Attachment0,o.Attachment1
		if q.Parent.Name=="Collider" then p,q=q,p end
		if p.Parent.Name~="Collider" then continue end
		local driver=p.Parent.Parent
		local frame=driver.Parent
		local side=math.sign(p.WorldPosition.Z-center.Z)
		local crank=math.rad(if side>0 then spec[3] else spec[4])
		local z=center.Z+1.52*side
		local wheel=p.Parent.Position
		local axle=Vector3.new(wheel.X,wheel.Y,z)
		local rocker,point=q.Parent,q.WorldPosition
		if family=="Atlantic" then rocker,point=lowerRocker(model,rocker.Parent,point,z-side*.44) end
		local anchor=Vector3.new(point.X,point.Y,z)
		local ahead=(anchor-axle).Unit
		local up=Z:Cross(ahead)
		local function at(x,y,d)
			return anchor+ahead*x+up*y+Z*(side*(d or 0))
		end
		local tilt=math.atan2(ahead.Y,ahead.X)
		local link=body(frame,"Expansion Link")
		local die=body(frame,"Die Block")
		local lift=body(frame,"Link Hanger")
		local lever=body(frame,"Reversing Arm")
		-- Two rails around the sliding block. The eccentric rods enter
		-- on separate planes so neither has to pass through its neighbor.
		local guide=arm(link,"Slot",at(-.14,-.93),at(-.14,.93),.085,.22)
		arm(link,"Slot",at(.14,-.93),at(.14,.93),.085,.22)
		arm(link,"Web",at(-.40,-.91),at(-.40,.91),.14,.21)
		for _,i in {-1,1} do
			local rod=body(frame,"Eccentric Rod")
			local level=i*.91
			arm(link,"End",at(-.40,level),at(.18,level),.14,.22)
			local d=i*.25
			local tip=at(-.40,level,d)
			local origin=axle+Z*(side*d)
			local phase=tilt+crank+(if reverse then 0 else math.pi)+i*math.rad(68)
			local shaft=origin+(X*math.cos(phase)+Y*math.sin(phase))*spec[1]
			local disc=journal(driver,shaft,.365,spec[2]-.17)
			disc.Color=Color3.fromRGB(45,43,40)
			local strap=journal(rod,origin,.24,spec[2])
			local shank=arm(rod,"Shank",origin,tip,.155,.14)
			journal(link,at(-.40,level,d*.5),.43,.235)
			-- Equal eccentric rods on the quartered sides. Both straps are
			-- drawn concentric with the axle before seating on their throws.
			local h=Instance.new("HingeConstraint")
			h.Attachment0,h.Attachment1=pin(disc,shaft),pin(strap,origin)
			h.Parent=strap
			hinge(shank,guide,tip)
		end
		local block=arm(die,"Block",at(0,-.098),at(0,.098),.17,.26)
		local bearing=journal(rocker.Parent,point:Lerp(anchor,.5),math.abs(z-point.Z)+.12,.16)
		hinge(bearing,block,anchor)
		local slide=Instance.new("PrismaticConstraint")
		slide.Attachment0,slide.Attachment1=pin(block,anchor),pin(guide,anchor)
		for _,a in {slide.Attachment0,slide.Attachment1} do a.Axis=a.Parent.CFrame:VectorToObjectSpace(up) end
		slide.Parent=block
		local bottom,top,pivot=at(-.40,0,-.54),at(-.40,1.73,-.54),at(-1.85,1.73,-.54)
		local hanger=arm(lift,"Hanger",bottom,top,.14,.135)
		local shaft=arm(lever,"Lift Arm",pivot,top,.175,.15)
		journal(lever,top,.25,.26)
		journal(lever,pivot,.33,.39)
		journal(link,bottom+Z*side*.26,.66,.21)
		hinge(guide,hanger,bottom)
		hinge(hanger,shaft,top)
		table.insert(shafts,{shaft,pivot,frame})
		o:Destroy()
	end
	assert(#shafts==2,"Missing Stephenson rocker pair")
	crossShaft(shafts,.235)
end

-- Hanger attachment relative to GOING, lift arm length and neutral trim.
-- The original hanger pins hold their original depths. A common shaft
-- through the frame supports both lifting arms.
local geometry={
	M={24.01,3.65},
	D16sb={14.91,-.33,1.4,-.016},
	K4s={-4.48,4.30,1.56,-.1025},
	A5s={7.71,4.21,1.6,-.106},
	A4b={-.41,2.26,1,.175},
}
return function(model,seat,family)
	if inside[family] then return stephenson(model,seat.Parent.GOING.Position,family) end
	local spec=geometry[family]
	if not spec then return end
	local center=seat.Parent.GOING.Position
	if family=="D16sb" then
		american(model,center)
	elseif family=="A5s" then
		switcher(model,center)
		combination(model,center)
	end
	local joints,anchors={},{}
	for _,o in model:GetDescendants() do
		if not o:IsA("HingeConstraint") or not o.Enabled or not o.Attachment0 or not o.Attachment1 then continue end
		table.insert(joints,o)
		for _,a in {o.Attachment0,o.Attachment1} do
			local d=a.WorldPosition-center
			if math.abs(d.X-spec[1])>.08 or math.abs(d.Y-spec[2])>.08 then continue end
			if a.Parent.Parent:FindFirstChild("Drive",true) then
				table.insert(anchors,{a,if o.Attachment0==a then o.Attachment1 else o.Attachment0})
			end
		end
	end
	assert(#anchors==2,"Missing hanger pair on "..model.Name)
	local shaft={}
	for _,pair in anchors do
		local mount,hanger=pair[1],pair[2]
		local pinPart=mount.Parent
		local frame=pinPart.Parent
		local housing=Instance.new("Model")
		housing.Name="Reversing Arm"
		housing.Parent=frame
		if family=="M" then
			baker(frame,housing,mount)
		else
			if family=="A4b" then reading(joints,hanger.Parent.Parent,center) end
			local shift=Y*spec[4]
			if family=="K4s" then
				shift+=Vector3.new(hanger.WorldPosition.X-mount.WorldPosition.X,hanger.WorldPosition.Y-mount.WorldPosition.Y,0)
				pinPart.Transparency=0
			end
			pinPart.Position+=shift
			pinPart.Parent=housing
			local high=pinPart.Position
			local low=high-X*spec[3]
			local bar=arm(housing,"Lifting Arm",low,high,.205,.15)
			journal(housing,low,.30,.43)
			table.insert(shaft,{bar,low,frame})
		end
	end
	if #shaft==2 then crossShaft(shaft,.25) end
end
