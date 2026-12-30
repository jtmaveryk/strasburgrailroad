-- Calibrated Rail Drive only. Ratings are US customary. Dynamic inputs and
-- outputs are studs/s, studs/s^2, normalized controls, and pounds-force.
local Profiles=require(script.Parent.RailProfiles)
local Perf={}
local MPH=(56/12)/6.4*3600/5280
local G=32.174*6.4/(56/12)

-- Engine and tender axles, approximate frontal area (square feet). The two
-- event replicas roll on their modeled chassis and have no traction.
local running={
	M={10,120}, ["E-10-a"]={8,110}, ["O-9-a"]={7,108}, J={14,148},
	D16sb={8,112}, K4s={10,140}, Atlantic={9,123}, A5s={6,105}, A4b={6,102},
	Porter={3,87}, Lady={2,68}, Dummy={3,85}, Percy={2,67},
	["GE 44-ton"]={4,116}, SW8={4,130},
}

-- Gross lb per car, axles, frontal area in ft^2 and estimated net brake
-- ratio at 50 psi cylinder pressure. A flat has the same rigging loaded
-- and empty. Resolve each car separately so it can leave the original set.
local cars={
	[4]={90000,4,128,.155}, [18]={60000,4,65,.325},
	[19]={150000,4,93,.130}, [20]={150000,4,93,.130},
	[26]={86000,4,115,.190}, [28]={145000,4,110,.135},
	[29]={88000,4,115,.190}, [32]={115000,4,107,.155},
	[33]={115000,4,107,.155}, [56]={120000,4,127,.185},
	[58]={113000,4,123,.198}, [61]={85000,4,113,.190},
	[90]={112000,4,123,.198}, [98]={76000,4,99,.180},
}
local passenger={[26]=true,[29]=true,[56]=true,[58]=true,[61]=true,[90]=true}
local caboose={48000,4,91,.195}
local fallback={90000,4,112,.175}

local function carData(car)
	local id=tonumber((car.model:GetAttribute("StockId") or ""):match("stock%-(%d+)$"))
	if id==4 and car.unit.Name=="Model" then return caboose,true end
	if (id==19 or id==20) and not car.unit:FindFirstChild("Stakes") then return cars[18],true end
	return cars[id] or fallback,not passenger[id]
end

function Perf.spec(model)
	return Profiles[model:GetAttribute("StockId")]
end

-- Davis rolling and air resistance, accumulated once per consist revision.
-- A, B, C are in lb, lb/mph and lb/mph^2 respectively, for the whole train.
function Perf.consist(group)
	if group.performance then return group.performance end
	local train={engine=0,trailing=0,A=0,B=0,C=0,carBrake=0,rotating=0,sections={},replicas=0,unpowered=0,length=0,freight=0}
	local function add(root,sign,lb,axles,area,isCar,first)
		local tons=lb/2000
		train.A+=1.3*tons+29*axles
		train.B+=(if isCar then .045 else .03)*tons
		train.C+=(if first then .0024 else .0005)*area
		if root then table.insert(train.sections,{root=root,weight=lb*sign}) end
	end
	for i,d in group.engines do
		if not d.model:GetAttribute("RailCalibration") then return nil end
		local spec=Perf.spec(d.model)
		local data=running[spec.family]
		if spec.replica then
			train.replicas+=1
			train.unpowered+=spec.weight
		end
		if i>1 then
			local reach=math.abs(d.offset or 0)+(d.rear or 0)
			train.length=math.max(train.length,if reach>0 then reach*56/12/6.4 else 55*(i-1))
		end
		train.engine+=spec.weight
		train.rotating+=spec.weight*(if spec.hp then .07 else .095)
		add(d.model:FindFirstChild("RailEngine"),d.sign,spec.weight,data[1],data[2],false,i==1)
	end
	for _,entry in group.order do
		local car=entry.car
		local data,isFreight=carData(car)
		local weight=data[1]
		local reach=math.abs(entry.offset or 0)+(car.half or 0)
		train.length=math.max(train.length,if reach>0 then reach*56/12/6.4 else group.cars*60)
		if isFreight then train.freight+=weight end
		train.trailing+=weight
		train.rotating+=weight*.05
		train.carBrake+=weight*data[4]*64/50
		-- WheelsetCount counts separately animated axles only. Fused
		-- wheels on older meshes still contribute to journal resistance.
		local axles=math.max(data[2],car.body and car.body:GetAttribute("WheelsetCount") or 0)
		add(car.body,entry.sign,weight,axles,data[3],true,false)
	end
	train.total=train.engine+train.trailing
	train.inertia=train.total+train.rotating
	train.ratio=train.trailing/train.engine
	train.freight/=math.max(1,train.trailing)
	group.performance=train
	return train
