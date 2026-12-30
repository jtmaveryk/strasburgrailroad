-- Studio Play Solo, Server. Use an isolated copy of the pre-review place.
-- Reproduces the old full-power and brake comparisons in results.json.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local folder=Instance.new("Folder")
assert(not game.ServerScriptService:FindFirstChild("RailPerformance"), "requires the pre-review project")
for _,name in {"RailProfiles","RailFleet","RailRig","RailCoaches","RailDrive90","StockEngineer"} do
	game.ServerScriptService[name]:Clone().Parent=folder
end
local fleet=require(folder.RailFleet)
local rig=require(folder.RailRig)
local profiles=require(folder.RailProfiles)
local templates,seen={},{}
for _,ref in workspace.Spawners:GetDescendants() do
	if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock or seen[ref.Value] then continue end
	if not ref.Value:FindFirstChild("Drive",true) then continue end
	local id=ref.Value:GetAttribute("StockId")
	local spec=profiles[id]
	if id=="stock-765" or id=="stock-103" or (spec and spec.family=="Decapod") then continue end
	assert(spec,id)
	seen[ref.Value]=true
	table.insert(templates,ref.Value)
end
table.sort(templates,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)
assert(#templates==60,#templates)

-- Replace only the track and time. Keep the real binder, main tick,
-- controls, startup, force calculation, brakes and air supply.
-- Use the old assembly code to measure the seven cars individually.
local stockDrive=require(folder.RailDrive90)
local stockCoaches=require(folder.RailCoaches)
local coaches=stock["Half Hourly · Rail Drive"]:Clone()
stockCoaches.assemble(coaches)
local total,cars=0,0
for _,unit in coaches:GetChildren() do
	if unit:IsA("Model") then
		local mass=0
		for _,p in unit:GetDescendants() do if p:IsA("BasePart") and not p.Massless then mass+=p:GetMass() end end
		total+=math.max(1,mass)
		cars+=1
	end
end
coaches:Destroy()
assert(cars==7)
local simTime=10
local MPH=(56/12)/6.4*3600/5280
local feet=(56/12)/6.4
local rails={}
local function setup(d,count,helper)
	local g={engines={d},engineMass=d.mass,mass=if count==7 then total else 0,cars=count,revision={},lead=d,order={}}
	d.group,g.lead,d.sign=g,d,1
	d.frames={}
	for i=1,count do
		local body=Instance.new("Part")
		body.Anchored=true
		body.CFrame=CFrame.identity
		body.Parent=d.model
		body:SetAttribute("StockId","stock-026")
		if i==1 and count==7 then body:SetAttribute("WheelsetCount",6) end
		table.insert(d.frames,body)
		table.insert(g.order,{sign=1,car={body=body,model=body,unit=body,mass=1}})
	end
	if helper then
		helper.group=g
		helper.sign=-1
		g.engineMass+=helper.mass
		table.insert(g.engines,helper)
	end
	for _,r in g.engines do if r.status then r.status() end end
end
local function simulate(model,seat)
	local d={model=model,seat=seat,spec=profiles[model:GetAttribute("StockId")],speed=0,rim=0,sign=1,offset=0,mass=stockDrive.new(model,seat,seat.Parent.GOING).mass,run=0}
	rails[model]=d
	setup(d,0)
	function d:move(speed,rim,dt)
		self.run+=(self.speed+speed)*.5*dt
		self.speed,self.rim=speed,rim
		for _,r in self.group.engines do
			if r==self then continue end
			r.speed,r.rim=speed*r.sign,r.rimOverride or speed*r.sign
		end
		return true
	end
	return d
end
local src,n=folder.StockEngineer.Source:gsub("require%(script.Parent.RailDrive90%).new","simulate")
assert(n==1,n)
src=src:gsub("workspace:GetServerTimeNow%(%)","os.clock()")
folder.StockEngineer.Source="return function(simulate,os)\n"..src.."\nend"
local engineer=require(folder.StockEngineer)(simulate,{clock=function() return simTime end})
local function bind(template,count)
	local model=template:Clone()
	local seat=model:FindFirstChild("Drive",true)
	fleet.prepare(model)
	local update,start=engineer.bind(model,seat,seat.Parent.GOING)
	local d=assert(rails[model])
	d.update,d.control=update,start
	if count then setup(d,count) end
	function d:get(key) return self.seat:GetAttribute(key) end
	function d:advance(seconds,dt)
		dt=dt or .1
		for i=1,math.round(seconds/dt) do
			simTime+=dt
			self.sample(dt)
		end
	end
	function d:ignite()
		local t=simTime
		self.start("Fire")
		for i=1,800 do
			self:advance(.1)
			if self.ready() then return math.round((simTime-t)*10)/10 end
			local psi=self:get("BoilerPSI") or 0
			if psi>=70 and not self:get("PumpOpen") then self.start("Pump")
			elseif psi>=20 and not self:get("Blower") then self.start("Blower") end
		end
		error("Failed startup "..self.model.Name)
	end
	function d:release(dir)
		self.command(0,dir or 1,0,false,false)
		for i=1,400 do
			self:advance(.1)
			if not self:get("PowerLocked") and self:get("RearPipePSI")==90 then return end
		end
		error("Failed release "..self.model.Name.." "..tostring(self:get("RearPipePSI")).." "..tostring(self:get("AuxiliaryPSI")))
	end
	function d:dispose()
		rails[self.model]=nil
		self.model:Destroy()
	end
	return d
end
local results={}

local function tenth(value) return math.round(value*10)/10 end
local function braking(d,dump,dt,mph)
	mph=mph or 15
	d:release()
	d.speed,d.rim,d.run=mph/MPH,mph/MPH,0
	d.command(0,1,1,false,dump)
	local t=simTime
	local buildTime,peak=0,0
	repeat
		d:advance(dt,dt)
		peak=math.max(peak,d:get("CylinderPSI"))


	until d.speed<=0 or simTime-t>200
	local sec=tenth(simTime-t)
	d:advance(if dump then 21 else 3,dt)
	local cyl=d:get("CylinderPSI")
	local line=d:get("BrakePipePSI")
	local coach=d:get("CarCylinderPSI")
	return {feet=tenth(d.run*feet),sec=sec,peak=peak,cyl=cyl,psi=line,car=coach,carBuildSec=nil}
end
local function trial(template,count,dt)
	local d=bind(template,count)
	local spec=d.spec
	local r={id=d.model:GetAttribute("StockId"),type=spec.class or spec.family}
	d.command(1,1,0,true,false)
	d:advance(3)
	assert(not d.ready() and d.speed==0 and d:get("Regulator")==0,r.id)
	r.ready=d:ignite()
	d:advance(15)
	r.mrp=d:get("AirPSI")
	r.boiler=d:get("BoilerPSI")
	r.mass=tenth(d.mass)
	r.load=d:get("LoadPercent")
	r.service=braking(d,false,dt)
	r.dump=braking(d,true,dt)
	d:release(-1)
	d.command(1,-1,0,false,false)
	d:advance(10,dt)
	r.reverse=tenth(d.speed*MPH)
	r.rvmax=d:get("LimitMPH")
	d.command(0,-1,1,false,false)
	d:advance(35,dt)
	assert(d.speed==0,r.id.." reverse runaway")
	d:release()
	d.command(1,1,0,false,false)
	local t=simTime
	r.force,r.slip=0,0
	r.max=0
	for i=1,math.round(180/dt) do
		d:advance(dt,dt)

		if d:get("Slipping") then r.slip+=1 end
		local mph=d.speed*MPH
		r.max=math.max(r.max,tenth(mph))
		if not r.drop and not d.ready() then
			r.drop={t=tenth(simTime-t),mph=tenth(mph),air=d:get("AirPSI"),psi=d:get("BoilerPSI"),glass=d:get("WaterGlass")}
		end
		if not r.t15 and mph>=15-.0001 then r.t15=tenth(simTime-t) end
		if i==math.round(30/dt) then r.at30=tenth(mph) end
		if i==math.round(60/dt) then r.at60=tenth(mph) end
		if i==math.round(120/dt) then r.at120=tenth(mph) end
	end
	r.top=tenth(d.speed*MPH)
	r.finalPSI=d:get("BoilerPSI")
	r.air=d:get("AirPSI")
	r.cutoff=d:get("CutoffPct")
	r.glass=d:get("WaterGlass")
	r.coal=d:get("TenderCoal")
	r.remainingCoal=d:get("CoalPounds")
	r.remainingGal=d:get("WaterGallons")
	r.fuel=d:get("FuelGallons")
	r.flow=d:get("FuelGPH")
	r.reg=d:get("Regulator")
	r.rim=d:get("RimForceLbf")
	r.slip=tenth(r.slip*dt)
	r.force=nil
	d:dispose()
	return r
end

local rows={}
for _,t in templates do
	local id=t:GetAttribute("StockId")

	task.wait(.08)
	local ok,result=pcall(function()
		return {id=id,light=trial(t,0,.1),loaded=trial(t,7,.1)}
	end)
	table.insert(rows,if ok then result else {id=id,error=tostring(result)})
	if game:GetService("RunService"):IsRunning() then task.wait() end
end
folder:Destroy()
return game.HttpService:JSONEncode({fleet=rows,carMass=total})
