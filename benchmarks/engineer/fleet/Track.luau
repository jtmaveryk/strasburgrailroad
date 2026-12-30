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
local function passive(name,lead,face)
	local a=engine(lead,-7900)
	local b=engine(name,a.front.Position.X+3,face)
	local q=if face==1 then b.back else b.front
	b.model:SetAttribute("PowerMultiplier",10)
	b.input(1,1,0,true,false,false,true)
	b.startup("Fire")
	assert(not b:move(8,8,.1) and b.distance==0 and not attr(b,"HelperConnected"),"self propelled")
	local pickup=couple(a,q,1)
	assert(b.group.lead==a and #a.group.engines==2 and attr(b,"HelperConnected"),"no helper")
	charge(a,1)
	b.input(1,-1,0,true,false,false,true)
	assert(attr(a,"Regulator")==0 and attr(b,"Regulator")==0,"replica commandeered helper")
	a.input(.75,1,0,true,false,false,true)
	tick(a,180)
	local y=b.distance
	local od=b.model.RailEngine:GetAttribute("Odometer")
	local speed=tenth(a.speed*MPH)
	local gap=(a.front.Position-q.Position).Magnitude
	assert(a.speed>0 and speed<=20 and b.speed==a.speed*face and math.abs(y)>5,"tow failed")
	assert(math.abs(od.Y-od.X)<.01,"trailing wheels")
	assert(attr(b,"AirPSI")>=89 and attr(b,"BrakePipePSI")==90 and attr(b,"RimForceLbf")==0,"air or force")
	assert(attr(a,"Engines")==1 and attr(a,"Cars")==1,"count")
	assert(math.abs(gap-1.05)<.1,"coupled gap")
	a.input(0,1,1,true,false,false,true)
	tick(a,260)
	assert(b.speed==0 and attr(b,"CylinderPSI")==64,"towed service")
	a.input(0,-1,0,true,false,false,true)
	tick(a,110)
	a.input(.5,-1,0,true,false,false,true)
	tick(a,90)
	assert(a.speed<0 and b.speed==a.speed*face and math.abs(b.distance-y)>1,"tow reverse")
	a.input(0,-1,1,true,false,true,true)
	tick(a,180)
	assert(a.speed==0 and b.speed==0 and attr(b,"CylinderPSI")==77,"towed emergency")
	if face==-1 then
		a.model:Destroy()
		task.wait(.2)
	else
		cut(a.front,q)
	end
	local pos=b.model.RailEngine.Position
	assert(#b.group.engines==1 and not attr(b,"HelperConnected") and attr(b,"AirPSI")==0,"parted")
	b.command(1,1,0,true,false)
	assert(not b:move(10,10,.1) and not b.ready() and b.speed==0 and (b.model.RailEngine.Position-pos).Magnitude<.01,"parted traction")
	local report={unit=name,helper=lead,face=face,speed=speed,gap=gap,travel=tenth(y),contact=pickup}
	b.model:Destroy()
	a.model:Destroy()
	task.wait()
	return report
end
local function tow()
	return {passive("Dummy Thomas","Strasburg Mavis",1),passive("Percy","Strasburg Thomas",1),
		passive("Dummy Thomas","N&W 475 (2020-2021)",-1),passive("Percy","SRC 33",-1)}
end
local function compare()
	local output={}
	for _,name in {"solo","SRC 33","N&W 475 (2020-2021)"} do
		local m,left,right=coachSet("Hourly · Rail Drive",-7980)
		local a=engine("SRC 33",right.Position.X+3)
		couple(a,right,-1)
		local b
		if name~="solo" then
			b=engine(name,a.front.Position.X+3)
			couple(a,b.back,1)
		end
		charge(a,1)
		a.input(.625,1,0,true,false,false,true)
		local row={}
		for _,n in {8,20,35,55,80} do
			tick(a,10*(n-(row.prev or 0)))
			table.insert(row,tenth(a.speed*MPH))
			row.prev=n
			assert(a.speed>0 and attr(a,"Cars")==9,"stopped at "..n.." "..a.distance)
		end
		row.prev=nil
		a.input(0,1,1,true,false,false,true)
		tick(a,400)
		assert(a.speed==0 and not attr(a,"RailEnd") and attr(a,"CarCylinderPSI")==64,"brake")
		table.insert(output,{name=name,speed=row,weight=attr(a,"TrainWeightLb")})
		a.model:Destroy()
		if b then b.model:Destroy() end
		m:Destroy()
		task.wait(.1)
	end
	return output
end
local function triple(name)
	local a=engine("SRC 33",-150)
	local b=engine("N&W 475 (2020-2021)",a.front.Position.X+3)
	local c=engine(name,b.front.Position.X+3,-1)
	approach(a,2)
	approach(a,3)
	assert(c.sign==-1 and b.sign==1)
	local result={}
	a.input(0,0,1,true,false,false,true)
	a.startup("Fire")
	tick(a,160)
	assert(attr(a,"Ready") and not attr(c,"Ready"),"cold helper")
	result.cold=attr(a,"EnginesReady")
	tick(a,210)
	for _,d in {a,b,c} do assert(attr(d,"Ready"),d.model.Name.." cold "..tostring(attr(d,"BoilerPSI")).." "..tostring(attr(d,"AirPSI"))) end
	a.input(0,1,0,true,false,false,true)
	tick(a,90)
	a.input(.5,1,0,true,false,false,true)
	tick(a,40)
	result.speed=a.speed
	result.effort={}
	assert(attr(a,"LimitMPH")==attr(c,"LimitMPH"))
	assert(a.speed>0 and c.speed==-a.speed and b.speed==a.speed,"speed")
	for _,d in {a,b,c} do
		assert(attr(d,"Regulator")==4 and attr(d,"Direction")==d.sign and attr(d,"Brake")==0,"controls "..d.model.Name)
		assert(attr(d,"Effort")>0,"effort")
		table.insert(result.effort,attr(d,"Effort"))
	end
	result.gap=(b.front.Position-c.front.Position).Magnitude
	assert(math.abs(result.gap-1.05)<.15)
	c.input(0,0,1,true,false,false,true)
	assert(attr(a,"Regulator")==4,"joining disturbed throttle")
	c.input(.5,-1,0,true,true,false,true)
	tick(a,2)
	assert(attr(a,"Sanding") and attr(c,"Sanding"))
	c.input(0,-1,1,true,false,true,true)
	tick(a,2)
	assert(attr(a,"Emergency") and attr(b,"Emergency") and attr(c,"Emergency"))
	tick(a,80)
	assert(a.speed==0 and b.speed==0 and c.speed==0)
	a.input(0,0,1,false,false,false,false)
	tick(c,2)
	assert(c.group.lead==c,"cab handoff")
	c.input(0,1,0,true,false,false,true)
	tick(c,160)
	c.input(.5,1,0,true,false,false,true)
	tick(c,60)
	assert(c.speed>2 and a.speed==-c.speed,"reverse")
	local x=a.front.Position
	cut(a.front,b.back)
	tick(c,3)
	assert(attr(c,"TrainParted") and attr(c,"Emergency"),"split")
	assert(a.speed==0 and #a.group.engines==1 and (a.front.Position-x).Magnitude<.02,"cut")
	tick(c,100)
	assert(c.speed==0)
	c.model:Destroy()
	task.wait()
	assert(b.group.lead==b and b.speed==0 and attr(b,"Regulator")==0,"delete")
	a.model:Destroy()
	b.model:Destroy()
	task.wait()
	return result
end
-- Reproduce the event layout. A switcher couples to one end of seven
-- coaches, then pushes the entire string up to the display engine.
local function excursion(name,helper)
	local m,left,right=coachSet("Half Hourly · Rail Drive",-7900)
	local a=engine(helper,left.Position.X-3,1,true)
	local b=engine(name,right.Position.X+3)
	local row={id=b.model:GetAttribute("StockId"),helper=a.model:GetAttribute("StockId")}
	local function together()
		return a.front.RopeConstraint.Attachment1==left.Attachment
			and left.RopeConstraint.Attachment1==a.front.Attachment
			and right.RopeConstraint.Attachment1==b.back.Attachment
			and b.back.RopeConstraint.Attachment1==right.Attachment
	end
	couple(a,left,1)
	approach(a,2)
	assert(a.group.cars==7 and a.group.lead==a and b.group==a.group and together(),"event pickup")
	charge(a,1)
	local spec=require(ss.RailProfiles)
	row.lb=attr(a,"TrainWeightLb")
	row.trailing=attr(a,"TrailingWeightLb")
	row.limit=attr(a,"LimitMPH")
	assert(row.trailing==602000+spec[row.id].weight and row.lb==spec[row.helper].weight+row.trailing,"event weight")
	assert(attr(a,"Cars")==8 and attr(a,"Engines")==1 and row.limit==20,"event count")
	local function leg(dir,dump)
		local function check()
			assert(together() and b.speed==a.speed and not attr(a,"RailEnd"),"separated")
			assert(not b.ready() and attr(b,"RimForceLbf")==0 and attr(b,"HelperConnected"),"towed power")
			assert(math.abs(a.speed)*MPH<20.05,"event limit")
		end
		a.input(1,dir,0,true,false,false,true)
		local t=0
		repeat
			tick(a,1)
			check()
			t+=1
			assert(t<1400,"event start")
			if t%60==0 then task.wait() end
		until a.speed*MPH*dir>=15
		local at=a.distance
		local front=b.model.RailEngine.Position.X
		local v=tenth(a.speed*MPH)
		assert(attr(b,"BrakePipePSI")==90 and attr(b,"AirPSI")>=89 and attr(b,"CylinderPSI")==0,"event release")
		a.input(0,dir,1,true,false,dump,true)
		local n,delay=0,nil
		repeat
			tick(a,1)
			n+=1
			check()
			if not delay and attr(b,"BrakePipePSI")<90 then delay=n end
			assert(n<500,"event stop")
			if n%50==0 then task.wait() end
		until a.speed==0
		local distance=(a.distance-at)*dir
		local ft=tenth(distance*56/12/6.4)
		assert(math.abs((b.model.RailEngine.Position.X-front)*dir-distance)<.3 and distance>100,"event travel")
		local cyl=attr(b,"CylinderPSI")
		assert(cyl==(if dump then 77 else 64) and attr(a,"CarCylinderPSI")==cyl,"event cylinder")
		assert(delay and delay>1,"no propagation")
		return {time=t/10,mph=v,feet=ft,stop=n/10,pipeDelay=delay/10,cylinder=cyl}
	end
	row.push=leg(1,false)
	a.input(0,-1,0,true,false,false,true)
	tick(a,170)
	row.pull=leg(-1,true)
	assert(row.push.feet>row.pull.feet,"event stopping")
	cut(right,b.back)
	tick(a,3)
	assert(not attr(b,"HelperConnected") and attr(b,"AirPSI")==0 and not b.ready(),"event cut")
	row.parted=true
	b.model:Destroy()
	a.model:Destroy()
	m:Destroy()
	task.wait(.15)
	return row
end
local function pusher()
	local car=keep(stock["Cinder Catcher · Rail Drive"]:Clone())
	car:PivotTo(car:GetPivot()+Vector3.zAxis*(-19.595-car:FindFirstChild("Connect",true).Position.Z))
	cars.assemble(car)
	car.Parent=workspace
	task.wait(.15)
	local a=engine("SRC 33",319)
	local b=engine("SRC 33",432,-1)
	approach(a,2)
	assert(a.group.cars==1 and b.sign==-1)
	a:move(0,0,.1)
	a.input(0,0,1,true,false,false,true)
	a.startup("Fire")
	tick(a,260)
	a.input(0,-1,0,true,false,false,true)
	tick(a,90)
	b.model:SetAttribute("RailAdhesion",.45)
	a.input(.625,-1,0,true,false,false,true)
	-- The rate of governor response sets the first slipping frame. The
	-- indication must match the wheels, including on the reversed helper.
	local slip
	for i=1,22 do
		tick(a,1)
		local spin=math.abs(b.rim)>math.abs(b.speed)+1.65
		assert(attr(b,"Slipping")==spin and not attr(a,"Slipping"),"independent slip frame "..i)
		if spin then
			slip={at=i*.1,mph=tenth(math.abs(a.speed*MPH)),rim=tenth(b.rim*MPH),rpm=attr(b,"EngineRPM")}
			break
		end
	end
	assert(slip,"separate slip")
	assert(b.rim>math.abs(a.rim)+5 and b.speed==-a.speed)
	a.input(.625,-1,0,true,true,false,true)
	tick(a,1)
	assert(not attr(b,"Slipping") and b.rim==-a.rim,"sand")
	slip.sanded=tenth(b.rim*MPH)
	a.startup("Independent",.75)
	tick(a,3)
	assert(attr(b,"Independent")==6 and attr(a,"Regulator")==0 and attr(b,"Regulator")==0)
	car:Destroy()
	task.wait()
	assert(#a.group.engines==1 and #b.group.engines==1 and b.speed==0,"middle car deletion")
	a.model:Destroy()
	b.model:Destroy()
	task.wait()
	return slip
end
local function mainline(name)
	local m,left,right=coachSet("Half Hourly · Rail Drive",-8150)
	local a=engine(name,right.Position.X+3)
	local x0=a.back.Position.X
	local impact=couple(a,right,-1)
	local spec=require(ss.RailProfiles)[a.model:GetAttribute("StockId")]
	local expected=spec.weight/(spec.weight+602000)*2
	assert(math.abs(impact-expected)<.005,"momentum "..tostring(impact))
	assert(#a.group.order==7 and a.group.cars==7,"coach count")
	charge(a,1)
	local id=a.model:GetAttribute("StockId")
	local row={id=id,lb=attr(a,"TrainWeightLb"),gap=0}
	assert(row.lb==spec.weight+602000,"loaded weight")
	local function runStop(dump)
		local t=0
		a.input(1,1,0,true,false,false,true)
		repeat
			tick(a,1)
			t+=1
			if t%45==0 then task.wait() end
			assert(not attr(a,"RailEnd") and t<1200,"runaway or blocked "..id.." "..t)
		until a.speed*MPH>=15
		local start=a.distance
		local v=a.speed*MPH
		local u=a.model.RailEngine.Position.X
		local rear=left.Position.X
		assert(math.abs(right.Position.X-a.back.Position.X-(-1.05))<.1,id.." front coupling")
		for _,entry in a.group.order do
			local s=entry.car.body:GetAttribute("RailSpeed")
			assert(math.abs(s-a.speed*entry.sign)<.01,id.." disconnected")
		end
		a.input(0,1,1,true,false,dump,true)
		local n=0
		repeat
			tick(a,1)
			n+=1
			if n%50==0 then task.wait() end
			assert(not attr(a,"RailEnd") and n<400,id.." stop failed")
		until a.speed==0
		local dx=a.model.RailEngine.Position.X-u
		assert(dx>0 and math.abs(dx-(a.distance-start))<.25 and math.abs((left.Position.X-rear)-dx)<.25,id.." travel mismatch")
		assert(left.Parent and math.abs((a.back.Position-right.Position).Magnitude-1.05)<.1,id.." parting")
		assert(attr(a,"CarCylinderPSI")== (if dump then 77 else 64),id.." car cylinder")
		return {approach=t/10,v=tenth(v),sec=n/10,feet=tenth(dx*56/12/6.4)}
	end
	row.service=runStop(false)
	a.input(0,1,0,true,false,false,true)
	tick(a,120)
	row.emergency=runStop(true)
	assert(row.service.feet>row.emergency.feet,id.." emergency too long")
	row.distance=tenth(a.back.Position.X-x0)
	row.gap=(a.back.Position-right.Position).Magnitude
	assert(a.model.RailEngine.Position.X< -4100,"past level stretch")
	a.model:Destroy()
	m:Destroy()
	task.wait(.05)
	return row
end
local function trials()
	local result={}
	local seen={}
	local profiles=require(ss.RailProfiles)
	for _,ref in workspace.Spawners:GetDescendants() do
		if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock then continue end
		local id=ref.Value:GetAttribute("StockId")
		local spec=profiles[id]
		if seen[id] or not spec or not spec.weight or spec.replica then continue end
		seen[id]=true
		table.insert(result,mainline(ref.Value))
	end
	assert(#result==58,#result)
	table.sort(result,function(a,b) return a.id<b.id end)
	return result
end
local function run()
	local slip=pusher()
	local trio=triple("SRC 89")
	local replicas=tow()
	local event={excursion("Dummy Thomas","SRC 33"),excursion("Percy","SRC 8618")}
	local power=compare()
	assert(power[2].speed[1]>power[1].speed[1] and power[3].speed[5]>power[2].speed[5],"helpers")
	return {slip=slip,triple=trio,replicas=replicas,event=event,power=power,mainline=trials()}
end
local ok,result=xpcall(run,debug.traceback)
for _,o in trash do o:Destroy() end
if not ok then error(result) end
return game.HttpService:JSONEncode(result)
