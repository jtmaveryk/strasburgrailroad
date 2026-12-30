-- Studio Edit. Every supported, spawnable Rail Drive conversion except 90
-- and 765. Work on clones and use fresh sources even if Studio cached a module.
assert(not game:GetService("RunService"):IsRunning())
local stock=game.ServerStorage.RailroadStock
local folder=Instance.new("Folder")
for _,name in {"RailProfiles","RailRig","RailFleet","RailReversing","RailOutlets","RailPerformance","StockEngineer"} do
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
	assert(spec and spec.weight,id)
	seen[ref.Value]=true
	table.insert(templates,ref.Value)
end
table.sort(templates,function(a,b) return a:GetAttribute("StockId")<b:GetAttribute("StockId") end)
assert(#templates==60,#templates)

-- Replace only the track and time. Keep the real binder, main tick,
-- controls, startup, force calculation, brakes and air supply.
local simTime=10
local MPH=(56/12)/6.4*3600/5280
local feet=(56/12)/6.4
local rails={}
local function setup(d,count,helper)
	local g={engines={d},engineMass=1,mass=count,cars=count,revision={},lead=d,order={}}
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
	local d={model=model,seat=seat,spec=profiles[model:GetAttribute("StockId")],speed=0,rim=0,sign=1,offset=0,mass=1,run=0}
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
local engineer=assert(loadstring("local simulate,os,script=...\n"..src))(simulate,{clock=function() return simTime end},folder.StockEngineer)
local function bind(template,count)
	local model=template:Clone()
	local seat=model:FindFirstChild("Drive",true)
	fleet.prepare(model)
	local base=rig.measure(model,seat)
	local root=Instance.new("Part")
	root.Name="RailEngine"
	root.Anchored=true
	root.CFrame=CFrame.identity
	root.Parent=model
	local update,start=engineer.bind(model,seat,seat.Parent.GOING)
	local d=assert(rails[model])
	d.base=base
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
			if not self:get("PowerLocked") and self:get("RearPipePSI")==90 and self:get("AuxiliaryPSI")==90 then return end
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
-- A separate 45-minute, hot-start duty cycle. Normalize the measured
-- 001 outbound grades to 4.5 miles, retrace the profile, and allow
-- four minutes for the turnaround. This is a consumption comparison,
-- distinct from the shorter, directly simulated Studio route in LineServer.
if ...=="duty" then
	local grades={0,0,0,0,0,0,0,0,0,0,9,14,17,17,17,17,9,5,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,-1,-3,-4,-4,-4,-4,-4,-4,-4,-3,-2,-2,-2,-2,-1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,-1,-1,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,-1}
	local distance=4.5*5280/feet
	local rows={}
	local function duty(t,spec)
		local d=bind(t,7)
		local id=d.model:GetAttribute("StockId")
		d:ignite()
		d:advance(90)
		local function stores()
			return {water=d:get("WaterGallons"),coal=d:get("CoalPounds"),
				glass=d:get("WaterGlass"),bed=d:get("Firebed"),fuel=d:get("FuelGallons")}
		end
		local idle=stores()
		d:advance(600)
		local initial=stores()
		local start=simTime
		local r={id=id,beforeIdle=idle,start=initial,top=0,minAir=200,lowestGlass=100}
		local function leg(dir)
			d:release(dir)
			local origin=d.run
			local old,brake
			local function clock()
				d:advance(.5)
				assert(d.ready() and simTime-start<=2700,id.." duty not completed after "..tostring(simTime-start))
				r.top=math.max(r.top,tenth(math.abs(d.speed)*MPH))
				r.minAir=math.min(r.minAir,d:get("AirPSI"))
				if spec.psi then
					r.lowestGlass=math.min(r.lowestGlass,d:get("WaterGlass"))
					r.lowestBoiler=math.min(r.lowestBoiler or spec.psi,d:get("BoilerPSI"))
				end
			end
			brake=0
			while (d.run-origin)*dir<distance-180/feet do
				local i=1+math.clamp(math.floor((d.run-origin)*dir/distance*#grades),0,#grades-1)
				local y=grades[if dir<0 then i else #grades-i+1]
				if y~=old then
					local cf=CFrame.Angles(0,0,math.asin(-y/1000))
					d.model.RailEngine.CFrame=cf
					for _,body in d.frames do body.CFrame=cf end
					old=y
				end
				local v=d.speed*dir*MPH
				local power=if v<12 then 8 elseif v<14 then 5 elseif v<14.9 then 3 elseif v<15.2 then 1 else 0
				if v>16.7 then brake=.25 elseif v<14 then brake=0 end
				d.command(if brake>0 then 0 else power/8,dir,brake,true,false)
				clock()
			end
			d.command(0,dir,1,false,false)
			repeat clock() until d.speed==0
			return tenth(math.abs(d.run-origin)*feet)
		end
		r.outFeet=leg(-1)
		r.outTime=tenth(simTime-start)
		d:advance(240)
		r.returnFeet=leg(1)
		r.stopTime=tenth(simTime-start)
		d:advance(2700-(simTime-start))
		r.finish=stores()
		assert(d.ready() and d.speed==0 and r.stopTime<=2700 and r.top<=20,id)
		if spec.psi then
			local function ratio(a,b)
				local waterScale,coalScale=require(folder.RailPerformance).stores(spec)
				local water=a.water-b.water+spec.gallons*waterScale*(a.glass-b.glass)/100
				local coal=a.coal-b.coal+spec.coal*coalScale*(a.bed-b.bed)/100
				return {water=tenth(water),coal=tenth(coal),ratio=tenth(8.34*water/coal)}
			end
			r.idle,r.use=ratio(idle,initial),ratio(initial,r.finish)
		else
			r.idle={fuel=tenth(idle.fuel-initial.fuel)}
			r.use={fuel=tenth(initial.fuel-r.finish.fuel)}
		end
		d:dispose()
		return r
	end
	for _,t in templates do
		local spec=profiles[t:GetAttribute("StockId")]
		local key=spec.class or spec.family
		if spec.replica or rows[key] then continue end
		rows[key]=duty(t,spec)
		task.wait()
	end
	folder:Destroy()
	return game.HttpService:JSONEncode(rows)
end

-- Steam reserve depletion. Give each detached engine 1% of one supply
-- through its initial conditions only. Keep the true capacities so every
-- refill, water glass, firebed and consumption step uses the normal scale.
if ...=="exhaustion" then
	local rows={}
	local function run(t,key,which)
		local d=bind(t,7)
		local spec=d.spec
		local dry=if which=="water" then "WaterGallons" else "CoalPounds"
		local alert=if which=="water" then "LowWater" else "LowFire"
		local label=key.." "..which
		local r={id=d.model:GetAttribute("StockId")}
		d:ignite()
		d:advance(20)
		d:release()
		d.start("Refill")
		assert(not d:get("RefilledAt"),label.." unbraked refill")
		d.command(1,1,0,true,false)
		local began=simTime
		while d.ready() and simTime-began<1000 do
			d:advance(.2)
			if d:get(dry)==0 and not r.empty then r.empty=tenth(simTime-began) end
		end
		r.cut=tenth(simTime-began)
		r.speed=tenth(d.speed*MPH)
		r.psi=d:get("BoilerPSI")
		assert(r.empty and r.cut>r.empty and d:get(alert) and not d.ready() and r.speed>1,label.." failed cutoff "..game.HttpService:JSONEncode(r))
		assert(d:get("Brake")==4 and d:get("Regulator")==0 and d:get("RimForceLbf")==0,label.." dry power")
		d.start("Refill")
		assert(not d:get("RefilledAt"),label.." moving refill")
		for i=1,1600 do
			if d.speed==0 then break end
			if d.speed<.39 then
				d.start("Refill")
				assert(not d:get("RefilledAt"),label.." rolling refill")
			end
			d:advance(.1)
		end
		assert(d.speed==0 and d:get(dry)==0,label.." failed to stop")
		r.stop=tenth(simTime-began)
		local level=d:get("WaterGlass")
		local bed=d:get("Firebed")
		d.start("Refill")
		assert(d:get("RefilledAt") and d:get("WaterGlass")==level and d:get("Firebed")==bed and not d.ready(),label.." refill changed boiler")
		local first=simTime
		for i=1,500 do
			d:advance(1)
			if d.ready() and not d:get(alert) and d:get("WaterGlass")>=50 then break end
		end
		r.recovery=tenth(simTime-first)
		r.recharged=d:get("BoilerPSI")
		assert(d.ready() and d:get("WaterGlass")>=50 and not d:get(alert) and d:get("TenderWater")>=75 and d:get("TenderCoal")>=75,label.." failed refill "..game.HttpService:JSONEncode(r))
		d:release()
		d.command(.5,1,0,true,false)
		d:advance(12)
		r.restart=tenth(d.speed*MPH)
		assert(d.ready() and d:get("RimForceLbf")>0 and r.restart>1,label.." failed restart")
		d:dispose()
		return r
	end
	for _,which in {"water","coal"} do
		local code,count=src:gsub("local glass, bed, water, coal = %.66,%.62,1,1",
			"local glass, bed, water, coal = .66,.62,"..(if which=="water" then ".01,1" else "1,.01"))
		assert(count==1,"initial supply fixture")
		engineer=assert(loadstring("local simulate,os,script=...\n"..code))(simulate,{clock=function() return simTime end},folder.StockEngineer)
		for _,t in templates do
			local spec=profiles[t:GetAttribute("StockId")]
			local key=spec.class or spec.family
			if not spec.psi then continue end
			rows[key]=rows[key] or {}
			if rows[key][which] then continue end
			rows[key][which]=run(t,key,which)
			task.wait()
		end
	end
	folder:Destroy()
	return game.HttpService:JSONEncode(rows)
end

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
		assert(not d:get("Sliding"),"unexpected slide on dry rail")
		if buildTime==0 and d.group.cars>0 and d:get("CarCylinderPSI")>=(if dump then 77 else 64) then buildTime=tenth(simTime-t) end
	until d.speed<=0 or simTime-t>200
	local sec=tenth(simTime-t)
	d:advance(if dump then 21 else 3,dt)
	local cyl=d:get("CylinderPSI")
	local line=d:get("BrakePipePSI")
	local coach=d:get("CarCylinderPSI")
	return {feet=tenth(d.run*feet),sec=sec,peak=peak,cyl=cyl,psi=line,car=coach,carBuildSec=buildTime}
end
-- Optional "consists" mode. Use the real fleet conversion, truck counts,
-- cargo and port spacings. Stop just before berth placement so all 812
-- combinations can use identical dry, level track. Test pickup separately.
local function stockTrials()
	local mod=game.ServerScriptService.RailCoaches:Clone()
	mod.Source=mod.Source:gsub("local adjust=%(cars%[#cars%]%.center%-x%)[^\n]+","do return cars end")
	mod.Parent=folder
	local stockCars=require(mod)
	local groups,sets={},{}
	for _,ref in workspace.Spawners:GetDescendants() do
		if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock then continue end
		local id=ref.Value:GetAttribute("StockId")
		if groups[id] or ref.Value:FindFirstChild("Drive",true) then continue end
		local source,convert=fleet.resolve(ref.Value,true)
		local model=source:Clone()
		if convert then fleet.prepare(model) end
		local units=assert(stockCars.assemble(model))
		groups[id]=units
		table.insert(sets,id)
		for _,c in units do
			assert(c.body:GetAttribute("WheelsetCount")>=4,id)
			c.body.CFrame=CFrame.identity
		end
	end
	table.sort(sets)
	assert(#sets==14,"incomplete set list")
	local samples={}
	for _,template in templates do
		local key=template:GetAttribute("StockId")
		if profiles[key].replica then continue end
		for _,id in sets do
			local d=bind(template)
			local g=d.group
			local offset=0
			for _,p in d.model:GetDescendants() do
				if p:IsA("BasePart") and p.Name=="Connect" and p:GetAttribute("StockCoupler") then
					offset=math.max(offset,d.base.X-p.Position.X)
				end
			end
			assert(offset>0,key)
			for i=#groups[id],1,-1 do
				local car=groups[id][i]
				table.insert(g.order,{sign=1,offset=-(offset+1.05+car.half),car=car})
				offset+=1.05+car.half*2
			end
			g.cars=#g.order
			g.revision={}
			d:ignite()
			d:advance(20)
			d:release()
			local info=assert(g.performance)
			assert(math.abs(info.length-offset*feet)<.01 and info.freight>=0 and info.freight<=1,id)
			local r={engine=key,set=id,weight=info.total,feet=tenth(info.length)}
			local t=simTime
			d.command(1,1,0,false,false)
			repeat
				d:advance(.1)
				assert(d.ready() and d.speed>=0 and simTime-t<150,key.."/"..id.." start")
			until d.speed*MPH>=15-.0001
			r.t15=tenth(simTime-t)
			d.command(0,1,0,false,false)
			d:advance(.6)
			local service=braking(d,false,.1)
			local dump=braking(d,true,.1)
			assert(service.car==64 and service.cyl==64 and service.psi==64,id.." service")
			assert(dump.car==77 and dump.peak==77 and dump.cyl==68 and dump.psi==0,id.." dump")
			assert(service.feet>dump.feet and dump.feet>70 and service.sec<60 and d.speed==0,key.."/"..id.." stop")
			r.service,r.emergency=service.feet,dump.feet
			r.serviceSec,r.emergencySec=service.sec,dump.sec
			table.insert(samples,r)
			d:dispose()
			task.wait()
		end
	end
	for _,cars in groups do cars[1].model:Destroy() end
	folder:Destroy()
	assert(#samples==812,"incomplete load matrix")
	return game.HttpService:JSONEncode({rows=samples})
end
if ...=="consists" then return stockTrials() end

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
	r.lb=d:get("TrainWeightLb")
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
	for i=1,math.round(180/dt) do
		d:advance(dt,dt)
		r.force=math.max(r.force,d:get("RimForceLbf"))
		if d:get("Slipping") then r.slip+=1 end
		local mph=d.speed*MPH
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
	d:dispose()
	return r
end

local function checkPowered(t)
	local spec=profiles[t:GetAttribute("StockId")]
	local a=trial(t,0,.1)
	local b=trial(t,7,.1)
	for _,r in {a,b} do
		assert(r.ready>8 and r.ready<40,r.id.." startup")
		assert(r.reg==8 and r.force>0 and r.force<=spec.pull+13,r.id.." force")
		assert(r.t15 and r.top<=spec.limit+.01 and r.top>=15,r.id.." speed")
		assert(r.reverse<0 and r.rvmax==(spec.reverse or spec.limit) and -r.reverse<=r.rvmax+.01,r.id.." reverse")
		assert(r.service.cyl==64 and r.service.psi==64,r.id.." service")
		assert(r.dump.peak==77 and r.dump.cyl==68 and r.dump.psi==0,r.id.." emergency")
		assert(r.service.feet>r.dump.feet and r.dump.feet>70 and r.service.sec<40,r.id.." distances")
		local airMax=if spec.hp then 135 else 115
		assert(r.air>=90 and r.air<=airMax and r.mrp>=airMax-12 and r.mrp<=airMax,r.id.." compressor")
		if spec.hp then
			assert(not r.boiler and not r.cutoff and not r.glass,r.id.." diesel steam state")
			assert(r.fuel<spec.tankGal and r.flow>spec.idleGPH and r.flow<=spec.ratedGPH,r.id.." fuel under load")
		else
			assert(r.boiler<=spec.psi and r.boiler>=.90*spec.psi,r.id.." initial pressure")
			assert(r.finalPSI<=spec.psi and r.finalPSI>=.80*spec.psi,r.id.." sustained pressure")
			assert(r.glass>40 and r.glass<80 and r.remainingCoal<spec.coal and r.remainingGal<spec.gallons,r.id.." firing")
		end
	end
	assert(a.lb==spec.weight and b.lb-a.lb==602000,a.id.." load")
	assert(a.service.car==0 and b.service.car==64 and b.dump.car==77,a.id.." trailer air")
	assert(b.t15>a.t15 and b.service.feet>a.service.feet and b.dump.feet>a.dump.feet,a.id.." loaded performance")
	assert(a.top>.95*spec.limit,a.id.." light speed")
	return {id=a.id,kind=a.type,light=a,loaded=b}
end
local function checkReplica(t,helper)
	local d=bind(t)
	local id=d.model:GetAttribute("StockId")
	assert(d.spec.replica and d:get("RequiresHelper") and not d:get("HelperConnected"),id)
	d.model:SetAttribute("PowerMultiplier",10)
	d.model:SetAttribute("Horsepower",3500)
	d.model:SetAttribute("TractiveEffort",80000)
	d.model.RailEngine.CFrame=CFrame.Angles(0,0,-.04)
	d.start("Fire")
	d.control("Pump")
	d.update(1,1,0,true,true,false,true)
	d.command(1,1,0,true,false)
	d:advance(45)
	assert(not d.ready() and d.speed==0 and not d:get("FireLit") and not d:get("EngineRunning") and not d:get("BoilerPSI") and d:get("RimForceLbf")==0,id.." powered")
	local lead=bind(helper)
	d.model.RailEngine.CFrame=CFrame.identity
	setup(lead,3,d)
	assert(d:get("HelperConnected"),id.." helper")
	lead:ignite()
	lead:advance(14)
	lead:release()
	lead.command(1,1,0,false,false)
	d.command(1,-1,0,false,false)
	lead:advance(90)
	assert(d.speed<0 and d.speed==-lead.speed and d:get("Direction")==-1,id.." follow")
	assert(not d.ready() and d:get("RimForceLbf")==0 and not d:get("BoilerPSI") and d:get("BrakePipePSI")==90,id.." towed air")
	assert(lead:get("Engines")==1 and lead:get("Cars")==4 and lead:get("EnginesReady")==1,id.." consist count")
	assert(lead:get("TrailingWeightLb")==258000+d.spec.weight and lead:get("LimitMPH")==20,id.." limit")
	local speed=tenth(lead.speed*MPH)
	assert(speed>5 and speed<=20,id.." speed")
	lead.command(0,1,1,false,false)
	lead:advance(25)
	assert(d.speed==0 and d:get("CylinderPSI")==64,id.." service")
	lead.command(0,1,1,false,true)
	lead:advance(8)
	assert(d:get("CylinderPSI")==77,id.." dump")
	setup(d,0)
	d.command(1,-1,0,false,false)
	d:advance(20)
	assert(not d:get("HelperConnected") and d.speed==0 and d:get("BrakePipePSI")==0 and d:get("AirPSI")==0,id.." parted")
	d:dispose()
	lead:dispose()
	return {id=id,kind=d.spec.family,towed=speed,solo=0,parted=0}
end

local byID={}
for _,t in templates do byID[t:GetAttribute("StockId")]=t end
for _,t in templates do
	local id=t:GetAttribute("StockId")
	local spec=profiles[id]
	if spec.replica then
		table.insert(results,checkReplica(t,byID[if id=="stock-017" then "stock-093" else "stock-094"]))
	else
		table.insert(results,checkPowered(t))
	end
	task.wait()
end
assert(#results==60)

-- Exercise the real cab commands once per distinct set of ratings.
local function exercise(t)
	local d=bind(t,7)
	local spec=d.spec
	local key=spec.class or spec.family
	local r={type=key}
	d:ignite()
	d:advance(22)
	d:release()
	d.start("Independent",1)
	d:advance(4)
	r.independent=d:get("CylinderPSI")
	assert(r.independent==(if spec.hp then 50 else 45) and d:get("BrakePipePSI")==90 and d:get("CarCylinderPSI")==0,key.." independent")
	d.command(1,1,0,false,false)
	d:advance(1)
	assert(d:get("Regulator")==0 and d.speed==0,key.." brake override")
	d.start("Independent",0)
	d:advance(6)
	assert(d:get("Regulator")==0 and d.speed==0 and d:get("CylinderPSI")==0,key.." brake release")
	d.command(0,1,.25,false,false)
	d:advance(.5)
	assert(d:get("RearPipePSI")>d:get("BrakePipePSI"),key.." tail response")
	d:advance(5)
	assert(d:get("CylinderPSI")==16 and d:get("CarCylinderPSI")==16,key.." first set")
	d:release()
	local function slope(y)
		local cf=CFrame.Angles(0,0,math.asin(y))
		d.model.RailEngine.CFrame=cf
		for _,body in d.frames do body.CFrame=cf end
		d.speed,d.rim=13/MPH,13/MPH
		d:advance(5)
		return math.round(d.speed*MPH*10)/10
	end
	r.flat,r.up,r.down=slope(0),slope(.02),slope(-.02)
	assert(r.up<r.flat and r.down>r.flat,key.." gradient")
	slope(0)
	d.speed,d.rim=0,0
	d.model:SetAttribute("RailAdhesion",.45)
	d.command(1,1,0,false,false)
	local slipping=false
	for i=1,30 do
		d:advance(.1)
		assert(d:get("Slipping")==(math.abs(d.rim)>math.abs(d.speed)+1.65),key.." slip frame "..i)
		if not slipping and d:get("Slipping") then r.slipAt=i/10 end
		slipping=slipping or d:get("Slipping")
	end
	assert(slipping,key.." low grip")
	d.command(1,1,0,true,false)
	d:advance(.4)
	assert(not d:get("Slipping") and d:get("Sanding"),key.." sand")
	d.model:SetAttribute("RailAdhesion",1)
	local function hold(seconds,mph)
		for _=1,math.round(seconds*10) do
			d.speed,d.rim=mph/MPH,mph/MPH
			d:advance(.1)
		end
	end
	hold(6,15)
	if spec.hp then
		assert(not d:get("ExhaustClock") and not d:get("SafetyValves") and not d:get("Drain") and not d:get("BoilerPSI"),key.." diesel events")
		local last=0
		d.command(0,1,0,false,false)
		hold(4,15)
		d.command(1,1,0,false,false)
		hold(2,15)
		r.risingRPM=d:get("EngineRPM")
		r.risingForce=d:get("RimForceLbf")
		hold(4,15)
		assert(r.risingRPM<d:get("EngineRPM") and r.risingForce<d:get("RimForceLbf"),"governor response")
		r.notches={}
		r.rpm={}
		d.command(0,1,0,false,false)
		hold(4,15)
		assert(d:get("EngineRPM")==spec.idleRPM,"diesel idle")
		for notch=1,8 do
			d.command(notch/8,1,0,false,false)
			hold(2,15)
			local force=d:get("RimForceLbf")
			assert(force>last and d:get("Regulator")==notch,key.." notch "..notch)
			local rpm=d:get("EngineRPM")
			assert(math.abs(rpm-(spec.run1+(spec.maxRPM-spec.run1)*(notch-1)/7))<=2.5,key.." rpm "..notch)
			table.insert(r.rpm,rpm)
			table.insert(r.notches,force)
			last=force
		end
		local at15=if spec.fieldUp then 6200 else 16375
		assert(math.abs(last-at15)<=13,key.." power at 15 mph")
		assert(d:get("MotorLoadPct")==math.round(100*at15/spec.continuous),key.." traction load")
		r.pullAt={}
		local function check(mph,expected)
			hold(2,mph)
			local force=d:get("RimForceLbf")
			assert(math.abs(force-expected)<=50,key.." at "..mph.." mph "..force)
			table.insert(r.pullAt,{mph,force})
		end
		if spec.transitionUp then
			assert(d:get("SeriesParallel"),"series-parallel")
			hold(2,5)
			assert(d:get("SeriesParallel")==false,"return to series")
			check(2,57650)
			check(7,31200)
			assert(d:get("MotorLoadPct")==100,key.." NYC continuous")
			check(15,16375)
		else
			assert(d:get("ReducedField")==false,key.." full field")
			check(2,22137)
			check(4,20950)
			check(6,15600)
			check(7.2,13000)
			assert(d:get("MotorLoadPct")==100,key.." GS-4 continuous")
			check(10,9500)
			check(15,6200)
			check(16,5850)
			assert(d:get("ReducedField")==true,key.." field shunt")
			check(20,4875)
			check(30,2900)
			check(14.5,6450)
			assert(d:get("ReducedField")==true,key.." field held")
			check(12,7950)
			assert(d:get("ReducedField")==false,key.." field restored")
		end
	else
		local clock=d:get("ExhaustClock")
		local beats=clock.Z*2*math.pi*d.model:GetAttribute("RollingRadius")/(15/MPH)
		assert(math.abs(beats-4)<.001,key.." exhaust")
		r.beats=math.round(beats)
		d.start("Cutoff",0)
		hold(4,7)
		local short=d:get("RimForceLbf")
		assert(d:get("CutoffPct")==15 and not d:get("AutoGear"),key.." short cutoff")
		d.start("Cutoff",1)
		hold(4,7)
		assert(d:get("CutoffPct")==75 and d:get("RimForceLbf")>short,key.." long cutoff")
		d.start("GearAuto")
		d.start("Drain")
		d:advance(.2)
		assert(d:get("Drain") and d:get("AutoGear"),key.." manual drain")
		d:advance(5)
		assert(not d:get("Drain"),key.." drain closed")
		d.command(0,1,1,false,false)
		d:advance(18)
		d.start("Auto",false)
		d.start("Draft",1)
		d.start("Stoker",.48)
		d.start("Injector",0)
		local peak=0
		for _=1,450 do
			d:advance(.1)
			peak=math.max(peak,d:get("SafetyValves"))
			assert(d:get("BoilerPSI")<=spec.psi,key.." pressure cap")
		end
		r.safeties=peak
		r.glassBeforeFeed=d:get("WaterGlass")
		assert(peak==2,key.." valve lifts "..peak)
		d.start("Draft",.1)
		d.start("Injector",1)
		local glass=d:get("WaterGlass")
		d:advance(10)
		assert(d:get("SafetyValves")==0 and d:get("WaterGlass")>glass and d:get("WaterGallons")<spec.gallons,key.." injector and reseat")
		r.glassAfterFeed=d:get("WaterGlass")
		local stamp=d:get("RefilledAt")
		d.speed,d.rim=2,2
		d.start("Refill",true)
		assert(d:get("RefilledAt")==stamp,key.." moving refill")
		d.speed,d.rim=0,0
		d.start("Injector",0)
		d.start("Stoker",0)
		d.start("Refill",true)
		d:advance(.1)
		assert(d:get("CoalPounds")==spec.coal and d:get("WaterGallons")==spec.gallons and math.abs(d:get("WaterGlass")-r.glassAfterFeed)<=1,key.." refill")
	end
	d:dispose()
	return r
end
local checked={}
for _,t in templates do
	local p=profiles[t:GetAttribute("StockId")]
	local k=p.class or p.family
	if p.replica or checked[k] then continue end
	checked[k]=exercise(t)
end

local function lowWater()
	local d=bind(byID["stock-094"])
	d:ignite()
	d:advance(18)
	d.start("Auto",false)
	d.start("Injector",0)
	d.start("Draft",.60)
	d.start("Stoker",.46)
	d:release()
	d.command(1,1,0,false,false)
	d.start("Cutoff",1)
	local initial=d:get("BoilerPSI")
	for _=1,180 do
		d:advance(1)
		if d:get("LowWater") then break end
	end
	d:advance(.2)
	assert(d:get("LowWater") and not d.ready() and d:get("RimForceLbf")==0 and d:get("Brake")==4,"low water cutoff")
	local low=d:get("BoilerPSI")
	assert(low<initial-10,"long cutoff must consume pressure")
	d.start("Auto",true)
	d:advance(70)
	assert(d.ready() and not d:get("LowWater") and d.speed==0 and d:get("WaterGlass")>50 and d:get("BoilerPSI")>low,"injector recovery")
	local recovered=d:get("BoilerPSI")
	d:dispose()
	return {before=initial,low=low,recovered=recovered}
end

local function combined()
	local a=bind(byID["stock-001"])
	local b=bind(byID["stock-053"])
	setup(a,7,b)
	a:ignite()
	a:advance(22)
	a:release()
	a.command(1,1,0,false,false)
	a:advance(28)
	assert(b.ready() and b:get("Direction")==-1 and b:get("Regulator")==8 and b:get("RimForceLbf")>0,"diesel helper")
	assert(a:get("LimitMPH")==30 and a:get("EnginesReady")==2 and b:get("EnginesReady")==2,"helper limit")
	local mph=math.round(a.speed*MPH*10)/10
	local lbs=a:get("TrainWeightLb")
	assert(lbs==1064250 and b:get("TrainWeightLb")==lbs and b.speed==-a.speed,"helper weight")
	a.control("Independent",.5)
	a:advance(3)
	assert(b:get("Independent")==4 and b:get("RimForceLbf")==0 and b:get("CarCylinderPSI")==0,"helper independent")
	a.control("Independent",0)
	a:advance(3)
	setup(a,5)
	a:advance(.1)
	assert(a:get("Emergency") and a:get("TrainParted"),"moving cut")
	a.command(1,1,0,false,false)
	a:advance(30)
	assert(a:get("Emergency") and a.speed==0,"latched emergency")
	a:release()
	assert(not a:get("TrainParted"),"parted reset")
	a:dispose()
	b:dispose()
	return {weight=lbs,mph=mph}
end

local function freight()
	local d=bind(byID["stock-076"],7)
	for _,body in d.frames do body:SetAttribute("StockId","stock-028") end
	d:ignite()
	d:advance(20)
	local fs=braking(d,false,.1)
	local em=braking(d,true,.1)
	assert(d:get("TrailingWeightLb")==1015000 and fs.feet>em.feet and fs.car==64 and em.car==77,"freight")
	d:dispose()
	return {service=fs,dump=em}
end
-- Independent checks of reservoir depletion, emergency valve behavior,
-- brake shoes, grade, adhesion, speed limiting, refill and time-step error.
local function pressureTest()
	local d=bind(byID["stock-077"],7)
	d:ignite()
	d:advance(20)
	d:release()
	local data={}
	for _,n in {.25,.5,.75,1} do
		d.command(0,1,n,false,false)
		d:advance(6)
		local v=d:get("CarCylinderPSI")
		assert(v==64*n and d:get("CylinderPSI")==v,"graduated brake")
		table.insert(data,v)
	end
	assert(d:get("AuxiliaryPSI")==64)
	d.command(0,1,0,false,false)
	d:advance(2)
	d.command(0,1,1,false,false)
	d:advance(10)
	local reapplied=d:get("CarCylinderPSI")
	assert(reapplied>0 and reapplied<64,"early reapplication")
	d:release()
	d.command(0,1,1,false,false)
	d:advance(11)
	assert(d:get("CarCylinderPSI")==64 and d:get("AuxiliaryPSI")==64,"recharge")
	d.command(0,1,1,false,true)
	d:advance(4)
	assert(d:get("CylinderPSI")==77 and d:get("CarCylinderPSI")==77,"peak")
	d:advance(20)
	assert(d:get("CylinderPSI")==68 and d:get("CarCylinderPSI")==77 and d:get("RearPipePSI")==0,"emergency retention")
	d:release()
	d.model:SetAttribute("RailAdhesion",.45)
	d.speed,d.rim=8/MPH,8/MPH
	d.command(0,1,1,false,true)
	local slide=false
	for _=1,90 do
		d:advance(.1)
		assert(d:get("Sliding")==(d.speed>3 and d.rim==0),"locked axle indication")
		if d:get("Sliding") then slide=true break end
	end
	assert(slide,"poor rail")
	d.command(0,1,1,true,true)
	d:advance(.3)
	assert(not d:get("Sliding") and d:get("Sanding"),"slide recovery")
	d:dispose()
	return {graduated=data,reapplied=reapplied,recharged=64,slide=slide,peak=77,settled=68,cars=77}
end
local function envelope(t)
	local d=bind(t,7)
	local spec=d.spec
	local r={id=d.model:GetAttribute("StockId")}
	d:ignite()
	d:advance(20)
	-- Begin at the rated maximum on level tangent. This need not be
	-- sustainable with seven cars. It is an independent stopping test.
	r.service=braking(d,false,.05,spec.limit)
	r.dump=braking(d,true,.05,spec.limit)
	assert(r.service.feet>r.dump.feet and r.service.sec<200 and r.dump.sec<200,r.id.." rated speed braking")
	d:release()
	d.command(1,1,0,false,false)
	d:advance(600)
	r.mph=tenth(d.speed*MPH)
	r.boiler=d:get("BoilerPSI")
	r.coal=d:get("CoalPounds")
	r.water=d:get("WaterGallons")
	r.fuel=d:get("FuelGallons")
	assert(d.ready() and r.mph>15 and r.mph<=spec.limit+.01 and d:get("AirPSI")>=90,r.id.." endurance")
	if not spec.hp then
		assert(r.water>0 and r.water<spec.gallons and r.coal>0 and r.coal<spec.coal,r.id.." stores")
		assert(r.boiler>.8*spec.psi and r.boiler<=spec.psi,r.id.." pressure")
	end
	d.command(0,1,1,false,true)
	d:advance(200)
	assert(d.speed==0,r.id.." runaway")
	d:dispose()
	task.wait()
	return r
end
local function brakeAtInterval(dt)
	local d=bind(byID["stock-001"],7)
	d:ignite()
	d:advance(25)
	local service=braking(d,false,dt)
	local dump=braking(d,true,dt)
	d:dispose()
	return {dt=dt,service=service.feet,dump=dump.feet}
end
checked.step={}
for _,dt in {.025,.05,.1,.16} do
	local sample=brakeAtInterval(dt)
	table.insert(checked.step,sample)
	for _,k in {"service","dump"} do
		assert(math.abs(sample[k]/checked.step[1][k]-1)<.02,"inconsistent interval")
	end
end
checked.air=pressureTest()
checked.envelope={}
for _,t in templates do
	local spec=profiles[t:GetAttribute("StockId")]
	local k=spec.class or spec.family
	if not spec.replica and not checked.envelope[k] then checked.envelope[k]=envelope(t) end
end
local function motorCheck(id)
	local spec=profiles[id]
	local motor=require(folder.RailPerformance).motors(spec)
	local r={}
	if spec.hourly then
		local at
		for i=1,3610 do
			local _,_,limited=motor(0,spec.hourly,1)
			if limited then at=i break end
		end
		assert(math.abs(at-3600)<=2,"hourly rating")
		r.hour=at
		motor=require(folder.RailPerformance).motors(spec)
	else
		local function step(mph)
			local force,_,_,connected=motor(mph/MPH,15000,.1)
			return force,connected
		end
		local a,first=step(9.3)
		local b,second=step(9.4)
		local _,held=step(6.2)
		local _,back=step(6.1)
		assert(a==15000 and b<a and not first and second and held and not back,"SW8 transition")
		r.up,r.down=9.4,6.1
		motor=require(folder.RailPerformance).motors(spec)
	end
	for i=1,3600 do
		local force,pct,limited=motor(0,spec.pull,1)
		if i==1 then assert(force==spec.pull and pct>100,"starting torque") end
		if limited then
			assert(force==spec.continuous and pct==100,"load limit")
			r.limit,r.at=force,i
			break
		end
	end
	assert(r.at and r.at>60 and r.at<3600,"thermal limit")
	for _=1,300 do motor(0,0,1) end
	local after,_,hot=motor(0,spec.pull,1)
	assert(not hot and after==spec.pull,"cooling")
	r.recovered=after
	return r
end
checked.motors={ge=motorCheck("stock-053"),sw=motorCheck("stock-076")}
local function fuelCheck(id)
	-- Give one detached test engine a small initial charge. Restore
	-- capacity before running. All fuel use goes through the real governor.
	local spec=profiles[id]
	local full=spec.tankGal
	spec.tankGal=.28
	local d=bind(byID[id],7)
	spec.tankGal=full
	local function fuel() return d:get("FuelGallons") end
	assert(d:get("FuelGPH")==0 and fuel()==.28,"cold tank")
	d:ignite()
	d:advance(4)
	local r={idle=d:get("FuelGPH"),capacity=full}
	assert(r.idle==spec.idleGPH,"idle fuel")
	d:release()
	d.command(1,1,0,true,false)
	r.peak=0
	for _=1,1300 do
		d:advance(.1)
		r.peak=math.max(r.peak,d:get("FuelGPH"))
		if d:get("FuelEmpty") then break end
	end
	r.emptySpeed=tenth(d.speed*MPH)
	assert(r.peak>r.idle and r.peak<=spec.ratedGPH and fuel()==0 and r.emptySpeed>2,"no depletion")
	assert(not d.ready() and not d:get("EngineRunning") and d:get("EngineRPM")==0 and d:get("RimForceLbf")==0,"dry traction")
	d.start("Refill")
	d.start("Fire")
	d:advance(.2)
	assert(fuel()==0 and not d.ready() and d:get("FuelGPH")==0,"moving refill")
	d:advance(65)
	assert(d.speed==0 and d:get("Regulator")==0 and d:get("Brake")==4,"empty stop")
	d.command(0,0,0,false,false)
	d.start("Refill")
	assert(fuel()==0,"refill without brakes")
	d.command(0,0,1,false,false)
	d.start("Refill")
	assert(not d:get("FuelEmpty") and fuel()==full and not d:get("EngineRunning"),"fill tank only")
	d:ignite()
	d:release()
	d.command(1,1,0,false,false)
	d:advance(95)
	r.restart=tenth(d.speed*MPH)
	r.after=fuel()
	assert(r.restart>10 and r.after<full and r.after>full-2,"restarted")
	d:dispose()
	return r
end
checked.fuel={ge=fuelCheck("stock-053"),sw=fuelCheck("stock-076")}
local function recharge(t)
	local d=bind(t,7)
	local hp=d.spec.hp
	d:ignite()
	d:advance(18)
	d:release()
	local full=if hp then 135 else 115
	local low=if hp then 115 else 105
	local r={full=full,cutIn=low}
	-- A service set followed by a dump empties the line. Release and
	-- read the actual pump state, not a synthetic refill.
	d.command(0,1,1,false,false)
	d:advance(10)
	d.command(0,1,1,false,true)
	d:advance(20)
	d.command(0,1,0,false,false)
	local on=false
	r.min=full
	for i=1,1200 do
		d:advance(.1)
		local mr=d:get("AirPSI")
		r.min=math.min(r.min,mr)
		assert(mr<=full and d.ready(),"supply")
		if d:get("Compressor") then on=true elseif on then
			r.secondCutout=i/10
			assert(mr==full and d:get("RearPipePSI")==90,"cutout")
			break
		end
	end
	assert(r.secondCutout and r.min<=low and r.min>=80 and r.secondCutout>4,t.Name.." compressor "..game.HttpService:JSONEncode(r))
	local flow=require(folder.RailPerformance).compressor
	local slow,cost=flow(d.spec,d.spec.idleRPM or 0,.6)
	local fast=flow(d.spec,d.spec.maxRPM or 0,1)
	assert(fast>slow and slow>0 and (if hp then cost==0 else cost>0),"compressor rate")
	r.lowRate,r.highRate=slow,fast
	d:dispose()
	return r
end
local recovery={}
for _,t in templates do
	local spec=profiles[t:GetAttribute("StockId")]
	local key=spec.class or spec.family
	if not spec.replica and not recovery[key] then recovery[key]=recharge(t) end
end
checked.recovery=recovery
checked.water=lowWater()
checked.pair=combined()
checked.freight=freight()
folder:Destroy()
return game.HttpService:JSONEncode({fleet=results,checks=checked})