end

-- For the 90 psi setting, service equalization is 64 psi. Emergency
-- also uses the emergency reservoir (77 psi with both fully charged).
-- Interpolate pressure snapshots at the midpoint and at the last car.
-- Approximate AB freight and faster passenger cylinder build-up separately.
local function approach(x,y,step)
	return x+math.clamp(y-x,-step,step)
end

function Perf.air(spec)
	-- Representative quick independent setting and ET-type distributing
	-- valve. A full independent application takes about three seconds.
	local independentMax=(if spec.hp then 50 else 45)/64
	local dumpTime=0
	local history={}
	local clock=0
	local first=1
	local last=0
	local primed=false
	local prev
	local a={pipe=0,tail=0,auxiliary=0,emergency=0,engine=0,cars=0}
	local function delayed(lag)
		local t=clock-lag
		for i=last-1,first,-1 do
			local p=history[i]
			if p.t<=t then
				local q=history[i+1]
				return p.psi+(q.psi-p.psi)*math.min(1,(t-p.t)/(q.t-p.t))
			end
		end
		return history[first].psi
	end

	function a:step(train,count,dt,air,brake,independent,dump,added)
		local length=if train then train.length else count*60
		if prev~=train or added>0 then
			-- Take on an uncharged cut without creating or losing the head
			-- pressure history every tick. A revision can also be a cab swap.
			prev=train
			if added>0 and primed then
				self.tail=math.max(0,self.tail-3*added)
				self.auxiliary=math.min(self.auxiliary,self.tail)
				self.emergency=math.min(self.emergency,self.tail)
			end
			table.clear(history)
			first,last=1,1
			history[1]={t=clock,psi=self.tail}
		end
		clock+=dt
		local target=math.min(air,if dump then 0 elseif not primed then 90 else 90-26*brake)
		local before=self.pipe
		local charge=14/(1+.055*count)
		self.pipe=approach(before,target,dt*(if target>before then charge elseif dump then 94 else 6))
		air=math.max(0,air-math.max(0,self.pipe-before)*(.075+.014*math.min(count,20)))
		local lag=length/(if dump then 925 else 500)
		last+=1
		history[last]={t=clock,psi=self.pipe}
		while first+1<last and history[first+1].t<clock-length/500-.1 do
			history[first]=nil
			first+=1
		end
		self.tail=delayed(lag)
		local avg=delayed(lag*.5)
		if not primed then
			self.auxiliary,self.emergency=avg,avg
			if self.tail>=89.95 and air>=90 then primed=true end
		end
		local fraction=if train then train.freight else 0
		local reduction=if primed then math.clamp((90-avg)/26,0,1) else 0
		-- The emergency valve cannot react before the wave reaches it.
		local emergency=dump and primed and avg<self.auxiliary-.05
		local request=if emergency then 77/64 else reduction
		local seconds=if emergency then 3+6*fraction elseif request>self.cars then 5+10*fraction else 5+3*fraction
		local change=approach(self.cars,request,dt*(if emergency then 77/64 else 1)/seconds)-self.cars
		if change>0 then
			if emergency then
				local ratio=64/77
				change=math.min(change,(self.auxiliary+self.emergency)/26)
				local use=math.min(self.auxiliary,26*change*ratio)
				local extra=math.min(self.emergency,26*change-use)
				self.auxiliary-=use
				self.emergency-=extra
				change=(use+extra)/26
			else
				change=math.min(change,math.max(0,self.auxiliary-avg)/26)
				self.auxiliary-=26*change
			end
		end
		self.cars=math.clamp(self.cars+change,0,77/64)
		-- A car can vent its cylinder faster than it can replace that
		-- air through the charging choke. Reapply early and the auxiliary
		-- equalizes below the previous full-service cylinder pressure.
		local recharge=dt*(3.3-.9*fraction)/(1+.05*count)
		if avg>self.auxiliary then self.auxiliary=math.min(avg,self.auxiliary+recharge) end
		if avg>self.emergency then self.emergency=math.min(avg,self.emergency+recharge*.6) end
		local full=if primed then math.clamp((90-self.pipe)/26,0,1) else 0
		dumpTime=if dump then dumpTime+dt else 0
		-- Only the locomotive valve blows down after the initial emergency
		-- peak. The train cylinders continue to hold their reservoir charge.
		local peak=77-9*math.clamp((dumpTime-5)/15,0,1)
		local requestLoco=if dump then peak/64 else math.max(full,independent*independentMax)
		local old=self.engine
		local rate=if dump then .55 elseif independent*independentMax>full then independentMax/3 else .31
		self.engine=approach(old,math.min(requestLoco,air/64),dt*rate)
		air=math.max(0,air-math.max(0,self.engine-old)*2.2)
		return air,not primed
	end
	return a
