-- Smooth the replicated frames before the cab camera runs. The server
-- alone chooses track, distance and wheel slip. No client sends positions.
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local active={}
local function resetBell90(t)
	if not t or not t.bell90 then return end
	if t.yoke.Parent then t.yoke.C0=t.yokeRest end
	if t.clapper.Parent then t.clapper.C0=t.clapperRest end
	t.bell90,t.ringing=false,false
	t.swing,t.clapperAngle,t.lift=0,0,0
end
local function clearCord(t)
	local cord=t and t.cord
	if not cord then return end
	for rope,span in cord.spans do
		if rope.Parent then rope.Length=span.rest end
	end
	for _,a in cord.ends do a:Destroy() end
	t.cord=nil
end
local function add(model)
	if model:IsDescendantOf(workspace) then active[model]={} end
end
tags:GetInstanceAddedSignal("RailGuided90"):Connect(add)
tags:GetInstanceRemovedSignal("RailGuided90"):Connect(function(model)
	resetBell90(active[model])
	clearCord(active[model])
	active[model]=nil
end)
for _,m in tags:GetTagged("RailGuided90") do add(m) end

tags:GetInstanceAddedSignal("RailCoach"):Connect(add)
tags:GetInstanceRemovedSignal("RailCoach"):Connect(function(model) active[model]=nil end)
for _,car in tags:GetTagged("RailCoach") do add(car) end

-- The outside spans and the hanging pull share one length of cord.
-- Only the local visual assembly changes. The eyes stay on the boiler.
local function drawCord(cord,amount,stroke)
	local free=cord.drop
	local pull=(1+stroke*cord.direction)*.5
	for rope,span in cord.spans do
		local length=span.rest
		if amount>0 then
			-- Follow the visible endpoints, including the moving bell arm.
			local distance=(rope.Attachment0.WorldPosition-rope.Attachment1.WorldPosition).Magnitude
			local slack=math.min(.105,distance*.006)*(1-pull)^2
			length=distance+span.slack*(1-amount)+slack*amount
		end
		rope.Length=length
		free+=span.rest-length
	end
	-- Lead the grip outboard of the firebox, toward the fireman's side.
	local angle=.39+amount*(.06+.24*pull)
	local axis=Vector3.new(-math.sin(angle),-math.cos(angle),0)
	local down=axis*cord.vertical-Vector3.zAxis*cord.side
	local width=(Vector3.zAxis*cord.vertical+axis*cord.side)*.16
	local knot=cord.eye+down*free
	cord.tail.Length=free
	cord.ends[1].Position=knot
	cord.ends[2].Position=knot+down*.36+width
	cord.ends[3].Position=knot+down*.36-width
end

local function bindCord(model,t,root)
	clearCord(t)
	local spans={}
	local eye,source,cabRope,direction
	for _,r in model:GetDescendants() do
		if r.Name~="BellRope" or not r:IsA("RopeConstraint") then continue end
		if not r.Attachment0 or not r.Attachment1 then return end
		local distance=(r.Attachment0.WorldPosition-r.Attachment1.WorldPosition).Magnitude
		spans[r]={rest=r.Length,slack=r.Length-distance}
		for _,a in {r.Attachment0,r.Attachment1} do
			local point=root.CFrame:PointToObjectSpace(a.WorldPosition)
			-- RailEngine's +X axis points forward, even on reversed cab proxies.
			if not eye or point.X<eye.X then eye,source,cabRope=point,a,r end
			if a:FindFirstAncestor("AnimatedBell Kit (Manual)") then
				-- The 90's lever is below the pivot, the 89's is above it.
				local pivot=root.CFrame:PointToObjectSpace(a:FindFirstAncestor("Top").BL.Position)
				direction=if point.Y<pivot.Y then -1 else 1
			end
		end
	end
	if not source then return end
	local ends={}
	for i=1,3 do
		local a=Instance.new("Attachment")
		a.Name="BellPull"..i
		a.Parent=root
		ends[i]=a
	end
	local function line(a,b,length)
		local r=Instance.new("RopeConstraint")
		r.Name="BellPull"
		r.Color,r.Thickness=cabRope.Color,cabRope.Thickness
		r.Attachment0,r.Attachment1=a,b
		r.Length,r.Visible=length,true
		r.Parent=ends[1]
		return r
	end
	local drop=2.6
	local tail=line(source,ends[1],drop)
	line(ends[1],ends[2],.394)
	line(ends[1],ends[3],.394)
	line(ends[2],ends[3],.59)
	local side=math.clamp((4.9+eye.Z)/drop,.16,.71)
	t.cord={spans=spans,eye=eye,ends=ends,tail=tail,drop=drop,direction=direction or 1,
		side=side,vertical=math.sqrt(1-side*side)}
	drawCord(t.cord,0,0)
