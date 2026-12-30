-- Studio Play Solo, Server. Use disposable copies to set the approach on
-- the siding or main line. Only placement, time and read access to the
-- drive are changed. The server follows real track at 100 ms per step.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
assert(game.PlaceId==5690559708)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local ss=game.ServerScriptService
local stock=game.ServerStorage.RailroadStock
local out=game.ServerStorage:FindFirstChild("LineProgress")
local fleet=require(ss.RailFleet)
local cars=require(ss.RailCoaches)
local trash={}
local function keep(obj)
	table.insert(trash,obj)
	return obj
end
local drive=keep(ss.RailDrive90:Clone())
drive.Name="LineTrialDrive"
drive.Source=drive.Source:gsub("local origin=assert%(track.snap%(base,[^\n]+",""):gsub("model:SetAttribute%(\"RailFrames\",#targets%)",[[model:SetAttribute("RailFrames",#targets)
	local sign=model:GetAttribute("Face")
	local x=model:GetAttribute("Left")+(if sign==1 then rearLength else noseLength)
	if model:GetAttribute("AlignRight") then x-=rearLength+noseLength end
	local origin=assert(track.snap((if x< -2200 then Vector3.new(x,28.3448,.404) else Vector3.new(x,1.33,.404)),Vector3.xAxis*sign))]])
drive.Parent=ss
local mod=keep(ss.StockEngineer:Clone())
mod.Name="LineTrialEngineer"
mod.Source=("local clock=100\n"..mod.Source):gsub("script.Parent.RailDrive90","script.Parent.LineTrialDrive")
	:gsub("os.clock%(%)","clock"):gsub("RunService.Heartbeat:Connect%(function%(dt%)","(function(fn) rail.heartbeat=fn return {Disconnect=function() rail.heartbeat=nil end} end)(function(dt)")
	:gsub("return update,function","rail.step=function(dt) clock+=dt rail.heartbeat(dt) end return update,rail,function")
mod.Source=mod.Source:gsub("return performance.display%(rail,seat,spec%)","local inert,start=performance.display(rail,seat,spec) return inert,rail,start")
mod.Parent=ss
local engineer=require(mod)
local function engine(name,left,face,alignRight)
	local m=keep((if typeof(name)=="Instance" then name else stock[name]):Clone())
	assert(require(ss.RailProfiles)[m:GetAttribute("StockId")].weight,"unrated equipment")
	if not m:GetAttribute("RailDrive") then fleet.prepare(m) end
	m:SetAttribute("Left",left)
	m:SetAttribute("AlignRight",alignRight==true)
	m:SetAttribute("Face",face or 1)
	local seat=m:FindFirstChild("Drive",true)
	local update,d,start=engineer.bind(m,seat,seat.Parent.GOING)
	d.input,d.startup,d.seat=update,start,seat
	update(0,0,1,false,false,false,false)
	m.Parent=workspace
	task.wait(.1)
	return d
end
local function tick(d,n)
	for i=1,n do
		d.step(.1)
		if i%40==0 then task.wait() end
	end
end
local function approach(d,count)
	for _=1,50 do
		assert(d:move(2,2,.1),"blocked "..d.distance)
		if #d.group.engines==count then break end
	end
	assert(#d.group.engines==count,"failed contact "..d.distance)
	assert(d:move(0,0,.1))
end
local function cut(a,b)
	assert(a.RopeConstraint.Attachment1==b.Attachment)
	cars.release(a,b)
	a.RopeConstraint.Attachment1=a.Attachment
	b.RopeConstraint.Attachment1=b.Attachment
	task.wait()
end
local function attr(d,name) return d.seat:GetAttribute(name) end
local function coachSet(name,x)
	local m=keep(stock[name]:Clone())
	local port=assert(m:FindFirstChild("Connect",true))
	local offset=Vector3.new(x-port.Position.X,1.33+3.94-port.Position.Y,.404-port.Position.Z)
	m:PivotTo(m:GetPivot()+offset)
	cars.assemble(m)
	m.Parent=workspace
	task.wait(.15)
	local a,b
	for _,p in m:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("GuidedCoach") and p.RopeConstraint.Attachment1==p.Attachment then
			if not a or a.Position.X>p.Position.X then a=p end
			if not b or b.Position.X<p.Position.X then b=p end
		end
	end
	assert(a and b and a~=b,"two car ends")
	return m,a,b
end
local function couple(a,q,dir)
	local p=if dir==1 then a.front else a.back
	for _=1,80 do
		assert(a:move(dir*2,dir*2,.1),"blocked at "..a.distance)
		if p.RopeConstraint.Attachment1==q.Attachment then break end
	end
	assert(p.RopeConstraint.Attachment1==q.Attachment,"no coupling "..tostring(p.Position).." "..tostring(q.Position))
	local pickup=math.abs(a.speed)
	assert(a:move(0,0,.1))
	return pickup
end
local function charge(a,dir)
	a.input(0,0,1,true,false,false,true)
	a.startup("Fire")
	tick(a,65)
	a.startup("Blower")
	tick(a,120)
	a.startup("Pump")
	tick(a,300)
	assert(attr(a,"Ready"),"cold "..a.model.Name)
	a.input(0,dir,0,true,false,false,true)
	tick(a,105)
	assert(attr(a,"BrakePipePSI")==90 and not attr(a,"PowerLocked"),"release")
end
local MPH=56/12/6.4*3600/5280
local function tenth(n) return math.round(n*10)/10 end
-- Use the available main line between the platform and far yard with
-- the default switches. Run tender first with seven coupled coaches,
-- stop in full service, then return cab first with the same consist.
local event=assert(game.ReplicatedStorage:FindFirstChild("FleetLatch"))
local player=assert(game.Players:GetPlayers()[1])
local focus=player.ReplicationFocus
local function sampleLatch(row,pair,index,drive)
	local p,q=pair[1],pair[2]
	-- Hold the simulated clock and stop client extrapolation at the
	-- sample. Only StockControls' coupler setup is needed on these clones.
	local buffers={}
	for _,port in pair do
		-- A coach end can be welded to a truck. Every coach frame
		-- extrapolates from the body, even for truck-mounted couplers.
		local speed=if port:GetAttribute("GuidedEngine") then drive.seat else port.AssemblyRootPart.Parent.RailBody
		buffers[speed]=speed:GetAttribute("RailSpeed")
		speed:SetAttribute("RailSpeed",0)
		port.RopeConstraint.Visible=false
		local ref=port:FindFirstChild("StaticCasting")
		if ref and ref.Value then
			ref.Value.Transparency=1
			ref.Value.CanQuery=false
		end
		port:AddTag("MovingCoupler")
	end
	player.ReplicationFocus=p
	p:SetAttribute("TrialLatch",row.id)
	player:RequestStreamAroundAsync(p.Position,5)
	task.wait(.17)
	local r=event:InvokeClient(player,row.id,index)
	p:SetAttribute("TrialLatch",nil)
	for root,value in buffers do root:SetAttribute("RailSpeed",value) end
	player.ReplicationFocus=focus
	assert(r and not r.error,(r and r.error) or "no client")
	assert(not r.oneSided,"one-sided client reference "..row.id.." pair "..index)
	table.insert(row.couplers,r)
	assert(r.closure<.012 and r.jaw<.012 and r.rotation<.003,"knuckle pose "..game.HttpService:JSONEncode(r))
	assert(r.travel<.21 and r.alignment<.015,"coupler seat "..game.HttpService:JSONEncode(r))
end
local casting=game.StarterPlayer.StarterPlayerScripts.CouplerMotion.Head
local reach=(casting.Size.Z*.5+casting:GetAttribute("Offset").Z+.088)*(14+17/64)*6.4/56.5/2.02
local function bearing(port)
	local face=port.Attachment
	local axis=port.CFrame.ZVector*math.sign(face.Position.Z)
	local length=reach*(port:GetAttribute("CastingScale") or 1)
	return face.WorldPosition-axis*length,length,axis
end
local function trip(template)
	local m,left,right=coachSet("Half Hourly · Rail Drive",491)
	local a=engine(template,left.Position.X-3,1,true)
	local id=a.model:GetAttribute("StockId")
	local frame=a.model.RailEngine
	couple(a,left,1)
	charge(a,-1)
	local start,base=frame.Position,a.distance
	local row={id=id,couplers={},lb=attr(a,"TrainWeightLb"),maxGap=0,largestError=0,maxStroke=0,maxYaw=0,axial=0,frames=0,axles=0,readings=0}
	local spec=require(ss.RailProfiles)[id]
	assert(row.lb==spec.weight+602000,id.." weight")
	local pairs={{a.front,left}}
	local prior=left
	for _,item in a.group.order do
		local car=item.car
		row.frames+=#car.frames-1
		row.axles+=car.body:GetAttribute("WheelsetCount") or 0
		local far=if prior==car.front then car.back else car.front
		assert(far~=prior and (prior==car.front or prior==car.back),"car order")
		if far~=right then
			local nextPort=far.RopeConstraint.Attachment1.Parent
			table.insert(pairs,{far,nextPort})
			prior=nextPort
		end
	end
	assert(#pairs==7 and row.frames==14 and row.axles==30,"missing frame or axle")
	local function check()
		assert(not attr(a,"RailEnd") and not attr(a,"TrainParted") and not attr(a,"YardHold"),"lost route "..tostring(frame.Position))
		assert(attr(a,"Ready") and attr(a,"Cars")==7 and #a.group.order==7,"lost consist")
		for index,pair in pairs do
			local p,q=pair[1],pair[2]
			assert(p.RopeConstraint.Attachment1==q.Attachment and q.RopeConstraint.Attachment1==p.Attachment,"unlatched")
			local dist=(p.Position-q.Position).Magnitude
			-- Rigid overhangs on a curve displace the draw pockets laterally.
			-- Inspect the longitudinal distance and the shank travel separately.
			local l,l1,x=bearing(p)
			local r,l2,y=bearing(q)
			local diff=r-l
			local axis=diff.Unit
			local stroke=math.abs(diff.Magnitude-l1-l2)*.5
			local yaw=math.deg(math.acos(math.clamp(math.min(axis:Dot(x),-axis:Dot(y)),-1,1)))
			local axial=math.abs((q.Position-p.Position):Dot((x-y).Unit)-1.05)
			if yaw>row.maxYaw then
				row.pair=index
				row.at=tenth(a.distance)
			end
			row.axial=math.max(row.axial,axial)
			row.maxStroke=math.max(row.maxStroke,stroke)
			row.maxYaw=math.max(row.maxYaw,yaw)
			row.maxGap=math.max(row.maxGap,dist)
			row.largestError=math.max(row.largestError,math.abs(dist-1.05))
		end
		row.readings+=1
	end
	local function leg(dir)
		local brake=0
		local t=0
		local data={min=0,max=0,top=0,minimumAir=200,maximumAir=0,minimumBoiler=350,maximumBoiler=0}
		local initial=a.distance
		local trace={}
		local gate=0
		local function advance()
			t+=.5
			tick(a,5)
			check()
			local mph=a.speed*MPH*dir
			local grade=attr(a,"GradeTenths")/10
			local air=attr(a,"AirPSI")
			data.maximumAir=math.max(data.maximumAir,air)
			data.minimumAir=math.min(data.minimumAir,air)
			if not spec.hp then
				data.minimumBoiler=math.min(data.minimumBoiler,attr(a,"BoilerPSI"))
				data.maximumBoiler=math.max(data.maximumBoiler,attr(a,"BoilerPSI"))
			end
			data.min,data.max=math.min(data.min,grade),math.max(data.max,grade)
			data.top=math.max(data.top,tenth(mph))
			if (a.distance-initial)*dir>=gate then
				local p=frame.Position
				table.insert(trace,{
					math.round(p.X),tenth(p.Y),math.round(p.Z),tenth(mph),grade,t,
					air,attr(a,"BoilerPSI") or attr(a,"EngineRPM"),attr(a,"RimForceLbf"),attr(a,"CylinderPSI"),
					tenth(math.abs(a.distance-initial)),attr(a,"Regulator"),
				})
				gate+=250
			end
			if dir<0 then
				-- Sample the engine and first coach at the crossover, as
				-- well as the two coaches with the largest change in length.
				if #row.couplers==0 and a.distance<=-24944 then sampleLatch(row,pairs[7],7,a) end
				if #row.couplers==1 and a.distance<=-26060 then sampleLatch(row,pairs[1],1,a) end
			end
			if t%12==0 then task.wait() end
			if t%30==0 and out then out:SetAttribute("Position",math.round(a.distance)) end
			assert(t<2300,"stalled "..tostring(frame.Position).." "..tostring(mph))
		end
		repeat
			local speed=dir*a.speed*MPH
			local notch=if speed<12 then 8 elseif speed<14 then 5 elseif speed<14.9 then 3 elseif speed<15.2 then 1 else 0
			if speed>16.7 then brake=.25 elseif speed<14 then brake=0 end
			a.input(if brake==0 then notch/8 else 0,dir,brake,true,false,false,true)
			advance()
		until (if dir<0 then base-a.distance>=26300 else a.distance>=base-200)
		local mark=a.distance
		data.approach=tenth(dir*a.speed*MPH)
		a.input(0,dir,1,true,false,false,true)
		repeat advance() until a.speed==0
		data.stopFeet=tenth(math.abs(a.distance-mark)*56/12/6.4)
		data.studs=tenth(math.abs(a.distance-initial))
		data.time=t
		data.x,data.y,data.z=tenth(frame.Position.X),tenth(frame.Position.Y),tenth(frame.Position.Z)
		data.water,data.coal=attr(a,"WaterGallons"),attr(a,"CoalPounds")
		data.fuel=attr(a,"FuelGallons")
		if spec.hp then
			assert(data.fuel>0 and data.fuel<(if dir<0 then spec.tankGal else row.outbound.fuel),"diesel use")
			data.minimumBoiler,data.maximumBoiler=nil,nil
		end
		assert(#trace>100,"incomplete trace")
		data.trace=trace
		assert(data.top<=20 and data.minimumAir>=85 and data.studs>25000,"invalid travel")
		assert(data.stopFeet>0 and data.stopFeet<420 and attr(a,"CylinderPSI")==64,"full service")
		assert(not spec.psi or data.maximumBoiler<=spec.psi,"pressure")
		return data
	end
	row.outbound=leg(-1)
	a.input(0,1,0,true,false,false,true)
	tick(a,190)
	assert(not attr(a,"PowerLocked") and attr(a,"AuxiliaryPSI")==90,"turnaround")
	row.home=leg(1)
	row.returnError=tenth((frame.Position-start).Magnitude)
	assert(row.outbound.max>=1.5 and row.home.min<=-1.5 and row.outbound.z>8300 and row.returnError<400,"route")
	assert(row.axial<.18,"longitudinal error "..row.axial)
	assert(row.maxStroke<.2,"shank travel "..row.maxStroke)
	assert(row.maxYaw<20,"shank angle "..row.maxYaw)
	a.model:Destroy()
	m:Destroy()
	task.wait(.12)
	return row
end
local function run()
	local byID={}
	for _,ref in workspace.Spawners:GetDescendants() do
		if ref:IsA("ObjectValue") and ref.Name=="Model" and ref.Value and ref.Value.Parent==stock then
			local id=ref.Value:GetAttribute("StockId")
			local spec=require(ss.RailProfiles)[id]
			if spec and spec.weight and not spec.replica then byID[id]=ref.Value end
		end
	end
	local rows={}
	local count=0
	for _ in byID do count+=1 end
	assert(count==58,"unexpected powered roster")
	for _,id in {1,41,53,76,62,31,49,94,59,50,51,52,54,77,47,27,65,42,66,2,3,21,22,23,24,25,30,34,35,36,37,38,39,40,43,48,63,64,67,68,69,70,71,72,73,74,75,78,79,85,86,91,96,97,99,100,101,93} do
		local key=string.format("stock-%03d",id)
		if out then out:SetAttribute("At",key) end
		local row=trip(assert(byID[key]))
		-- Keep large traces separate from the compact summary when
		-- recording to a temporary ServerStorage.LineProgress folder.
		if out then
			local log=Instance.new("StringValue")
			log.Name=key
			log.Value=game.HttpService:JSONEncode({outbound=row.outbound.trace,home=row.home.trace})
			log.Parent=out
			row.outbound.trace,row.home.trace=nil,nil
		end
		table.insert(rows,row)
	end
	assert(#rows==count,"missing trip")
	return rows
end
local ok,result=xpcall(run,debug.traceback)
for _,o in trash do o:Destroy() end
player.ReplicationFocus=focus
event:InvokeClient(player,"restore")
event:Destroy()
if not ok then error(result) end
return game.HttpService:JSONEncode(result)