end

function Perf.limit(group,direction)
	local ceiling=math.huge
	for _,d in group.engines do
		local limit=d.speedLimit
		local spec=Perf.spec(d.model)
		if spec.reverse and direction*d.sign<0 then limit*=spec.reverse/spec.limit end
		ceiling=math.min(ceiling,limit)
	end
	return ceiling
end

function Perf.slope(train,direction)
	local sum=0
	for _,s in train.sections do sum+=s.root.CFrame.RightVector.Y*s.weight end
	return direction*sum/train.total
end

-- At long cutoff the engine runs out of evaporation capacity well before
-- it runs out of wheel speed. Shorten admission for roughly constant flow.
function Perf.cutoff(spec,speed)
	local base=375*spec.railHP/spec.pull
	return math.clamp(.75*base/math.max(base,MPH*speed),.15,.75)
end

-- Boiler demand in fractions of rated evaporation. Scale estimated
-- standby losses with surface area, with a separate allowance for
-- coasting. Table IV, Railway Age, 20 February 1920 (500/950 lb/h).
function Perf.standby(spec)
	-- The class M reference is 1,350 rail hp x 27 lb per hp-h.
	-- 11.8% of that rate at 8.65 lb water per lb coal gives 497 lb/h.
	return .118*(36450/(spec.railHP*spec.waterRate))^(1/3)
end
function Perf.consumption(spec,rim,chest,pressure,cutoff,psi,standby)
	local mph=rim*MPH
	local rest=standby*(1+.9*math.min(mph/10,1))
	local sweep=mph*spec.pull/(375*spec.railHP)*cutoff/.75
	-- Cylinder filling follows approximate absolute admission pressure.
	-- Fade out at a shut regulator. Do not use gauge pressure as density.
	local gauge=chest*pressure
	local admitted=(gauge*psi+14.7*math.min(1,gauge/.125))/(psi+14.7)
	local work=(.06*gauge+sweep*admitted)/1.06
	-- Estimate extra condensation at part load. Once steam use
	-- exceeds rated output, long admission can outpace the boiler.
	return work+math.max(0,1-work)*(rest+.25*work)
end
-- A given fire evaporates fewer pounds of water per pound of coal
-- at high firing rates. Interpolate from excursion service to the
-- class estimate at rated output. Manual firing uses the actual firebed.
function Perf.firing(spec,demand)
	local full=spec.waterRate/spec.coalRate
	local efficiency=8.65-(8.65-full)*math.min(1,demand*demand)
	return math.min(1,demand*full/efficiency)
end

-- The boiler glass and grate respond quickly enough for manual firing.
-- Convert their replenishment to physical reserve fractions. A sustained
-- full-output hour consumes railHP * rate lb, with 8.34 lb/US gallon.
function Perf.stores(spec)
	local water=spec.railHP*spec.waterRate/(8.34*spec.gallons*3600)
	local coal=spec.railHP*spec.coalRate/(spec.coal*3600)
	return water/.00330,coal/.00392
end

-- Current / cylinder limit at low speed, wheel horsepower at high speed.
-- A notch on a diesel commands generator load, not cylinder expansion.
local notchPower={0,.085,.175,.285,.41,.55,.70,.85,1}
local function notch(value)
	local pos=math.clamp(value*8,0,8)
	local i=math.min(7,math.floor(pos))
	return notchPower[i+1]+(notchPower[i+2]-notchPower[i+1])*(pos-i)
end
-- RPM follows the governor. The first SW8 power command connects the
-- generator at idle. Quantize NYC's pneumatic handle and the GE's
-- latched throttle to the same eight keyboard inputs.
function Perf.governor(spec,rpm,regulator,dt)
	local first,top=spec.run1,spec.maxRPM
	local target=if regulator<=0 then spec.idleRPM else first+(top-first)*math.max(0,regulator*8-1)/7
	local nextRPM=approach(rpm,target,dt*(top-spec.idleRPM)/(if target>rpm then 5.5 else 3))
	-- P = torque * angular speed. The fuel rack can open before rpm
	-- settles. Do not hold a starting engine at Run 1 generator load.
	return nextRPM,math.min(1,nextRPM/target)