end

local function linkData(group)
	local arm=group:GetAttribute("Arm")
	return {
		crank=group:GetAttribute("Crank"),reach=group:GetAttribute("Reach"),
		length=arm and arm.Magnitude,rake=arm and math.atan2(arm.Y,arm.X),
	}
end
local function bind(model,t)
	if model:HasTag("RailCoach") then
		local body=model:FindFirstChild("RailBody")
		if not body then return end
		local frames,count={},0
		local expected=body:GetAttribute("WheelsetCount")
		for _,name in {"RailBody","RailFront","RailRear"} do
			local root=model:FindFirstChild(name)
			if not root then continue end
			local f={root=root,goal=root.CFrame,shown=root.CFrame}
			table.insert(frames,f)
			if not expected then continue end
			for _,joint in root:GetChildren() do
				if joint:IsA("Motor6D") and joint.Name=="CoachAxle" then
					if not joint.Part1 or not joint.Part0 then return end
					f.wheels=f.wheels or {}
					table.insert(f.wheels,{joint=joint,radius=joint:GetAttribute("Radius")})
					count+=1
				end
			end
		end
		if expected and count~=expected then return end
		t.coach,t.seat,t.frames=true,body,frames
		return true
	end
	local drive=model:FindFirstChild("Drive",true)
	if not drive then return end
	local frames,motors={},{}
	t.berkshire=model:HasTag("Berkshire765")
	t.fleet=model:GetAttribute("FleetRig")
	t.radius=model:GetAttribute("DriverRadius")
	local names={"RailEngine","RailTender","RailPilot","RailFront","RailRear"}
	if t.fleet then
		names={"RailEngine"}
		for _,o in model:GetChildren() do
			if o:IsA("BasePart") and o.Name:match("^Rail") and o.Name~="RailEngine" and o.Anchored then
				table.insert(names,o.Name)
			end
		end
		if #names~=model:GetAttribute("RailFrames") then return end
	end
	for _,name in names do
		local root=model:FindFirstChild(name)
		if not root then return end
		table.insert(frames,{root=root,goal=root.CFrame,shown=root.CFrame})
		for _,obj in root:GetChildren() do
			if obj:IsA("Motor6D") then table.insert(motors,obj) end
		end
	end
	if t.berkshire then
		local root=model:FindFirstChild("RailTrailing")
		if not root then return end
		table.insert(frames,{root=root,goal=root.CFrame,shown=root.CFrame})
	elseif not t.fleet and #motors<30 then return end
	resetBell90(t)
	if drive:GetAttribute("BellAsset")=="rbxassetid://6391405059" then
		local root=frames[1].root
		local bell,clapper=root:FindFirstChild("Bell"),root:FindFirstChild("Clapper")
		if bell and clapper then
			t.bell90=true
			t.yoke,t.clapper=bell,clapper
			t.yokeRest,t.clapperRest=bell.C0,clapper.C0
		end
	end
	if t.fleet then
		t.links={}
		local count=model:GetAttribute("ValveLinks")
		local curves=count and require(game.ReplicatedStorage.RailValveCurves)[model:GetAttribute("ValvePattern") or model:GetAttribute("RailCalibration")]
		t.variable=curves and curves[1].gear~=nil
		local valves=0
		for _,m in motors do
			if m.Name=="Bell" then t.yoke=m end
			if m.Name=="Clapper" then t.clapper=m end
			local radius=m:GetAttribute("Radius")
			if not radius then continue end
			local link=linkData(m)
			link.motor,link.radius,link.crosshead=m,radius,m.Name=="Crosshead"
			if m.Name=="ValveGear" then
				local index=m:GetAttribute("ValveIndex")
				if not curves or not index then return end
				link.curve=curves[index]
				valves+=1
			end
			table.insert(t.links,link)
		end
		if count and valves~=count then return end
	end
	t.frames,t.motors,t.seat,t.bell=frames,motors,drive,0
	if not t.berkshire then bindCord(model,t,frames[1].root) end
	return true
