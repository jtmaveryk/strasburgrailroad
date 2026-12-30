-- Studio Play Solo, Server. Use disposable copies to set the approach on
-- the Hourly siding and advance the existing engineer at fixed intervals.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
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
	local origin=assert(track.snap(Vector3.new(x,1.33,-19.595),Vector3.xAxis*sign))]])
drive.Parent=ss
local mod=keep(ss.StockEngineer:Clone())
mod.Name="MultiTrialEngineer"
mod.Source=("local clock=100\n"..mod.Source):gsub("script.Parent.RailDrive90","script.Parent.MultiTrialDrive")
	:gsub("os.clock%(%)","clock"):gsub("RunService.Heartbeat:Connect%(function%(dt%)","(function(fn) rail.heartbeat=fn return {Disconnect=function() rail.heartbeat=nil end} end)(function(dt)")
	:gsub("return update,function","rail.step=function(dt) clock+=dt rail.heartbeat(dt) end return update,rail,function")
mod.Parent=ss
local engineer=require(mod)
local function engine(name,left,face)
	local m=keep(stock[name]:Clone())
	if not m:GetAttribute("RailDrive") then fleet.prepare(m) end
	m:SetAttribute("Left",left)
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
	tick(a,50)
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
	tick(a,40)
	assert(a.speed==0 and b.speed==0 and c.speed==0)
	a.input(0,0,1,false,false,false,false)
	tick(c,2)
	assert(c.group.lead==c,"cab handoff")
	c.input(0,1,0,true,false,false,true)
	tick(c,110)
	c.input(.5,1,0,true,false,false,true)
	tick(c,60)
	assert(c.speed>2 and a.speed==-c.speed,"reverse")
	local x=a.front.Position
	cut(a.front,b.back)
	tick(c,3)
	assert(attr(c,"TrainParted") and attr(c,"Emergency"),"split")
	assert(a.speed==0 and #a.group.engines==1 and (a.front.Position-x).Magnitude<.02,"cut")
	tick(c,50)
	assert(c.speed==0)
	c.model:Destroy()
	task.wait()
	assert(b.group.lead==b and b.speed==0 and attr(b,"Regulator")==0,"delete")
	a.model:Destroy()
	b.model:Destroy()
	task.wait()
	return result
end
local function pull(helper)
	local set=keep(stock["Hourly · Rail Drive"]:Clone())
	cars.assemble(set)
	set.Parent=workspace
	task.wait(.15)
	local port
	for _,p in set:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("GuidedCoach") and (not port or port.Position.X>p.Position.X) then port=p end
	end
	local a=engine("SRC 33",port.Position.X-46)
	for i=1,25 do
		assert(a:move(2,2,.1),"car pickup "..i)
		if a.group.cars>0 then break end
	end
	assert(a:move(0,0,.1))
	assert(a.group.cars==9,"car count "..a.group.cars)
	local b
	if helper then
		b=engine(helper,a.back.Position.X-(if helper=="SRC 33" then 46 else 96))
		for i=1,40 do
			assert(a:move(-2,-2,.1),"helper pickup "..i)
			if #a.group.engines==2 then break end
		end
		assert(a:move(0,0,.1))
		assert(#a.group.engines==2,"helper missing")
	end
	a.input(0,0,1,true,false,false,true)
	a.startup("Fire")
	tick(a,400)
	assert(attr(a,"Ready") and (not b or attr(b,"Ready")))
	a.input(0,-1,0,true,false,false,true)
	tick(a,80)
	a.input(.625,-1,0,true,false,false,true)
	tick(a,80)
	local speed=-a.speed
	assert(speed>0 and attr(a,"Cars")==9 and attr(a,"LimitMPH")<=35)
	for _,entry in a.group.order do
		assert(entry.car.body:GetAttribute("RailSpeed")==a.speed)
	end
	local result={speed=speed,limit=attr(a,"LimitMPH"),load=attr(a,"LoadPercent")}
	a.model:Destroy()
	task.wait()
	if b then b.model:Destroy() end
	set:Destroy()
	task.wait()
	return result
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
	tick(a,180)
	a.input(0,-1,0,true,false,false,true)
	tick(a,50)
	b.model:SetAttribute("RailAdhesion",.45)
	a.input(.625,-1,0,true,false,false,true)
	tick(a,7)
	assert(attr(b,"Slipping") and not attr(a,"Slipping"),"separate slip")
	assert(b.rim>math.abs(a.rim)+5 and b.speed==-a.speed)
	a.input(.625,-1,0,true,true,false,true)
	tick(a,2)
	assert(not attr(b,"Slipping") and b.rim==-a.rim,"sand")
	a.startup("Independent",.75)
	tick(a,3)
	assert(attr(b,"Independent")==6 and attr(a,"Regulator")==0 and attr(b,"Regulator")==0)
	car:Destroy()
	task.wait()
	assert(#a.group.engines==1 and #b.group.engines==1 and b.speed==0,"middle car deletion")
	a.model:Destroy()
	b.model:Destroy()
	task.wait()
end
local function run()
	pusher()
	local trio=triple("90 (Rail Drive)")
	local berkshire=triple("765")
	local one=pull()
	local two=pull("SRC 33")
	local mixed=pull("N&W 475 (2020-2021)")
	assert(two.speed>one.speed and two.speed<2*one.speed and mixed.speed>two.speed)
	return {berkshire=berkshire,triple=trio,solo=one,pair=two,mixed=mixed}
end
local ok,result=xpcall(run,debug.traceback)
for _,o in trash do o:Destroy() end
if not ok then error(result) end
return game.HttpService:JSONEncode(result)