end
-- Delivery after the quick initial fill. A diesel drives its compressor
-- from the engine. Steam pumps can run at a standstill and slow down if
-- boiler pressure falls. Treat the receivers as one volume. Return psi/s
-- and pump steam consumption as a fraction of rated evaporation.
function Perf.compressor(spec,rpm,pressure)
	local speed=if spec.hp then rpm/spec.maxRPM else pressure/.96
	local flow=spec.compressorCFM*math.clamp(speed,0,1)
	local steam=if spec.hp then 0 else flow*.6*spec.steamPer100/(spec.railHP*spec.waterRate)
	return flow*14.7/(60*spec.receiverFt3),steam
end

-- Estimate fuel flow from actual work at the rail. Generator and motor
-- losses still need power at stall. An unloaded engine at high rpm also
-- burns more than it does at idle. The two GE engines share one tank.
function Perf.fuelRate(spec,rpm,speed,force)
	local load=math.clamp(force*speed*MPH/(375*spec.railHP),0,1)
	local current=math.clamp(force/spec.pull,0,1)
	local revs=math.clamp((rpm-spec.idleRPM)/(spec.maxRPM-spec.idleRPM),0,1)
	local losses=.13*revs+.24*current*current
	return spec.idleGPH+(spec.ratedGPH-spec.idleGPH)*(load+(1-load)*losses)
end
-- GE specification RY-24147-H, p.203. Full power at whole mph, in lbf.
-- Use the full-field branch to the crossover near 15.4 mph and the
-- reduced-field branch above it. Interpolate the scan to about 50 lbf.
local geCurve={
	[0]=26400,26400,26400,23850,20950,18100,15600,13400,11750,10550,
	9500,8650,7950,7250,6700,6200,5850,5600,5350,5100,
	4875,4650,4350,4150,3900,3750,3550,3400,3200,3050,
	2900,2750,2650,2500,2400,2325,
}
local function motorCurve(spec,mph)
	local power=spec.railHP*375
	if spec.fieldUp then
		-- Keep current and generator limiting distinct under live tuning.
		if mph<=2.2 then return 26400*2.2/mph end
		if mph<=3 then return 26400-(26400-geCurve[3])*(mph-2.2)/.8 end
		-- Intersect the GS-4 continuous point in PRR Form 109-M.
		if mph>=7 and mph<8 then
			if mph<=7.2 then return geCurve[7]+(13000-geCurve[7])*(mph-7)/.2 end
			return 13000+(geCurve[8]-13000)*(mph-7.2)/.8
		end
		if mph>35 then return geCurve[35]*35/mph end
		local i=math.min(34,math.floor(mph))
		return math.min(power/mph,geCurve[i]+(geCurve[i+1]-geCurve[i])*(mph-i))
	end
	-- NYC DES-18. Fit the low-speed conversion loss to 31,200 lbf
	-- at 7 mph. Fade it out by 15 mph at estimated road efficiency.
	local loss=power/spec.continuous-7
	return power/(mph+loss*math.clamp((15-mph)/8,0,1))
end
function Perf.pull(spec,speed,rating,hp,chest,effort,grip,sand,inlet,governed)
	local mph=math.max(.01,speed*MPH)
	local engineHP=spec.railHP
	local available
	if hp then
		local curve=motorCurve(spec,mph)*(hp/spec.hp)
		available=math.min(rating*chest,curve*notch(chest)*(governed or 1))
	else
		available=math.min(rating*effort,engineHP*chest*inlet*375/mph)
	end
	local mu=if spec.family=="GE 44-ton" then .30 else .28
	if sand then mu+=.055 end
	local adhesion=spec.drivers*mu*grip
	local peak=if hp then 1 else 1+.11*math.clamp(1-mph/12,0,1)
	return math.min(available,adhesion),available*peak>adhesion*1.001
end