end
local function rotate(angle) return CFrame.Angles(0,0,angle) end
-- Measured attacks in No. 90's recording. Each interval is a half swing.
local decapodBeats={.001,1.127,2.221,3.352}
local firstPull=.46
-- No. 4's loop alternates short and long intervals between strikes.
local tankBeats={.03,.63,1.60,2.22,3.28,3.96,4.94,5.56,6.53,7.19,8.15,8.80}
local function strokePhase(beats,pos,length)
	if pos<beats[1] then pos+=length end
	for i,beat in beats do
		local nextBeat=beats[i+1] or length+beats[1]
		if pos<nextBeat then return (i-1+(pos-beat)/(nextBeat-beat))*math.pi,i end
	end
	return 0
end
-- Strikes per loop for the fixed bells. Other regular loops have four.
local strikes={
	["rbxassetid://5614547874"]=2,["rbxassetid://6170672536"]=2,
	["rbxassetid://6909356441"]=2,["rbxassetid://2420177429"]=8,
}
local function bellPlayer(t)
	local loop=t.bellLoop
	if not loop or not loop.Parent then
		local proxy=t.seat.Parent:FindFirstChild("GOING")
		local port=proxy and proxy:FindFirstChild("BellAttack")
		loop=port and port:FindFirstChild("BellLoop")
		t.bellLoop=loop
	end
	return loop
end

-- Lock the rate for an entire half swing. Only adjust the next interval
-- at a turnaround, where angular velocity is zero.
local function sway90(t,dt,ringing)
	local loop=bellPlayer(t)
	local playing=loop and loop.IsPlaying and loop.TimeLength>0
	local length=if playing then loop.TimeLength else 4.466939
	if ringing and not t.ringing then
		t.cursor=-firstPull
		t.half,t.rate,t.heard=nil,1,false
		t.fromSwing=t.swing or 0
		t.fromClapper=t.clapperAngle or 0
		t.fromLift=t.lift or 0
	end
	t.ringing=ringing
	local pos=t.cursor+dt*t.rate
	if not ringing and pos<0 then pos=0 end
	if playing and ringing and pos>=0 and not t.heard then
		pos=loop.TimePosition
		t.heard=true
		t.half=nil
	end
	t.cursor=if pos<0 then pos else pos%length
	local phase,half=strokePhase(decapodBeats,math.max(0,t.cursor),length)
	if pos>=0 and half~=t.half then
		t.half=half
		if playing and ringing then
			local drift=(loop.TimePosition-t.cursor+length*.5)%length-length*.5
			t.rate=loop.PlaybackSpeed+math.clamp(drift*.8,-.035,.035)
		else
			t.rate=1
		end
	end
	-- This arm is below the pivot. The first pull goes toward the cab.
	local stroke=-math.cos(phase)
	local lift=t.bell*t.bell*(3-2*t.bell)
	local angle=.67*stroke
	-- Keep the clapper moving fastest through center as well. Its slight
	-- lag fades out at each rim contact.
	local clapper=1.17*stroke+.06*math.sin(phase)^3
	if pos<0 and ringing then
		local u=math.clamp(1+pos/firstPull,0,1)
		local blend=u*u*(3-2*u)
		t.swing=t.fromSwing+(-.67-t.fromSwing)*blend
		t.clapperAngle=t.fromClapper+(-1.17-t.fromClapper)*blend
		t.lift=t.fromLift+(1-t.fromLift)*blend
	else
		t.swing,t.clapperAngle,t.lift=angle*lift,clapper*lift,lift
	end
	-- Transform is committed a simulation step later. Apply these two local
	-- pivots immediately so this frame's displacement matches this frame's dt.
	t.yoke.C0=t.yokeRest*rotate(t.swing)
	t.clapper.C0=t.clapperRest*rotate(t.clapperAngle)
	if t.cord then drawCord(t.cord,t.lift,t.swing/(.67*math.max(t.lift,.0001))) end
