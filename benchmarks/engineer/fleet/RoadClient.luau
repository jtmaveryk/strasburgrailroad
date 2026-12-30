-- Play Solo client, with RoadPrepare running on Server. All power, whistle,
-- startup and brake changes below use the installed seat RemoteEvent.
local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsRunning() and rs:IsStudio() and rs:IsClient())
local pl=game.Players.LocalPlayer
local event=assert(game.ReplicatedStorage:WaitForChild("FleetRoad",6))
local function drive(key,id)
	local gui=assert(pl.PlayerGui:WaitForChild("Car",5),"cab")
	local s=assert(gui.Frame:WaitForChild("Seat",3).Value,"cab seat")
	assert(s:GetAttribute("TrainId")==key and pl.Character.Humanoid.SeatPart==s,"seat mismatch")
	local m=s
	repeat m=m.Parent until m.Parent==workspace
	assert(m:GetAttribute("StockId")==id,"stock")
	local root=m.RailEngine
	local p=s.Parent.GOING
	local function a(name) return s:GetAttribute(name) end
	local function packet(t) s.Controller:FireServer(t) end
	local function start(k,v) packet({Start=k,Value=v}) end
	local function act(k,v) packet({Action=k,Value=v}) end
	local function signal(k,down) packet({Signal=k,Down=down}) end
	local function waitFor(fn,limit,label)
		local at=os.clock()
		repeat
			assert(s.Parent and s.Occupant==pl.Character.Humanoid,"driver left")
			if fn() then return end
			task.wait(.04)
		until os.clock()-at>limit
		error(label.." at "..(a("RailSpeed") or 0).." studs/s")
	end
	local function round(x) return math.round(x*100)*.01 end
	local function mph() return (a("RailSpeed") or 0)*56/12/6.4*3600/5280 end
	local t=os.clock()
	local diesel=a("Diesel")
	local r={id=id,diesel=diesel,key=key}
	local startFrame=root.CFrame
	local function feet() return round(startFrame:PointToObjectSpace(root.Position).X*56/12/6.4) end
	assert(not a("Ready") and not a("RequiresHelper") and mph()==0,"must begin cold")
	local motors={}
	local function pose(j) return (j.Part0.CFrame*j.C0):ToObjectSpace(j.Part1.CFrame*j.C1) end
	for _,j in m:GetDescendants() do
		if j:IsA("Motor6D") and j:GetAttribute("Radius") then motors[j]=pose(j) end
	end
	r.joints=0
	for _ in motors do r.joints+=1 end
	assert(r.joints>0,"no running gear")
	start("Fire")
	if not diesel then
		waitFor(function() return (a("BoilerPSI") or 0)>=20 end,14,"fire")
		start("Blower")
		waitFor(function() return (a("BoilerPSI") or 0)>=70 end,18,"blower")
		start("Pump")
	end
	waitFor(function() return a("Ready") end,42,"charge")
	r.ready=round(os.clock()-t)
	r.boiler,r.air=a("BoilerPSI"),a("AirPSI")
	assert(r.air>=90 and (diesel or r.boiler>=a("ReadyPSI")),"premature ready")
	if diesel then
		assert(not r.boiler and a("EngineRunning") and a("EngineRPM")>0,"idle")
		local panel=gui.RunningGear
		panel.Visible=true
		waitFor(function() return panel.MotorLoad.Text~="" end,3,"motor readout")
		local mode=if a("ReducedField")~=nil then "Full field" else "Series"
		r.motor=panel.MotorLoad.Text
		assert(r.motor:find(mode,1,true) and panel.MotorLoad.TextFits and panel.Refuel.Text=="Refuel","motor instruments")
		r.idleFuel=a("FuelGPH")
		assert(r.idleFuel>0 and a("FuelGallons")>0,"idle burn")
	end
	act("SetDirection",1)
	act("Power",1)
	signal("H",true)
	signal("B",true)
	waitFor(function() return a("WhistleActive") and a("BellActive") and a("Direction")==1 end,3,"controls")
	task.wait(.27)
	assert(a("Regulator")==0 and mph()==0,"power against brakes")
	local whistle=p.WhistleMouth:FindFirstChild("SteamWhistle")
	waitFor(function() return whistle.IsPlaying and whistle.Volume>.01 end,3,"whistle")
	assert(whistle.IsReady,"unloaded signal")
	r.horn=true
	signal("H",false)
	signal("B",false)
	act("Brake",0)
	waitFor(function() return not a("PowerLocked") and a("BrakePipePSI")==90 and a("CylinderPSI")==0 end,10,"release")
	assert(not a("WhistleActive") and not a("BellActive"),"stuck signal")
	if not diesel then
		start("Cutoff",1)
		waitFor(function() return a("CutoffPct")==75 and not a("AutoGear") end,4,"full forward")
		start("Drain")
		waitFor(function() return a("Drain") end,2,"drain")
	end
	act("Power",.625)
	waitFor(function() return mph()>=5 end,13,"forward")
	r.fwd,r.force,r.rpm=round(mph()),a("RimForceLbf"),a("EngineRPM")
	assert(a("Regulator")==5 and r.force>0,"missing traction")
	if diesel then
		r.loadedFuel=a("FuelGPH")
		assert(r.loadedFuel>r.idleFuel and not a("RefilledAt"),"diesel load")
		start("Refill",true)
	end
	act("SetDirection",0)
	local moved={}
	for _=1,14 do
		rs.PostSimulation:Wait()
		for j,initial in motors do
			if moved[j] then continue end
			local delta=initial:ToObjectSpace(pose(j))
			local _,angle=delta:ToAxisAngle()
			if math.abs(angle)>.0015 or delta.Position.Magnitude>.002 then moved[j]=true end
		end
	end
	r.static={}
	for j in motors do
		if not moved[j] then table.insert(r.static,j.Name) end
	end
	assert(a("Direction")==1 and feet()>0,"moving reversal")
	-- Measure each visible wheel independently of the odometer. Unwrap
	-- the axle angle between samples, then compare the signed tread arc
	-- with the displayed engine travel on the straight. Full reversing
	-- gear is used for the two steam measurements.
	local function compareWheels(direction)
		local function angle(j)
			local x=pose(j).RightVector
			return -math.atan2(x.Y,x.X)
		end
		local axles,lead={},nil
		for joint in motors do
			if joint.Name~="Driver" and joint.Name~="RailAxle" then continue end
			local axle={motor=joint,radius=joint:GetAttribute("Radius"),last=angle(joint),arc=0}
			table.insert(axles,axle)
			if joint.Name=="Driver" then lead=axle end
		end
		assert(lead,"no driving axle")
		local first=root.CFrame
		local samples,slip,largest=0,0,0
		local function update()
			samples+=1
			if a("Slipping") then slip+=1 end
			for _,b in axles do
				local current=angle(b.motor)
				local diff=current-b.last
				b.last=current
				local delta=math.atan2(math.sin(diff),math.cos(diff))
				b.arc+=delta
				largest=math.max(largest,math.abs(delta))
			end
			return direction*lead.arc/(math.pi*2)
		end
		local function read()
			local studs=first:PointToObjectSpace(root.Position).X
			local radii={}
			for _,b in axles do
				table.insert(radii,{if b.motor.Name=="Driver" then "D" else "W",
					math.round(b.radius*10000)/10000,math.round(b.arc*10000)/10000,
					math.round(b.radius*b.arc*10000)/10000})
			end
			table.sort(radii,function(a,b) return if a[1]==b[1] then a[2]<b[2] else a[1]<b[1] end)
			return {studs=math.round(studs*10000)/10000,samples=samples,slip=slip,maxStep=round(largest),wheels=radii}
		end
		return update,read
	end
	local function measureDiesel(direction)
		act("Power",.125)
		local update,read=compareWheels(direction)
		local begin=os.clock()
		repeat
			rs.PostSimulation:Wait()
			assert(os.clock()-begin<12 and mph()*direction>2 and s.Parent,"diesel roll")
		until update()>=3.12
		return read()
	end
	local function measure(direction)
		act("Power",.125)
		local update,read=compareWheels(direction)
		-- Stem indices in the serialized group order, same pins as
		-- tools/valves/verify.py. Read the actual linked parts, independent
		-- of which set of coefficients the renderer chose for this frame.
		local stems={
			["M"]={1,14},
			["J"]={7,16},
			["D16sb"]={8,17},
			["K4s"]={6,11},
			["Atlantic"]={1,13},
			["E7s"]={1,13},
			["A5s"]={3,17},
			["A4b"]={6,12},
			["O-9-a"]={1,10},
			["E-10-a"]={3,16},
			["Porter"]={1,12},
		}
		local target=stems[m:GetAttribute("ValvePattern") or m:GetAttribute("RailCalibration")]
		local bars={}
		for j in motors do
			local index=j:GetAttribute("ValveIndex")
			if target and index then
				for side,k in target do
					if k==index then bars[side]={joint=j,lo=math.huge,hi=-math.huge} end
				end
			end
		end
		assert(target and bars[1] and bars[2] or not target and m:GetAttribute("RailCalibration")=="Lady","missing valve stems")
		local clips={}
		for _,o in p.EngineerStack:GetChildren() do
			if o:IsA("AudioPlayer") and (o.Name:match("^No90Slow%d$") or o.Name:match("^No90Power%d$")) then
				table.insert(clips,{player=o,index=tonumber(o.Name:sub(-1)),playing=o.IsPlaying})
			end
		end
		assert(#clips==8,"missing chuff bank")
		local first,last,previous
		local advances,beats,missed,frames,delay=0,0,0,0,0
		local begin=os.clock()
		while advances<3.12 do
			local dt=rs.PostSimulation:Wait()
			delay=math.max(delay,dt)
			assert(os.clock()-begin<15 and mph()*direction>2 and s.Parent,"no movement")
			frames+=1
			advances=update()
			assert(a("Direction")==direction and a("CutoffPct")==75,"full gear")
			for _,b in bars do
				local x=pose(b.joint).Position.X
				b.lo,b.hi=math.min(b.lo,x),math.max(b.hi,x)
			end
			for _,c in clips do
				local playing=c.player.IsPlaying
				if playing and not c.playing and c.player.Volume>0 and c.index~=previous then
					if previous and c.index~=previous%4+1 then missed+=1 end
					beats+=1
					if not first then first=advances end
					last,previous=advances,c.index
				end
				c.playing=playing
			end
		end
		local span=(last or 0)-(first or 0)
		local stroke={}
		for i,b in bars do stroke[i]=math.round((b.hi-b.lo)*8750)/1000 end
		return read(),{stemIn=stroke,onsets=beats,turns=round(advances),span=round(span),frames=frames,missed=missed,
			beatsPerTurn=if span>0 then round((beats-1)/span) else 0,maxStep=round(delay),endMPH=round(mph())}
	end
	if diesel then r.rollForward=measureDiesel(1) else r.rollForward,r.cadence=measure(1) end
	r.approach=round(mph())
	r.before=feet()
	act("Brake",1)
	waitFor(function() return mph()==0 and a("CylinderPSI")==64 and a("BrakePipePSI")==64 end,22,"service")
	task.wait(.32)
	r.after=feet()
	assert(r.after>r.before and not a("Emergency") and a("Regulator")==0,"service travel")
	act("SetDirection",0)
	act("Brake",0)
	waitFor(function() return not a("PowerLocked") and a("Direction")==-1 and a("BrakePipePSI")==90 and a("CylinderPSI")==0 end,12,"change ends")
	act("Power",.5)
	waitFor(function() return mph()<=-5 end,14,"reverse")
	r.reverse=round(mph())
	if diesel then r.rollReverse=measureDiesel(-1) else r.rollReverse,r.backwards=measure(-1) end
	act("Emergency")
	waitFor(function() return a("Emergency") end,3,"dump")
	act("Release")
	task.wait(.25)
	assert(a("Emergency") and a("Regulator")==0,"moving release")
	waitFor(function() return a("CylinderPSI")==77 end,7,"emergency peak")
	r.emergency=a("CylinderPSI")
	waitFor(function() return mph()==0 and a("BrakePipePSI")==0 and a("CylinderPSI")>=68 end,20,"emergency stop")
	task.wait(.28)
	r.endFeet=feet()
	assert(r.endFeet<r.after and not a("RailEnd"),"reverse travel")
	if diesel then
		assert(not a("RefilledAt"),"accepted refill on the move")
		start("Refill",true)
		waitFor(function() return a("RefilledAt") and a("FuelGallons")==a("FuelCapacityGal") end,3,"refuel")
		waitFor(function() return gui.RunningGear.Refuel.Text=="Filled" end,2,"refuel confirmation")
		r.tank=a("FuelGallons")
	end
	r.service=64
	r.stopped=a("CylinderPSI")
	r.duration=round(os.clock()-t)
	return r
end
event.OnClientInvoke=function(key,id)
	local ok,row=pcall(drive,key,id)
	return if ok then row else {id=id,error=tostring(row)}
end
return "Road client ready"