-- Short starting effort must not be available indefinitely at a crawl.
-- Approximate motor heating by current squared, treating torque as a
-- current proxy. Fit the GE time constant to its one-hour rating. The
-- SW8 has an estimated time constant and automatic return to series.
function Perf.motors(spec)
	local continuous=spec.continuous
	local tau=if spec.hourly then -3600/math.log(1-(continuous/spec.hourly)^2) else 2700
	local high,change,heat=false,0,0
	return function(speed,force,dt)
		local mph=speed*MPH
		if spec.fieldUp then
			-- Approximate the GE current relay by the speed at the chart
			-- crossover. Drop back on a pull-down or when power comes off.
			high=force>0 and mph>=(if high then spec.fieldDown else spec.fieldUp)
		elseif spec.transitionUp then
			if (not high and mph>=spec.transitionUp) or (high and mph<=spec.transitionDown) then
				high=not high
				change=.42
			end
			-- Brief unload and recovery while the contactors change over.
			force*=1-.40*change/.42
			change=math.max(0,change-dt)
		end
		local limited=heat>=1 and force>continuous
		if limited then force=continuous end
		local load=force/continuous
		heat=math.min(1,heat+(load*load-heat)*(1-math.exp(-dt/tau)))
		return force,math.round(100*load),limited,high
	end
end

-- FRA Brake System Design Optimization, II, table 2-5. Interpolate
-- the cast iron shoe measurements and hold the last value above 50 mph.
local function friction(mph)
	if mph<5 then return .29-.004*mph end
	if mph<7.5 then return .27-.012*(mph-5) end
	if mph<10 then return .24 end
	if mph<20 then return .24-.005*(mph-10) end
	return .19-.07*math.min(1,(mph-20)/30)
end

-- Approximate shoe load at full automatic service. Compare the resulting
-- retarding force with rail adhesion rather than comparing handle positions.
local engineRatio=.28
function Perf.slide(speed,brake,grip)
	return engineRatio*brake*friction(speed*MPH)>.19*grip
end

-- The caller combines helpers by their actual engine weights. Divide
-- trailing resistance and train brakes between them exactly once.
function Perf.accel(train,spec,speed,force,grade,engineBrake,carBrake,lock,braking)
	local mph=speed*MPH
	local resistance=train.A+train.B*mph+train.C*mph*mph
	resistance+=train.total*.0025*math.max(0,1-mph/4)
	local ratio=if spec.replica then .18*64/50 else engineRatio
	local loco=engineBrake*train.engine*ratio*(if lock then .69 else 1)
	local brakeForce=(loco+train.carBrake*carBrake)*friction(mph)
	local scale=G/train.inertia
	local retard=scale*brakeForce
	return scale*(force*train.engine/spec.weight-resistance-grade*train.total)-retard*braking,retard,scale*(resistance+grade*train.total)
end

-- No regulator, fire or traction connection exists on the two display
-- units. They keep the engine rig (wheels, rods, signals, couplers) but
-- roll solely through follow() on a powered engine's route.
function Perf.display(rail,seat,spec)
	local function set(k,value)
		if seat:GetAttribute(k)~=value then seat:SetAttribute(k,value) end
	end
	local function inert() end
	local function reset()
		-- Leaving the helper seat at a stop does not part its train pipe.
		-- Keep the last brake and reservoir pressures while the consist
		-- is parked. An actual cut invalidates the supply in status().
		if seat:GetAttribute("HelperConnected") then return end
		set("AirPSI",0)
		set("BrakePipePSI",0)
		set("CylinderPSI",0)
		set("Emergency",false)
		set("BrakeLine",20)
		set("Direction",0)
		set("Brake",4)
	end
	set("HelperConnected",false)
	reset()
	set("Ready",false)
	set("PowerLocked",true)
	set("Regulator",0)
	set("RimForceLbf",0)
	set("LightEngineMPH",spec.limit)
	set("LimitMPH",spec.limit)
	rail.speedLimit=spec.limit/MPH
	rail.command,rail.start,rail.reset=inert,inert,reset
	rail.ready=function() return false end
	rail.status=function()
		for _,d in rail.group.engines do
			if not d.model:GetAttribute("DisplayReplica") then
				set("HelperConnected",true)
				return
			end
		end
		set("HelperConnected",false)
		reset()
	end
	rail.sample=function(_,cmd)
		if not cmd then return 0 end
		local level=cmd.carBrake or cmd.br
		set("Brake",math.round(4*cmd.br))
		set("BrakeLine",math.round(20*math.min(level,1)))
		set("CylinderPSI",math.round(64*level))
		set("AirPSI",math.round(cmd.auxiliary or 0))
		set("BrakePipePSI",math.round(cmd.tail or 0))
		set("Direction",cmd.rev*rail.sign)
		set("Emergency",cmd.dump)
		local train=Perf.consist(rail.group)
		if train then
			local a=Perf.accel(train,spec,math.abs(rail.speed),0,cmd.slope,level,level,false,1)
			return a
		end
		return -.115-cmd.retard-44.13*(cmd.slope or 0)
	end
	return inert,inert
end

return Perf