end
local function bellPhase(t)
	local loop=bellPlayer(t)
	if loop and loop.IsPlaying and loop.TimeLength>0 then
		local pos,length=loop.TimePosition,loop.TimeLength
		if loop.Asset=="rbxassetid://609907656" then
			-- Seven strokes per loop on the 89s. Alternate the starting
			-- side on each wrap so the rope never jumps across the pivot.
			if t.lastBellPos and pos<t.lastBellPos-length*.5 then t.oddLoop=not t.oddLoop end
			t.lastBellPos=pos
			return ((pos-.03)/length*7+(if t.oddLoop then 1 else 0))*math.pi
		elseif loop.Asset=="rbxassetid://600920493" then
			return strokePhase(tankBeats,pos,length)
		end
		local start=if loop.Asset=="rbxassetid://8260404234" then .04 else 0
		return (pos-start)/length*(strikes[loop.Asset] or 4)*math.pi
	end
	-- Keep moving while the audio loads or is out of earshot.
	local now=workspace:GetServerTimeNow()
	return (now-(t.seat:GetAttribute("BellStart") or now))*(t.seat:GetAttribute("BellSpeed") or 1)*math.pi/1.1167
end
local function rodMotion(link,rotation)
	local crank=link.crank
	local delta=rotation*crank-crank
	if not link.reach then return CFrame.new(delta) end
	-- Intersect the fixed-length main rod with the horizontal crosshead guide.
	local y=link.reach.Y-delta.Y
	local x=math.sqrt(math.max(0,link.length^2-y*y))
	if link.crosshead then return CFrame.new(delta.X+x-link.reach.X,0,0) end
	return CFrame.new(delta)*rotate(math.atan2(y,x)-link.rake)
