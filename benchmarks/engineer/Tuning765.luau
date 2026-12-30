-- Studio Play Solo server. Run with an empty spawn track. Step a private copy
-- of the controller but use the installed 765, track geometry and tuning registry.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsServer() and #game.Players:GetPlayers()<=1)
local ss=game.ServerScriptService
assert(#require(ss.StockControls).directory()==0,"Start with an empty yard")
local mod=ss.StockEngineer:Clone()
mod.Name="Trial765Engineer"
mod.Source=("local clock=100\n"..mod.Source):gsub("os.clock%(%)","clock")
	:gsub("RunService.Heartbeat:Connect%(function%(dt%)","(function(fn) rail.heartbeat=fn return {Disconnect=function() rail.heartbeat=nil end} end)(function(dt)")
	:gsub("return update,function","rail.step=function(dt) clock+=dt rail.heartbeat(dt) end Engineer.trial=rail return update,function")
mod.Parent=ss
local binding=ss.StockControls:Clone()
binding.Name="Trial765Controls"
binding.Source=binding.Source:gsub('WaitForChild%("StockEngineer"%)','WaitForChild("Trial765Engineer")')
	:gsub("Players.PlayerRemoving:Connect","Instance.new('BindableEvent',script).Event:Connect")
	:gsub("uncouple.OnServerEvent:Connect","Instance.new('BindableEvent',script).Event:Connect")
	:gsub("drive,startup=Engineer.bind%(model,seat,proxy%)","drive,startup=Engineer.bind(model,seat,proxy) Controls.input,Controls.start=drive,startup")
binding.Parent=ss
local template=game.ServerStorage.RailroadStock["765"]
local m=template:Clone()
local seat=m:FindFirstChild("Drive",true)
local max={PowerMultiplier=10,SpeedMultiplier=3,BrakeMultiplier=5,RailAdhesion=1.3,
	LightEngineMPH=150,TractiveEffort=500000,WorkingPSI=300,Horsepower=50000}
local function test()
	local controls=require(binding)
	controls.bind(m,m:GetDescendants())
	m.Parent=workspace
	task.wait(.25)
	local id=m:GetAttribute("TrainId")
	assert(controls.resolve(id)==m)
	local d=require(mod).trial
	local function tick(n)
		for i=1,n do
			d.step(.1)
			if i%40==0 then task.wait() end
		end
	end
	local function send(th,rev,br)
		controls.input(th,rev,br,true,false,false,true)
	end
	local function boost()
		for k,v in max do controls.resolve(id):SetAttribute(k,v) end
		task.wait()
		tick(2)
		assert(seat:GetAttribute("WorkingPSI")==300 and seat:GetAttribute("LimitMPH")==150)
	end
	local function restored()
		task.wait()
		tick(2)
		for k in max do assert(m:GetAttribute(k)==template:GetAttribute(k),k) end
		assert(seat:GetAttribute("WorkingPSI")==245 and seat:GetAttribute("LimitMPH")==80)
		assert(not seat:GetAttribute("Horsepower"))
	end
	send(0,0,1)
	controls.start("Fire")
	tick(60)
	controls.start("Blower")
	tick(65)
	controls.start("Pump")
	tick(275)
	assert(seat:GetAttribute("Ready"))
	boost()
	for k in max do m:SetAttribute(k,nil) end
	restored()
	boost()
	send(0,1,0)
	tick(45)
	send(1,1,0)
	tick(10)
	local peak=d.speed
	assert(peak>0,"no forward movement with max settings")
	tick(35)
	assert(d.speed==0 and seat:GetAttribute("RailEnd"),"expected the end of the spawn track")
	local stop=d.at
	assert(controls.resetTuning(id)==m)
	restored()
	assert(d.speed==0 and seat:GetAttribute("Brake")==4,"reset released the brakes")
	send(0,-1,0)
	tick(55)
	assert(not seat:GetAttribute("RailEnd"))
	send(.5,-1,0)
	tick(65)
	local reverse=d.speed
	assert(reverse<0 and d.at<stop-20,"could not back out")
	send(0,-1,1)
	tick(70)
	assert(d.speed==0)
	send(0,1,0)
	tick(55)
	send(.5,1,0)
	tick(40)
	assert(d.speed>0 and not seat:GetAttribute("RailEnd"),"failed to resume forward")
	local report={maxSpeedAt1s=peak,trackEnd=stop,reverse=reverse,forward=d.speed,restored=seat:GetAttribute("LimitMPH")}
	m:Destroy()
	task.wait()
	assert(not controls.resolve(id) and not pcall(controls.resetTuning,id))
	return report
end
local ok,result=pcall(test)
m:Destroy()
binding:Destroy()
mod:Destroy()
assert(ok,result)
return result
