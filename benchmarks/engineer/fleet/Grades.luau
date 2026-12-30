-- Studio Play Solo, Server. Use disposable copies to set the approach on
-- the siding or main line. Only placement, time and read access to the
-- drive are changed. The server follows real track at 100 ms per step.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
assert(game.PlaceId==5690559708)
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local ss=game.ServerScriptService
local stock=game.ServerStorage.RailroadStock
local fleet=require(ss.RailFleet)
local cars=require(ss.RailCoaches)
local trash={}
local function keep(obj)
	table.insert(trash,obj)
	return obj
end
local drive=keep(ss.RailDrive90:Clone())
drive.Name="MultiTrialDrive"
drive.Source=drive.Source:gsub("local origin=assert%(track.snap%(base,[^\n]+",""):gsub("model:SetAttribute%(\"RailFrames\",#targets%)",[[local sign=model:GetAttribute("Face")
	local x=model:GetAttribute("Left")+(if sign==1 then rearLength else noseLength)
	if model:GetAttribute("AlignRight") then x-=rearLength+noseLength end
	local origin=assert(track.snap((if x< -2000 then Vector3.new(x,28.3448,.404) else Vector3.new(x,1.33,-19.595)),Vector3.xAxis*sign))]])
drive.Parent=ss
local mod=keep(ss.StockEngineer:Clone())
mod.Name="MultiTrialEngineer"
mod.Source=("local clock=100\n"..mod.Source):gsub("script.Parent.RailDrive90","script.Parent.MultiTrialDrive")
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
	local offset=Vector3.new(x-port.Position.X,28.3448+3.94-port.Position.Y,.404-port.Position.Z)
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
local function routeRun(name,dir,origin,length,throttle)
	local m,left,right=coachSet("Half Hourly · Rail Drive",origin)
	local coupler=if dir==1 then right else left
	local a=engine(name,coupler.Position.X+3*dir,dir,dir==-1)
	local impact=couple(a,coupler,-1)
	charge(a,1)
	local lo,hi,slow,fast,gap=0,0,math.huge,0,0
	local braking=false
	local maxTurn,maxShift,axles=0,0,0
	for _,entry in a.group.order do
		local car=entry.car
		assert(#car.frames==3,"missing pivot")
		axles+=car.body:GetAttribute("WheelsetCount") or 0
	end
	assert(axles==30,"Half Hourly axles "..axles)
	local function readTrucks()
		for _,entry in a.group.order do
			local car=entry.car
			for _,g in car.frames do
				if g.root==car.body then continue end
				local delta=car.body.CFrame:ToObjectSpace(g.root.CFrame)
				maxTurn=math.max(maxTurn,math.deg(math.abs(math.atan2(delta.RightVector.Z,delta.RightVector.X))))
				maxShift=math.max(maxShift,math.abs(delta.X-g.offset))
			end
		end
	end
	local frame=a.model.RailEngine
	local start=frame.Position
	local samples={}
	local ref=a.distance
	local gates=0
	local n=0
	local function observe()
		readTrucks()
		local grade=attr(a,"GradeTenths") or 0
		local v=a.speed*MPH
		if not braking and a.distance-ref>200 then
			slow=math.min(slow,v)
			fast=math.max(fast,v)
		end
		lo,hi=math.min(lo,grade),math.max(hi,grade)
		gap=math.max(gap,math.abs((a.back.Position-coupler.Position).Magnitude-1.05))
		assert(attr(a,"Cars")==7 and #a.group.order==7 and not attr(a,"TrainParted"),"parted")
		assert(not attr(a,"RailEnd"),"end at "..tostring(frame.Position))
		if a.distance-ref>=gates then
			table.insert(samples,{d=tenth(a.distance-ref),x=tenth(frame.Position.X),y=tenth(frame.Position.Y),z=tenth(frame.Position.Z),v=tenth(v),grade=grade,time=n/10,psi=attr(a,"BoilerPSI")})
			gates+=250
		end
	end
	a.input(throttle,1,0,true,false,false,true)
	repeat
		tick(a,5)
		n+=5
		observe()
		if n%60==0 then task.wait() end
		assert(n<=3000,"stalled "..tostring(frame.Position).." "..tostring(a.speed))
	until a.distance-ref>=length
	braking=true
	local at=a.distance
	a.input(0,1,1,true,false,false,true)
	repeat
		tick(a,5)
		n+=5
		observe()
		assert(a.distance-at<1800,"failed to stop")
	until a.speed==0
	local finish=frame.Position
	local result={name=name,dir=dir,minGrade=lo,maxGrade=hi,slow=tenth(slow),fast=tenth(fast),gap=gap,
		dy=tenth(finish.Y-start.Y),dz=tenth(finish.Z-start.Z),stop=tenth((a.distance-at)*(56/12)/6.4),samples=samples}
	assert(gap<.14 and lo<=(if dir==1 then -15 else -3),"outbound grade or gap "..name.." "..lo.." "..gap)
	if dir==-1 then assert(math.abs(result.dz)>490,"curve") end
	a.input(0,-1,0,true,false,false,true)
	tick(a,120)
	assert(not attr(a,"PowerLocked"),"release after descent")
	a.input(.875,-1,0,true,false,false,true)
	local highest,dist=0,0
	local restart=a.distance
	local climb={}
	n=0
	local gate=0
	repeat
		tick(a,5)
		n+=5
		readTrucks()
		local v=-a.speed*MPH
		local grade=attr(a,"GradeTenths")
		highest=math.max(highest,grade)
		dist=restart-a.distance
		gap=math.max(gap,math.abs((a.back.Position-coupler.Position).Magnitude-1.05))
		assert(not attr(a,"RailEnd") and not attr(a,"TrainParted") and #a.group.order==7,"return lost cars")
		if dist>=gate then
			table.insert(climb,{d=tenth(dist),v=tenth(v),grade=grade,time=n/10,x=tenth(frame.Position.X),y=tenth(frame.Position.Y),psi=attr(a,"BoilerPSI")})
			gate+=250
		end
		if n%60==0 then task.wait() end
		assert(n<=3600,"stalled reverse "..name.." "..v.." "..tostring(frame.Position))
	until a.distance<=ref+120
	assert(highest>=(if dir==1 then 15 else 3) and gap<.15,"return grade or gap "..highest.." "..gap)
	assert(math.abs(frame.Position.Y-start.Y)<.25 and a.speed<0,"ascent "..name)
	result.climb,result.maxGrade,result.gap=climb,highest,gap
	result.truckYawDegrees,result.pivotError,result.axles=maxTurn,maxShift,axles
	if dir==-1 then assert(maxTurn>.25,"trucks did not turn "..maxTurn) end
	assert(maxTurn<15 and maxShift<1.5,"pivot drift "..maxTurn.." "..maxShift)
	a.input(0,-1,1,true,false,true,true)
	tick(a,460)
	assert(a.speed==0 and attr(a,"CarCylinderPSI")==77,"return stop")
	m:Destroy()
	a.model:Destroy()
	task.wait(.1)
	return result
end
local function run()
	local t={}
	for i,args in {
		{"N&W 475 (2020-2021)",1,-5250,2450,.375},
		{"SRC 89",-1,-8220,1950,.5},
		{"Strasburg Mavis",1,-5450,2750,.5}
	} do
		t[i]=routeRun(table.unpack(args))
	end
	return t
end
local ok,result=xpcall(run,debug.traceback)
for _,o in trash do o:Destroy() end
if not ok then error(result) end
return game.HttpService:JSONEncode(result)