end
-- The Baker reverse yoke and Stephenson lifting shaft depend on signed
-- cutoff. Re-evaluate the coefficient rows only while the gear is changing.
local function valveRow(link,setting)
	local curve=link.curve
	if not curve.gear or not setting or setting==0 then return curve end
	if link.setting~=setting then
		local row=link.adjusted or table.create(#curve)
		for j=3,#curve do
			local delta=Vector3.zero
			for k=#curve.gear,1,-1 do
				delta=(delta+(curve.gear[k][j-2] or Vector3.zero))*setting
			end
			row[j]=curve[j]+delta
		end
		row[1],row[2]=curve[1],curve[2]
		link.setting,link.adjusted=setting,row
	end
	return link.adjusted
end
local function fleetMotion(link,travel,setting)
	local angle=-(if link.motor.Name=="RailAxle" then travel.X else travel.Y)/link.radius
	if link.curve then
		local row=valveRow(link,setting)
		-- Reverse and slip use the same signed wheel travel as the main rods.
		local c,s=math.cos(angle),math.sin(angle)
		local a,b=c,s
		local pose=row[3]
		for j=4,#row,2 do
			pose+=row[j]*a+row[j+1]*b
			a,b=a*c-b*s,b*c+a*s
		end
		return CFrame.new(pose.X,pose.Y,0)*rotate(pose.Z)
	end
	local rotation=rotate(angle)
	return if link.crank then rodMotion(link,rotation) else rotation
end
local function pivot(x,y,angle)
	return CFrame.new(x,y,0)*rotate(angle)*CFrame.new(-x,-y,0)
end
local function gear(out,side,a)
	-- Quartered pins, 1.70 stud throw, 12.40 stud connecting rod.
	local x,y=1.7*math.cos(a),1.7*math.sin(a)
	-- The wrist pin runs 0.30 studs above the driver centerline.
	local rise=.30-y
	local stroke=x+math.sqrt(12.4^2-rise*rise)-14.1
	local rake=math.asin(rise/12.4)
	local dx,dy=if side=="Left" then 0 else 1.7,if side=="Left" then -1.7 else 0
	out[side.."Rod"]=CFrame.new(x-dx,y-dy,0)
	out[side.."Model"]=CFrame.new(x,y,0)*rotate(rake)*CFrame.new(-1.7,0,0)
	out[side.."Crosshead"]=CFrame.new(stroke,0,0)
	local ex,ey=-.69*math.sin(a),.69*math.cos(a)
	local rock=ex/2.3
	out[side.."Eccentric Rod"]=CFrame.new(ex,ey,0)*rotate(math.asin((.69-ey)/7.7))*CFrame.new(0,-.69,0)
	out[side.."Expansion Link"]=pivot(7.9,3,rock)
	out[side.."Slide"]=CFrame.new(ex*.4,0,0)
	out[side.."Raise Rod"]=pivot(6.9,4.5,ex*.24)
	out[side.."Expansion Rod"]=CFrame.new(ex*.4,0,0)
	out[side.."Stem"]=CFrame.new(ex*.4,0,0)
	local swing=math.asin(math.clamp((stroke-ex*.4)/4.4,-1,1))
	out[side.."Combo Lever"]=CFrame.new(ex*.4,0,0)*pivot(16.1,2.9,swing)
	out[side.."Combo Link"]=CFrame.new(stroke,0,0)*pivot(14.1,-1.5,math.asin(math.clamp(2.2*(1-math.cos(swing)),0,1)))
end
local function update(model,t,dt,eye)
	if not t.frames and not bind(model,t) then return end
	local engine=t.frames[1].root
	if not engine.Parent or not t.seat.Parent then t.frames=nil return end
	local incoming=if t.coach then Vector3.zero else engine:GetAttribute("Odometer")
	if not incoming then return end
	local distant=(engine.Position-eye).Magnitude>650
	if incoming~=t.goal then
		t.goal=incoming
		t.shown=t.shown or incoming
		t.idle=false
	end
	local speed=t.seat:GetAttribute("RailSpeed") or 0
	local alpha=if distant then 1 else 1-math.exp(-dt*(if speed==0 then 24 else 3.8))
	for _,f in t.frames do
		local root=f.root
		if not root.Parent then t.frames=nil return end
		local cf=root.CFrame
		if cf~=f.shown then f.goal=cf end
		-- Only trucks need contact speed. The passenger follows the rendered body.
		if (speed~=0 or f.speed~=speed) and root~=engine and root.Name~="RailTender" then
			root.AssemblyLinearVelocity=cf.RightVector*speed
			f.speed=speed
		end
		if f.shown~=f.goal or speed~=0 then
			-- Integrate at display rate. Correct longitudinal drift gently, while
			-- steering each truck independently to its most recent server pose.
			local predicted=f.shown*CFrame.new(speed*dt,0,0)
			local delta=f.goal:PointToObjectSpace(predicted.Position)
			local blend=1-math.exp(-dt*20)
			local aim=predicted:Lerp(f.goal,blend)
			if speed~=0 then aim+=f.goal.RightVector*(delta.X*(blend-alpha)) end
			if distant or delta.Magnitude>15 or (speed==0 and delta.Magnitude<.003) then aim=f.goal end
			if f.wheels and not distant then
				-- Follow each displayed truck, including slack, reverse and
				-- the last correction after stopping. No extra network clock.
				local travel=(aim.Position-f.shown.Position):Dot(f.shown.RightVector+aim.RightVector)*.5
				f.travel=(f.travel or 0)+travel
				for _,axle in f.wheels do
					axle.joint.Transform=CFrame.Angles(0,0,-f.travel/axle.radius)
				end
			end
			root.CFrame=aim
			f.shown=root.CFrame
			if aim==f.goal then f.goal=f.shown end
		end
	end
	if t.coach or t.berkshire then return end
	if t.variable then
		local direction=t.seat:GetAttribute("Direction") or 0
		local setting=direction*math.clamp((t.seat:GetAttribute("CutoffPct") or 75)/75,0,1)
		if setting~=t.setting then
			t.setting=if not t.setting or distant then setting else t.setting+math.clamp(setting-t.setting,-2.6*dt,2.6*dt)
			t.idle=false
		end
	end
	if distant then
		if t.bell90 then t.heard=false end
		-- Seat the rods once even if the train streams in beyond animation range.
		if not t.shownGear and t.fleet then
			for _,link in t.links do link.motor.Transform=fleetMotion(link,incoming,t.setting) end
			t.shownGear=true
		end
		t.shown=incoming
		t.idle=false
		return
	end
	local ringing=t.seat:GetAttribute("BellActive")
	if t.idle and not ringing and t.bell==0 then return end
	t.shown=(t.shown+Vector3.new(speed,incoming.Z,0)*dt):Lerp(t.goal,alpha)
	if (t.shown-t.goal).Magnitude<.002 then t.shown=t.goal t.idle=true end
	local previous=t.bell
	local rate=if t.bell90 then (if ringing then 1/firstPull else 1/1.9) else 3
	t.bell=math.clamp(previous+(if ringing then 1 else -1)*dt*rate,0,1)
	local yoke,clapper=CFrame.identity,CFrame.identity
	if t.bell90 and t.bell>0 then
		sway90(t,dt,ringing)
	elseif t.bell>0 and (t.cord or not t.fleet or t.yoke) then
		local phase=bellPhase(t)
		local stroke=math.cos(phase)
		if not t.fleet or t.yoke then
			yoke=rotate(.67*t.bell*stroke)
			clapper=rotate(.83*t.bell*math.cos(phase-.45))
		end
		if t.cord then drawCord(t.cord,t.bell,stroke) end
	elseif previous>0 then
		if t.bell90 then
			t.yoke.C0,t.clapper.C0=t.yokeRest,t.clapperRest
		end
		t.ringing,t.swing,t.clapperAngle,t.lift=false,0,0,0
		if t.cord then drawCord(t.cord,0,0) end
	end
	if t.fleet then
		if t.yoke and t.clapper then t.yoke.Transform,t.clapper.Transform=yoke,clapper end
		for _,link in t.links do link.motor.Transform=fleetMotion(link,t.shown,t.setting) end
		t.shownGear=true
		return
	end
	local a=-t.shown.Y/t.radius
	local out={Driver=rotate(a),PilotWheel=rotate(-t.shown.X/1.8),
		Bell=yoke,Clapper=clapper}
	gear(out,"Right",a)
	gear(out,"Left",a-math.pi*.5)
	for _,motor in t.motors do
		if motor.Parent then motor.Transform=out[motor.Name] or CFrame.identity end
	end
end
-- Physics replicates each hinged assembly separately. Render only the visible
-- pieces together locally, leaving the actual masses, hinges and contacts alone.
local legacy={}
local function clearGear(t)
	if not t.folder then return end
	for i,source in t.sources do
		source.Transparency=t.transparency[i]
	end
	t.folder:Destroy()
	t.lastBody,t.lastWheel=nil,nil
	t.folder,t.sources,t.transparency,t.parts,t.poses,t.groups=nil,nil,nil,nil,nil,nil
end
local function watch(model)
	if model:IsDescendantOf(workspace) then legacy[model]={} end
end
tags:GetInstanceAddedSignal("LegacyRodGear"):Connect(watch)
tags:GetInstanceRemovedSignal("LegacyRodGear"):Connect(function(model)
	if legacy[model] then clearGear(legacy[model]) legacy[model]=nil end
end)
for _,model in tags:GetTagged("LegacyRodGear") do watch(model) end

local function bindGear(model,t,axle)
	local groups,sources,transparency,parts={},{},{},{}
	for _,g in model:GetDescendants() do
		local base=g:GetAttribute("RodBase")
		if not base then continue end
		local link=linkData(g)
		link.base,link.crosshead,link.offsets=base,g:GetAttribute("RodSlider"),{}
		table.insert(groups,link)
		for _,p in g:GetDescendants() do
			local offset=p:GetAttribute("RodLocal")
			if not offset then continue end
			table.insert(sources,p)
			link.offsets[#sources]=offset
		end
	end
	-- Streaming may have delivered the axle before the rest of the gear.
	if #sources~=axle:GetAttribute("Parts") then return end
	local folder=Instance.new("Folder")
	folder.Name="LegacyRodVisuals"
	for i,p in sources do
		local copy=p:Clone()
		for _,tag in copy:GetTags() do
			if tag~="RailFineDetail" then copy:RemoveTag(tag) end
		end
		for _,child in copy:GetChildren() do
			if not child:IsA("Decal") and not child:IsA("SurfaceAppearance") and not child:IsA("DataModelMesh") then
				child:Destroy()
			end
		end
		copy.Anchored=true
		copy.LocalTransparencyModifier=0
		copy.CanCollide,copy.CanTouch,copy.CanQuery=false,false,false
		copy.Parent=folder
		parts[i]=copy
		transparency[i]=p.Transparency
	end
	t.basis,t.frame=axle:GetAttribute("Basis"),axle:GetAttribute("Frame")
	t.sources,t.transparency,t.groups=sources,transparency,groups
	t.folder,t.parts,t.poses=folder,parts,table.create(#parts)
	-- RailroadEffects owns LocalTransparencyModifier for fine details.
	-- Hide the originals on this client only and leave distance culling intact.
	for _,p in sources do p.Transparency=1 end
	folder.Parent=workspace
	return true
end
local function renderLegacy(model,t,eye)
	local axle=t.axle
	if not axle or not axle:IsDescendantOf(model) then
		clearGear(t)
		if t.retry and os.clock()<t.retry then return end
		axle=model:FindFirstChild("RodAxle",true)
		t.axle=axle
		if not axle then t.retry=os.clock()+.5 return end
	end
	local driver,proxy=axle.Value,axle.Parent
	if not driver or driver.Anchored or (proxy.Position-eye).Magnitude>(if t.folder then 675 else 650) then
		clearGear(t)
		return
	end
	if not t.folder then
		if t.retry and os.clock()<t.retry then return end
		if not bindGear(model,t,axle) then t.retry=os.clock()+.25 return end
	end
	local body,wheel=proxy.CFrame,driver.CFrame
	for _,p in t.sources do
		if not p:IsDescendantOf(model) then clearGear(t) return end
	end
	if body==t.lastBody and wheel==t.lastWheel then return end
	t.lastBody,t.lastWheel=body,wheel
	local axis=(body*t.frame):VectorToObjectSpace((wheel*t.basis).RightVector)
	local rotation=rotate(math.atan2(axis.Y,axis.X))
	for _,link in t.groups do
		local pose=body*link.base*(if link.crank then rodMotion(link,rotation) else rotation)
		for i,offset in link.offsets do t.poses[i]=pose*offset end
	end
	workspace:BulkMoveTo(t.parts,t.poses,Enum.BulkMoveMode.FireCFrameChanged)
end
run:BindToRenderStep("RailDriveFrames",Enum.RenderPriority.Camera.Value-5,function(dt)
	local camera=workspace.CurrentCamera
	if not camera then return end
	for m,t in active do update(m,t,dt,camera.CFrame.Position) end
	for m,t in legacy do renderLegacy(m,t,camera.CFrame.Position) end
end)
