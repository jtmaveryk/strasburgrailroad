-- Studio Edit. Real spawned-model attributes, simulated flat track and clock.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local server=game.ServerScriptService
local source=server.StockEngineer.Source
local now=10
local rails={}
local function rig(model)
	local d={model=model,mass=1,speed=40,rim=40,sign=1,offset=0}
	d.group={engines={d},engineMass=1,mass=0,cars=0,revision={},lead=d}
	rails[model]=d
	return d
end
local code,count=source:gsub("require%(script.Parent.RailDrive90%).new","rig")
assert(count==1)
local engineer=assert(loadstring("local rig,os=...\n"..code))(rig,{clock=function() return now end})
local folder=Instance.new("Folder")
local function unit(diesel)
	local m=Instance.new("Model",folder)
	local seat=Instance.new("VehicleSeat",m)
	m:SetAttribute("RailDrive",true)
	m:SetAttribute("LightEngineMPH",50)
	if diesel then m:SetAttribute("Horsepower",800) else m:SetAttribute("TractiveEffort",40000) end
	engineer.bind(m,seat,seat)
	return m,seat,rails[m]
end
local function near(x,y)
	assert(math.abs(x-y)<.00001,("%f expected %f"):format(x,y))
end
local function check()
	local a,seat,d=unit(true)
	local b,other,e=unit(true)
	local steam,gauge,s=unit(false)
	local twin,_,t=unit(false)
	local cmd={started=true,rev=1,br=0,dump=false,independent=0,sandUntil=1e6,sandReady=0,th=.5,retard=0}
	local function sample(drive)
		return drive.sample(.1,cmd)
	end
	for i=1,600 do
		now+=.1
		for _,drive in {d,e,s,t} do sample(drive) end
	end
	assert(d.ready() and e.ready() and s.ready() and t.ready(),"startup")
	local coast=-.115-.39*(40/d.speedLimit)^2
	local normal=sample(d)
	assert(normal>0)
	local boosted=2*(normal-coast)+coast
	a:SetAttribute("PowerMultiplier",2)
	local measured=sample(d)
	near(measured,boosted)
	near(sample(e),normal)
	near(seat:GetAttribute("LimitMPH"),50)
	steam:SetAttribute("PowerMultiplier",2)
	near(sample(s)-coast,2*(sample(t)-coast))
	steam:SetAttribute("PowerMultiplier",nil)
	near(sample(s),sample(t))
	a:SetAttribute("PowerMultiplier",999)
	near(sample(d)-coast,10*(normal-coast))
	a:SetAttribute("PowerMultiplier",nil)
	near(sample(d),normal)
	for _,bad in {"bad",false,0/0,math.huge} do
		a:SetAttribute("PowerMultiplier",bad)
		near(sample(d),normal)
	end
	a:SetAttribute("PowerMultiplier",nil)
	a:SetAttribute("Horsepower",400)
	steam:SetAttribute("TractiveEffort",160000)
	steam:SetAttribute("Horsepower",600)
	task.wait()
	near(sample(d)-coast,(normal-coast)/2)
	near(sample(s)-coast,2*(sample(t)-coast))
	near(seat:GetAttribute("Horsepower"),400)
	assert(not gauge:GetAttribute("Horsepower"))
	a:SetAttribute("Horsepower",nil)
	steam:SetAttribute("TractiveEffort",nil)
	steam:SetAttribute("WorkingPSI",250)
	task.wait()
	near(sample(d),normal)
	near(sample(s),sample(t))
	near(gauge:GetAttribute("WorkingPSI"),250)
	near(seat:GetAttribute("Horsepower"),800)
	local group={engines={d,e},lead=d,mass=0,engineMass=2,cars=0,revision={}}
	d.group,e.group=group,group
	sample(d)
	b:SetAttribute("SpeedMultiplier",.5)
	task.wait()
	sample(d)
	sample(e)
	near(seat:GetAttribute("LimitMPH"),25)
	near(other:GetAttribute("LimitMPH"),25)
	near(seat:GetAttribute("LightEngineMPH"),50)
	b:SetAttribute("SpeedMultiplier",nil)
	b:SetAttribute("LightEngineMPH",32)
	task.wait()
	sample(d)
	near(seat:GetAttribute("LimitMPH"),32)
	b:SetAttribute("LightEngineMPH",nil)
	task.wait()
	sample(d)
	near(seat:GetAttribute("LimitMPH"),50)
	a:SetAttribute("PowerMultiplier",2)
	near(sample(d),boosted)
	near(sample(e),normal)
	a:SetAttribute("PowerMultiplier",nil)
	cmd.th,cmd.br=0,1
	a:SetAttribute("BrakeMultiplier",2)
	for i=1,30 do sample(d) sample(e) end
	local service=sample(e)
	assert(service<coast)
	near(sample(d)-coast,2*(service-coast))
	cmd.dump=true
	a:SetAttribute("BrakeMultiplier",.25)
	near(sample(d),sample(e))
	-- Use the real legacy cab registration and ID lookup with a detached seat.
	local controlSource=server.StockControls.Source
	controlSource=controlSource:gsub('local Engineer = require[^\n]+','local Engineer = ...')
	controlSource=controlSource:gsub('local Retirement = require[^\n]+','local Retirement = {}')
	controlSource=controlSource:gsub('Players.PlayerRemoving:Connect','Instance.new("BindableEvent",select(2,...)).Event:Connect')
	controlSource=controlSource:gsub('uncouple.OnServerEvent:Connect','Instance.new("BindableEvent",select(2,...)).Event:Connect')
	controlSource=controlSource:gsub("seat.Controller.OnServerEvent:Connect","seat.Controller.Event:Connect")
	local controls=assert(loadstring(controlSource))(engineer,folder)
	local m=Instance.new("Model",folder)
	local cab=Instance.new("VehicleSeat",m)
	cab.Name,cab.Torque,cab.MaxSpeed="Drive",100,50
	cab:SetAttribute("StockCab",true)
	Instance.new("Folder",cab).Name="Car"
	Instance.new("BindableEvent",cab).Name="Controller"
	local proxy=Instance.new("VehicleSeat",m)
	proxy.Name="GOING"
	controls.bind(m,m:GetDescendants())
	assert(controls.resolve(m:GetAttribute("TrainId"))==m)
	cab:SetAttribute("Regulator",4)
	cab:SetAttribute("Direction",1)
	cab.Torque=120
	task.wait()
	near(proxy.Torque,120)
	near(proxy.MaxSpeed,25)
	m:SetAttribute("PowerMultiplier",2)
	m:SetAttribute("SpeedMultiplier",1.5)
	task.wait()
	near(proxy.Torque,240)
	near(proxy.MaxSpeed,37.5)
	m:SetAttribute("PowerMultiplier",nil)
	m:SetAttribute("SpeedMultiplier",nil)
	task.wait()
	near(proxy.Torque,120)
	near(proxy.MaxSpeed,25)
	return {baseline=normal,boosted=measured,pullRatio=(measured-coast)/(normal-coast),service=service}
end
local ok,result=pcall(check)
folder:Destroy()
assert(ok,result)
return result
