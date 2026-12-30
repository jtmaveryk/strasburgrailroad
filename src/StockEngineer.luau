-- Engineer V2 controls the powered hinges through GOING. Targets are rim studs/second.
local RunService = game:GetService("RunService")
local Engineer = {}

-- Lightweight coupler graph. Follow incoming and outgoing ropes, including
-- independent cars inside one stock set. Cache each car's fixed physical mass.
local function isPort(part)
	return part and part.Name=="Connect" and part:IsA("BasePart") and
		(part:GetAttribute("StockCoupler") or (part:FindFirstChildOfClass("RopeConstraint") and part:FindFirstChild("Attachment")))
end
local function consist(engine)
	local byPort = {}
	local function index(root)
		local nodes = {}
		local ports = {}
		for _,part in root:GetDescendants() do
			if isPort(part) then
				table.insert(ports,part)
			end
		end
		local multi = root ~= engine and #ports > 2
		for _,port in ports do
			local car = root
			if multi then
				car = port
				while car.Parent ~= root do car = car.Parent end
			end
			local node = nodes[car]
			if not node then
				local mass = 0
				for _,part in car:GetDescendants() do
					if part:IsA("BasePart") and not part.Massless then mass += part:GetMass() end
				end
				node = {ports={}, mass=mass}
				nodes[car] = node
			end
			table.insert(node.ports,port)
			byPort[port] = node
		end
		return nodes[root]
	end
	local home = index(engine)
	return function()
		if not home then return 0,0 end
		local queue,seen = {home},{[home]=true}
		local mass,i = 0,1
		while i <= #queue do
			local node = queue[i]
			i += 1
			for _,port in node.ports do
				local own = port:FindFirstChild("Attachment")
				if not own then continue end
				for _,rope in own:GetConstraints() do
					if not rope:IsA("RopeConstraint") or not rope.Enabled then continue end
					local a = if rope.Attachment0 == own then rope.Attachment1 else rope.Attachment0
					local other = a and a.Parent
					if other==port or not isPort(other) then continue end
					if not byPort[other] then
						local root = other
						while root and root.Parent ~= workspace do root = root.Parent end
						if root and root:IsA("Model") and root:GetAttribute("StockId") then index(root) end
					end
					local nextCar = byPort[other]
					if nextCar and not seen[nextCar] then
						seen[nextCar] = true
						table.insert(queue,nextCar)
						mass += nextCar.mass
					end
				end
			end
		end
		for port,entry in byPort do
			if not seen[entry] and not port:IsDescendantOf(workspace) then byPort[port] = nil end
		end
		return #queue-1, mass/math.max(home.mass,1)
	end
end

local MPH_PER_STUD = (56/12)/6.4 * 3600/5280

-- Only read the spawned model. Clearing a rating restores the value it had at bind.
local function number(model,key,default,low,high)
	local value=model:GetAttribute(key)
	if type(value)~="number" or not (math.abs(value)<math.huge) then return default end
	return math.clamp(value,low,high)
end

function Engineer.powerMultiplier(model)
	return number(model,"PowerMultiplier",1,.1,10)
end

function Engineer.speedMultiplier(model)
	return number(model,"SpeedMultiplier",1,.1,3)
end

function Engineer.bind(model, seat, proxy)
	local baseHP=number(model,"Horsepower",nil,1,50000)
	local basePull=number(model,"TractiveEffort",48960,1,500000)
	local basePSI=number(model,"WorkingPSI",200,165,300)
	local baseMPH=number(model,"LightEngineMPH",50,1,150)
	local hp,pullRating,workingPSI,speedLimit
	local radius = model:GetAttribute("DriverRadius") or 3.2
	local powered = {}
	for _,j in model:GetDescendants() do
		if j:IsA("HingeConstraint") and j.Name == "VS2Motor" and j.Attachment1 then
			table.insert(powered, j.Attachment1.Parent)
		end
	end
	local rail=if model:GetAttribute("RailDrive") then require(script.Parent.RailDrive90).new(model,seat,proxy) else nil
	assert(rail or #powered == (model:GetAttribute("PoweredAxles") or 5), "Missing driver axles")
	local performance=if rail and model:GetAttribute("RailCalibration") then require(script.Parent.RailPerformance) else nil
	local spec=performance and performance.spec(model)
	if spec and spec.replica then return performance.display(rail,seat,spec) end
	local train
	local rpm,governed=0,0
	local motors=if spec and baseHP then performance.motors(spec) else nil
	local fuel=if motors then spec.tankGal else nil
	local flow=0
	local airMax=if spec and baseHP then 135 else 115
	local airMin=if spec then (if baseHP then 115 else 105) else 98
	local readyPSI=160
	if spec then radius=model:GetAttribute("RollingRadius") or radius end
	local regulator, reverser, brake = 0, 0, 1
	local desired, pressure, brakeLine, chest = 0, 0, 1, 0
	local heat, valves = 0, 0
	local sandUntil, sandReady, slipUntil = 0, 0, 0
	local connection, spun
	local occupied, parking = false, false
	local function mark(name, value)
		if seat:GetAttribute(name) ~= value then seat:SetAttribute(name, value) end
	end
	-- Update parked helpers too, since the lead checks every unit's speed limit.
	-- Engine type stays fixed even if a diesel's Horsepower attribute is cleared.
	local function ratings()
		if baseHP then
			hp=number(model,"Horsepower",baseHP,1,50000)
			mark("Horsepower",hp)
		end
		pullRating=number(model,"TractiveEffort",basePull,1,500000)
		workingPSI=if baseHP then basePSI else number(model,"WorkingPSI",basePSI,165,300)
		local mph=math.min(150,number(model,"LightEngineMPH",baseMPH,1,150)*Engineer.speedMultiplier(model))
		speedLimit=mph/MPH_PER_STUD
		if rail and rail.speedLimit~=speedLimit then
			rail.speedLimit=speedLimit
			if rail.group then rail.group.limit=nil end
		end
		mark("LightEngineMPH",mph)
		if not (spec and baseHP) then
			mark("WorkingPSI",workingPSI)
			if spec then
				readyPSI=math.round(.8*workingPSI)
				mark("ReadyPSI",readyPSI)
			end
		end
	end
	for _,key in {"LightEngineMPH","SpeedMultiplier","TractiveEffort","Horsepower","WorkingPSI"} do
		model:GetAttributeChangedSignal(key):Connect(ratings)
	end
	ratings()
	local inspect = if not rail then consist(model) else nil
	local lastGroup,vehicles=nil,0
	local nextWeigh, cars, mass, load = 0,0,0,0
	local fire, blower, pump, charging, ready, hot = false,false,false,false,false,false
	local air, lastCommand, releaseUntil = 0,0,0
	-- Separate the regulator (steam chest pressure) from valve travel (admission fraction).
	local automaticGear,gear,targetGear = true,.75,.75
	local pipe,tail,auxiliary,carBrake,engineBrake,independent=0,0,0,0,0,0
	local emergency, recovering, opened = false,false,-math.huge
	local lockUntil,lockReady=0,0
	local firstCharge=true
	local filledOnce,pumpDemand=false,0
	local circuit=if spec then performance.air(spec) else nil
	local addedVehicles=0
	local damp, purgeDistance, idleSeconds=true,0,0
	local grade, steamRate, tractive=0,0,0
	local function approach(x,y,step)
		return x+math.clamp(y-x,-step,step)
	end
	local lamps, flame = {}
	local embers=if spec and not hp then {} else nil
	-- Retire the always-on legacy effects on this spawned pilot only.
	for _,obj in model:GetDescendants() do
		if embers and obj:IsA("ParticleEmitter") and obj.Name=="Fire" and obj.Parent.Name=="Fire" then
			table.insert(embers,obj)
		elseif obj:IsA("ParticleEmitter") and obj:HasTag("RailSteam") then
			obj:RemoveTag("RailSteam")
			obj.Enabled = false
			if obj.Name == "Fire" then flame = obj end
		elseif obj:IsA("Light") and obj:HasTag("RailDownlight") then
			obj.Enabled = false
			table.insert(lamps,obj)
		end
	end
	-- Accelerated boiler and firebed for the prototype. Fractions on the
	-- glass and grate are gameplay levels. Water and coal are tender reserves.
	local automatic, feeding = true,false
	local glass, bed, water, coal = .66,.62,1,1
	local draft, injector, stoker, glow = .65,0,.35,0
	local standby=if spec and not hp then performance.standby(spec) else 0
	local waterScale,coalScale=.12,.11
	if spec and not hp then waterScale,coalScale=performance.stores(spec) end
	-- A hand charge is a physical transfer. Never route it through the general
	-- startup packet or edit the rounded HUD values as a substitute for fuel.
	if rail and model:GetAttribute("NKP765HandFiring") and model:GetAttribute("StockId")=="stock-765" then
		local pounds=if spec then spec.coal else 44000
		require(script.Parent.HandFiring765).bind(model,seat,function(deliver)
			local load=math.min(16,coal*pounds,(1-bed)*pounds*coalScale)
			if load<.01 then return 0,if coal*pounds<.01 then "Empty tender" else "Grate full" end
			if deliver then
				coal=math.max(0,coal-load/pounds)
				bed=math.min(1,bed+load/(pounds*coalScale))
				mark("CoalPounds",math.round(coal*pounds))
				mark("TenderCoal",math.round(coal*100))
				mark("Firebed",math.round(bed*100))
			end
			return load
		end)
	end
	local blowdown
	if rail and model:GetAttribute("StockId")=="stock-765" and model:GetAttribute("NKP765Service") then
		blowdown=require(script.Parent.Blowdown765).bind(model,seat)
	end
	local function fireman(dt,ratio)
		if blowdown then
			local discharge=blowdown.step(dt,pressure*workingPSI,glass)
			if discharge>0 then
				glass=math.max(0,glass-.019*discharge)
				pressure=math.max(0,pressure-.013*discharge)
			end
		end
		if automatic then
			if glass < .57 then feeding = true elseif glass > .70 then feeding = false end
			injector = if feeding then .65 else 0
			draft = if hot then math.clamp(.28+.61*chest+(.96-pressure)*3,.20,1) else .8
			stoker = if fire then math.clamp(.11+.38*glow+(.66-bed)*4,0,1) else 0
		end
		local feed = if coal > 0 and bed < 1 and fire then stoker*.008 else 0
		local fill = if (pressure > .20 or (glass < .22 and brake > .5)) and water > 0 and glass < .97 then injector*.011 else 0
		local draw = if fire then math.clamp(.10+.78*draft+.19*chest+.06*ratio,0,1) else 0
		local firebed = math.clamp(bed/.51,0,1) * math.clamp(1-(bed-.80)*1.7,.56,1)
		glow += (draw*firebed-glow)*(1-math.exp(-dt/(if hot then 5.5 else 1.6)))
		local burn,lost
		if spec then
			-- Draw from the actual bunker and tank only when shovelling or
			-- feeding. A blower, cylinder drains and whistle cost steam too.
			local aux=.00330*pumpDemand+(if seat:GetAttribute("WhistleActive") then .00045 else 0)
				+(if seat:GetAttribute("Drain") then .00068 else 0)
			lost=if fire then .00330*steamRate+.0013*valves+aux else 0
			local firing=if automatic and hot then performance.firing(spec,lost/.00330) else glow
			burn=if fire then .00392*firing else 0
			if dt>0 then
				feed=math.min(feed,coal/(dt*coalScale),burn+(1-bed)/dt)
				fill=math.min(fill,water/(dt*waterScale),lost+(1-glass)/dt)
			end
		else
			burn=if fire then .00088+.00304*glow else 0
			lost=if fire then .00065+.0028*steamRate*(.4+.6*ratio)+.0013*valves else 0
		end
		bed = math.clamp(bed+dt*(feed-burn),0,1)
		glass = math.clamp(glass+dt*(fill-lost),0,1)
		water = math.max(0,water-dt*fill*waterScale)
		coal = math.max(0,coal-dt*feed*coalScale)
		if spec then
			mark("WaterGallons",math.round(water*spec.gallons))
			mark("CoalPounds",math.round(coal*spec.coal))
		elseif model:GetAttribute("NKP765HandFiring") then
			mark("CoalPounds",math.round(coal*44000))
		end
		if fill > 0 then pressure = math.max(0,pressure-dt*fill*.36) end
		mark("AutoFireman",automatic)
		mark("WaterGlass",math.round(glass*100))
		mark("Firebed",math.round(bed*100))
		mark("Heat",math.round(glow*100))
		mark("Draft",math.round(draft*100))
		mark("Injector",math.round(injector*100))
		mark("Stoker",math.round(stoker*100))
		mark("TenderWater",math.round(water*100))
		mark("TenderCoal",math.round(coal*100))
		mark("Injecting",fill>0)
		mark("LowWater",glass < .22)
		mark("LowFire",bed < .2)
		if embers and embers[1] and embers[1].Enabled~=(fire and glow>.05) then
			for _,emitter in embers do emitter.Enabled=fire and glow>.05 end
		end
	end
	local function start(command,value)
		if hp and command~="Independent" then
			if command=="Refill" and fuel and math.abs(rail.speed)<.01 and brake>.5 then
				fuel=spec.tankGal
				mark("FuelGallons",fuel)
				mark("FuelEmpty",false)
				mark("RefilledAt",workspace:GetServerTimeNow())
			elseif command=="Fire" then
				if fuel then
					if fuel<=0 then return end
					if not pump then flow=spec.idleGPH end
				end
				if spec and not pump then rpm=spec.idleRPM mark("EngineRPM",rpm) end
				pump,pressure=true,1
				mark("EngineRunning",true)
			end
			return
		end
		local now = os.clock()
		if command=="BoilerBlowdown" then
			if blowdown and fire and value==true then blowdown.open(pressure*workingPSI,glass) end
			return
		elseif command=="GearAuto" then
			automaticGear=true
			return
		elseif command=="Cutoff" or command=="Independent" then
			if type(value)~="number" or not (value>=0 and value<=1) then return end
			if command=="Cutoff" then
				automaticGear=false
				targetGear=.15+.05*math.round(value*12)
			elseif ready and not parking then
				independent=math.round(value*8)/8
				-- A closed regulator must stay closed when the brake comes off.
				if independent>0 then
					regulator,chest,slipUntil=0,0,0
					mark("Regulator",0)
				end
				mark("Independent",math.round(independent*8))
			end
			return
		elseif command == "Auto" and type(value) == "boolean" then
			automatic = value
			mark("AutoFireman",automatic)
			return
		elseif command == "Stoker" or command == "Draft" or command == "Injector" then
			if automatic or type(value) ~= "number" or not (value >= 0 and value <= 1) then return end
			if command == "Stoker" then stoker = value
			elseif command == "Draft" then draft = value
			else injector = value end
			return
		elseif command == "Refill" and (if rail then math.abs(rail.speed) else proxy.AssemblyLinearVelocity.Magnitude) < (if spec then .01 else .4) and brake > .5 then
			-- A stationary top-up refills the tender, never the boiler itself.
			coal,water = 1,1
			mark("RefilledAt",workspace:GetServerTimeNow())
			return
		end
		if now - lastCommand < .16 then return end
		lastCommand = now
		if command == "Fire" and not fire then
			fire = true
			if flame then flame.Enabled = true end
		elseif command == "Blower" and fire and pressure >= 19/workingPSI then
			blower = true
		elseif command == "Pump" and blower and pressure >= 69/workingPSI then
			pump = true
		elseif command == "Drain" and pressure > .4 and now >= releaseUntil + 3 then
			-- Two sustained two-second discharges on Rail Drive stock.
			releaseUntil = now + (if rail then 4 else 1.6)
		end
	end
	local function report(slipping, sand)
		mark("Regulator", math.round(regulator * 8))
		mark("Direction", reverser)
		local level = math.round(brake*4)
		local prior = seat:GetAttribute("Brake")
		if prior and prior~=level then
			mark("BrakeChange",level-prior)
			mark("BrakeAt",workspace:GetServerTimeNow())
		end
		mark("Brake",level)
		mark("BrakeLine", math.round((if spec then math.min(1,brakeLine) else brakeLine) * 20))
		if not (spec and hp) then
			mark("Pressure", math.round(pressure * 100))
			mark("SafetyValves", valves)
			mark("CutoffPct",math.round(gear*100))
			mark("AutoGear",automaticGear)
		end
		mark("Effort", math.round(tractive * 20))
		mark("Independent",math.round(independent*8))
		mark("BrakePipePSI",math.round(pipe))
		mark("RearPipePSI",math.round(tail))
		mark("CylinderPSI",math.round(engineBrake*(if spec then 64 else 65)))
		if spec then
			mark("CarCylinderPSI",if cars>0 or (train and train.replicas>0) then math.round(carBrake*64) else 0)
			mark("AuxiliaryPSI",math.round(auxiliary))
		end
		mark("GradeTenths",math.round(grade*1000))
		mark("Slipping", slipping)
		mark("Sanding", sand)
		mark("SandWait",math.max(0,math.ceil(sandReady-os.clock())))
		mark("PowerLocked",brakeLine>=.05 or independent>0 or brake>0 or emergency or parking or not ready)
	end
	local function output(target, torque)
		if rail then rail:move(0,0,0) return end
		local sign = math.sign(target)
		local angular = math.abs(target)/radius
		if proxy.Torque ~= torque then proxy.Torque = torque end
		if proxy.Throttle ~= sign then proxy.Throttle = sign end
		if proxy.MaxSpeed ~= angular then proxy.MaxSpeed = angular end
	end
	-- Normalized gameplay setpoints. A hot fire keeps making steam as the
	-- regulator closes. The second valve only lifts if pressure keeps rising.
	local function boiler(dt, speedRatio) -- operating pressure
		fireman(dt,speedRatio)
		if not fire then return end
		if not hot then
			if glass < .22 or bed <= 0 then return end
			local ceiling = if blower then .985 else .15
			pressure = math.min(ceiling,pressure+dt*(if blower then .044 else .022)*(if automatic then math.min(1,bed/.3) else math.min(1.15,glow/.60)))
			hot = pressure >= .985 or (spec~=nil and ready)
			return
		end
		local capacity=math.clamp(glow/(.28+.64*chest),0,1.22)
		local supply,demand
		if spec then
			-- The fire keeps evaporating water when the throttle shuts. An
			-- automatic fireman damps that rise, an over-fired bed can lift
			-- both valves. Steam use includes wheel speed and admission.
			local target=math.clamp((.975-pressure)*16+.96*chest+.018,.018,1)
			local tau=if valves>0 then 1.1 elseif target>heat then 1.8 else 4.4
			heat+=(target-heat)*(1-math.exp(-dt/tau))
			supply=.0116*heat*math.min(1,capacity)
			if not automatic then
				-- Bound forced firing at about 120% of normal output.
				-- Excess draft cannot indefinitely cover full-stroke losses.
				supply=math.min(.0139,supply+math.max(0,glow-.55)*.030)
				if glass>.86 then supply*=.58 end
			end
			if glass<.22 then supply=0 end
			demand=.009*steamRate
		else
			local fireTarget = math.min(1, chest * 1.35)
			local timeConstant = if valves > 0 then 1.1 elseif fireTarget > heat then 1.8 else 18
			heat += (fireTarget - heat) * (1 - math.exp(-dt / timeConstant))
			local firing = if pressure < .96 then 1 else .055 + .945 * heat
			supply = .012 * (1 - chest) * firing + math.min(.0102,.0088*(.25+speedRatio)) * chest * heat
			supply *= capacity
			if not automatic then
				-- Overfiring keeps generating steam at rest. An overfull boiler primes.
				supply += math.max(0,glow-.55)*.009
				if glass > .86 then supply *= .58 end
			end
			if glass < .22 then supply = 0 end
			demand = .009 * steamRate * (.25 + speedRatio) * (1 + math.min(.4,load*.15))
		end
		local vent = if valves == 2 then .019 elseif valves == 1 then .007 else 0
		pressure = math.clamp(pressure + dt * (supply - demand - vent - .00024), .205, 1)
		if valves == 0 and pressure >= .999 then
			valves = 1
		elseif valves == 1 and pressure >= 1 then
			valves = 2
		elseif valves > 0 and pressure <= .965 then
			valves = 0
		end
	end

	-- A 90 psi charged line, 26 psi full-service reduction and an averaged car reservoir.
	-- Rates are compressed for this game. The tail responds later on longer consists.
	local function brakes(dt)
		if circuit then
			air,firstCharge=circuit:step(train,vehicles,dt,air,brake,independent,emergency,addedVehicles)
			addedVehicles=0
			pipe,tail,auxiliary=circuit.pipe,circuit.tail,circuit.auxiliary
			carBrake,engineBrake=circuit.cars,circuit.engine
			brakeLine=if not ready then 1 else (engineBrake+load*carBrake)/(1+load)
			return
		end
		local target=if emergency then 0 elseif firstCharge then 90 else 90-26*brake
		local oldPipe=pipe
		target=math.min(air,target)
		pipe=approach(pipe,target,dt*(if target>pipe then 14/(1+.055*vehicles) elseif emergency then 94 else 17))
		tail=approach(tail,pipe,dt*(if emergency then 80 else 18)/(1+.105*vehicles))
		local avg=(pipe+tail)*.5
		local added=math.max(0,pipe-oldPipe)
		air=math.max(0,air-added*(.075+.014*math.min(vehicles,20)))
		if firstCharge then
			auxiliary=avg
			if tail>=89.5 and air>=90 then firstCharge=false end
		end
		-- Recharge on release. Repeated set/release cycles without recharge reduce car braking.
		local reduction=math.clamp((90-avg)/26,0,1)
		local maximum=1
		local request=if emergency then maximum else reduction
		if firstCharge then request=0 end
		local change=approach(carBrake,request,dt*(if emergency then 2.5 else 1.05)/(1+.035*vehicles))-carBrake
		if change>0 then
			if not emergency then change=math.min(change,math.max(0,auxiliary-avg)/26) end
			auxiliary=math.max(0,auxiliary-26*change)
		elseif avg>auxiliary then
			auxiliary=math.min(avg,auxiliary+dt*7/(1+.05*vehicles))
		end
		carBrake=math.clamp(carBrake+change,0,maximum)
		local full=if firstCharge then 0 else math.clamp((90-pipe)/26,0,1)
		local applied=if emergency then maximum else math.max(full,independent)
		local before=engineBrake
		engineBrake=approach(engineBrake,math.min(applied,air/65),dt*(if emergency then 2.8 else 1.1))
		air=math.max(0,air-math.max(0,engineBrake-before)*2.2)
		brakeLine=if not ready then 1 else (engineBrake+load*carBrake)/(1+load)
	end
	local function auxiliaries(dt,now,speed)
		local wasReady = ready
		if fuel and pump then
			fuel=math.max(0,fuel-flow*dt/3600)
			mark("FuelGallons",math.ceil(fuel*10)/10)
			if fuel==0 then
				pump,pressure,flow,rpm=false,0,0,0
				mark("EngineRunning",false)
				mark("EngineRPM",0)
				mark("FuelEmpty",true)
				mark("FuelGPH",0)
			end
		end
		if speed<.5 and regulator==0 then
			idleSeconds+=dt
			if idleSeconds>=30 then damp,purgeDistance=true,0 end
		else idleSeconds=0 end
		local clearing=damp and regulator>0 and ready and brake==0 and brakeLine<.1
		if clearing then
			purgeDistance+=speed*dt
			if purgeDistance>=math.pi*2*radius*3 or speed>20 then damp=false end
		end
		local drains=not hp and (now<releaseUntil or clearing)
		-- Allow small leakage after charging. Horn use, the automatic
		-- brake and the independent draw additional air as they operate.
		local leak=if spec and filledOnce then .015+.001*math.min(vehicles,20) else .15
		air=math.max(0,air-leak*dt)
		if spec and hp and seat:GetAttribute("WhistleActive") then air=math.max(0,air-1.1*dt) end
		pumpDemand=0
		if pump and pressure > (if spec then 60/workingPSI else .32) then
			if air <= airMin then charging = true end
			if charging then
				local rate=if air<90 then 8.6 else 5.5
				if spec and filledOnce then
					rate,pumpDemand=performance.compressor(spec,rpm,pressure)
				elseif not hp then pumpDemand=.10 end
				air=math.min(airMax,air+dt*rate)
				if air>=airMax then charging,filledOnce=false,true end
			end
		else charging = false end
		brakes(dt)
		local steamUse = (if spec then .009*pumpDemand elseif charging then .0009 else 0) + (if drains then .0035 else 0)
			+ (if seat:GetAttribute("WhistleActive") then .0024 else 0)
		if not hp then pressure = math.max(0,pressure-dt*steamUse) end
		ready = pump and not firstCharge and glass >= .22 and pressure >= (if wasReady then .36 else readyPSI/workingPSI)
			and air >= (if wasReady then 65 else 90)
		if ready ~= wasReady then
			for _,lamp in lamps do lamp.Enabled = ready end
		end
		if not ready then
			regulator,brake = 0,1
			if wasReady then chest = 0 end
			if (if rail then math.abs(rail.speed) else proxy.AssemblyLinearVelocity.Magnitude) < .4 then reverser,desired = 0,0 end
		end
		mark("FireLit",fire)
		mark("Blower",blower)
		mark("PumpOpen",pump)
		if charging and not seat:GetAttribute("Compressor") then
			mark("PumpPitch",.81+.22*math.min(1,pressure/.8)-.13*air/airMax)
			mark("PumpStart",workspace:GetServerTimeNow())
		end
		mark("Compressor",charging)
		if rail and drains~=seat:GetAttribute("Drain") then
			mark("DrainOpenedAt",if drains then workspace:GetServerTimeNow() else nil)
		end
		mark("Drain",drains)
		mark("AirPSI",math.round(air))
		if not hp and not spec then mark("BoilerPSI",math.round(pressure*workingPSI)) end
		mark("Ready",ready)
	end
	local tires, mode = {}, "normal"
	local function surface(nextMode)
		if rail or mode == nextMode then return end
		if #tires == 0 then
			local roots = {}
			for _,axle in powered do
				if axle.AssemblyRootPart then roots[axle.AssemblyRootPart] = true end
			end
			for _,wheel in model:GetDescendants() do
				if wheel.Name == "Collider" and wheel:IsA("BasePart") and wheel.CanCollide
					and roots[wheel.AssemblyRootPart] then
					table.insert(tires,{wheel,wheel.CustomPhysicalProperties,wheel.CurrentPhysicalProperties})
				end
			end
		end
		for _,row in tires do
			local wheel,authored,prop = row[1],row[2],row[3]
			if not wheel.Parent then continue end
			if nextMode == "normal" then
				wheel.CustomPhysicalProperties = authored
			else
				local friction = if nextMode == "slide" then .001 else .008
				wheel.CustomPhysicalProperties = PhysicalProperties.new(prop.Density,friction,prop.Elasticity,100,prop.ElasticityWeight)
			end
		end
		mode = nextMode
	end
	-- A shared timeline lets clients join mid-beat without streaming a remote per puff.
	local origin=math.floor(workspace:GetServerTimeNow())
	if not (spec and hp) then mark("BeatOrigin",origin) end
	local beats,nextAnchor,running=0,0,false
	local restingSince=workspace:GetServerTimeNow()
	local function clockExhaust(dt,wheel,speed)
		if spec and hp then return end
		local rim=if spec then wheel else math.max(wheel,speed)
		local moving=chest>.01 and rim>.29 and pressure>.15
		local hz=if moving then rim*2/(radius*math.pi) else 0
		local now=workspace:GetServerTimeNow()-origin
		if speed<.6 and chest==0 then
			restingSince=restingSince or (now+origin)
		elseif chest>.025 and restingSince then
			if now+origin-restingSince>=10 then mark("RushAt",now+origin) end
			restingSince=nil
		end
		if moving then beats+=dt*hz end
		if moving~=running or (moving and now>=nextAnchor) then
			mark("ExhaustClock",Vector3.new(now,beats,hz))
			nextAnchor=now+.25
			running=moving
		end
	end
	-- Each helper keeps its own boiler, air reservoirs, gear, adhesion and
	-- wheel clock. Commands are in the controlling cab's direction.
	local function followControls(cmd,now)
		if cmd.started then
			if hp then
				if not pump then start("Fire") end
			elseif not fire then start("Fire")
			elseif not blower then start("Blower")
			elseif not pump then start("Pump") end
		end
		if regulator<=.125 and cmd.th>.125 then opened=now end
		local direction=cmd.rev*rail.sign
		if direction~=reverser then chest=0 end
		reverser,brake,emergency=direction,cmd.br,cmd.dump
		independent=cmd.independent
		if not hp and cmd.auto~=nil then
			automaticGear=cmd.auto
			if not automaticGear then targetGear=cmd.gear end
		end
		sandUntil,sandReady=cmd.sandUntil,cmd.sandReady
		regulator=if ready and brakeLine<.05 and independent==0 then cmd.th else 0
		if emergency or independent>0 then chest,slipUntil=0,0 end
		parking=false
		mark("Parking",cmd.parking)
		mark("TrainParted",cmd.parted)
	end
	local function tickDrive(dt,cmd)
		local now = os.clock()
		local speed = math.abs((if rail then rail.speed else proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector)))
		local wheel = 0
		for _,p in powered do
			wheel += math.abs(p.AssemblyAngularVelocity:Dot(p.CFrame.RightVector))*radius
		end
		wheel = if rail then math.abs(rail.rim) else wheel/#powered
		local group=rail and rail.group
		if cmd then followControls(cmd,now) end
		local sand = now < sandUntil
		local units=if group then #group.engines else 1
		if (group and group.revision~=lastGroup) or (not group and now >= nextWeigh) then
			nextWeigh = now + 1
			local priorCount=vehicles
			if group then
				train=performance and performance.consist(group)
				cars=group.cars
				mass=if train then train.ratio else group.mass/group.engineMass
				if spec then
					mark("TrainWeightLb",train and train.total)
					mark("TrailingWeightLb",train and train.trailing+train.unpowered)
				end
				lastGroup=group.revision
			else
				cars,mass=inspect()
			end
			vehicles=cars+units-1
			if vehicles<priorCount and speed>2 and ready and not cmd then
				emergency,regulator,brake,chest=true,0,1,0
				mark("TrainParted",true)
			elseif vehicles>priorCount and not firstCharge then
				-- Filling the added cars takes air and delays the rear of the train.
				if circuit then addedVehicles=vehicles-priorCount
				else tail=math.max(0,tail-3*(vehicles-priorCount)) end
				air=math.max(0,air-math.min(12,2*(vehicles-priorCount)))
			end
			load = if train then mass else mass + cars * .035/units
			local towed=if train then train.replicas else 0
			mark("Cars",cars+towed)
			mark("LoadPercent",math.round(100*(if train then (train.trailing+train.unpowered)/(train.engine-train.unpowered) else mass)))
			if group then mark("Engines",units-towed) end
		end
		local limit = speedLimit
		if train then
			-- Rated speed is a ceiling. Actual balancing speed follows from
			-- horsepower, resistance and grade, not a second car-count penalty.
			limit=performance.limit(group,reverser*rail.sign)
		elseif units>1 then
			-- All cabs show the same loaded limit, capped by the slowest engine.
			if not group.limit then
				local ceiling,weighted=math.huge,0
				for _,d in group.engines do
					ceiling=math.min(ceiling,d.speedLimit)
					weighted+=d.speedLimit*d.mass
				end
				group.limit=math.min(ceiling,weighted/group.engineMass/math.sqrt(1+.62*load))
			end
			limit=group.limit
		else
			limit=speedLimit/math.sqrt(1+.62*load)
		end
		mark("LimitMPH",math.round(limit*MPH_PER_STUD*10)/10)
		local speedRatio = math.clamp(speed / limit, 0, 1)
		-- A blocked trailing route can only inhibit the movement toward it.
		local hold=model:GetAttribute("YardHold")
		local blocked=hold and reverser<0
		if group and not cmd then
			for _,d in group.engines do
				if reverser*d.sign<0 and d.model:GetAttribute("YardHold") then
					hold,blocked=d.model:GetAttribute("YardHold"),true
				end
			end
		end
		mark("YardHold",hold)
		if blocked then
			regulator,chest,brake,slipUntil=0,0,1,0
		end
		if parking and speed<.4 then
			parking=false
			reverser,desired=0,0
			mark("Parking",false)
		end
		auxiliaries(dt,now,speed)
		if cmd and not ready then
			-- Cold engines can be hauled. They receive the train brake but
			-- cannot produce effort until their own startup is complete.
			reverser,brake=cmd.rev*rail.sign,cmd.br
		end
		-- Long admission to start, then notch up as speed builds. Manual gear is shared.
		if automaticGear and spec and not hp then
			targetGear=performance.cutoff(spec,speed)
		elseif automaticGear then
			targetGear=math.clamp(.75-.55*math.clamp((speed-5)/52,0,1)+.08*math.min(1,load),.20,.75)
		end
		gear=approach(gear,targetGear,dt*.32)
		local admission = if reverser~=0 and brake==0 and brakeLine<.05 and independent==0 then regulator else 0
		-- The helper picks up power progressively. Braking and power
		-- reductions never wait on this response.
		local rise=if spec and hp then .56 elseif spec then 1.25 else 1.7
		if cmd then rise/=(if hp then 1.12 else 1.35)+math.min(.5,math.abs(rail.offset)/1600) end
		chest += math.clamp(admission-chest, -dt*2.8, dt*rise)
		if hp and spec and pump then
			rpm,governed=performance.governor(spec,rpm,regulator,dt)
			mark("EngineRPM",5*math.round(rpm/5))
		end
		steamRate=chest*(.22+gear/.6)
		if not hp then
			if spec then steamRate=performance.consumption(spec,wheel,chest,pressure,gear,workingPSI,standby) end
			boiler(dt, speedRatio)
			if spec then mark("BoilerPSI",math.round(pressure*workingPSI)) end
			clockExhaust(dt,wheel,speed)
		end
		-- Approximate expansion work, with less time to fill the cylinders at high speed.
		local expansion=if hp then 1 else gear*(1-math.log(gear))/.966
		local effort=math.clamp(chest*pressure*expansion*(if seat:GetAttribute("Drain") then .92 else 1),0,1)
		tractive=effort
		-- Sand or easing off restores adhesion. Only the powered tire contact
		-- surfaces change grip. Flanges, guides and the couplers stay untouched.
		local grip = number(model,"RailAdhesion",1,.45,1.3)
		local overload = not spun and not sand and brake == 0 and brakeLine < .04
			and speed < 14 and effort*(1+.15*load) > (if now-opened<2.3 then .76 else .98)*grip
		local force=0
		if train then
			local exceeds
			local inlet=pressure*(if seat:GetAttribute("Drain") then .92 else 1)
			force,exceeds=performance.pull(spec,speed,pullRating,hp,chest,effort,grip,sand,inlet,governed)
			if motors then
				local percent,limited,high
				force,percent,limited,high=motors(speed,if ready and reverser~=0 then force else 0,dt)
				mark("MotorLoadPct",percent)
				mark("MotorLimited",limited)
				mark(if spec.transitionUp then "SeriesParallel" else "ReducedField",high)
			end
			overload=exceeds and not sand and not spun and brake==0 and brakeLine<.04
		end
		if fuel and pump then
			-- Thermal limiting and the transition dip affect generator load.
			-- Native mixed consists fall back to an estimate from the notch.
			local demand=if train then force else spec.pull*chest
			flow=performance.fuelRate(spec,rpm,wheel,if ready and reverser~=0 then demand else 0)
			mark("FuelGPH",math.round(flow*10)/10)
		end
		if overload then
			spun = true
			slipUntil = now + math.clamp(.7+effort*.65+.24*load,.9,1.8)
		end
		if regulator<.35 or (not train and speed>16) then spun=false end
		if brake > 0 or sand or regulator < .45 then slipUntil = 0 end
		local spinning = now < slipUntil
		-- Rail Drive sets wheel speed later in this step, after all helpers
		-- contribute. Reading the previous rim here delays both indications.
		local slip = if train then spinning else wheel > speed+1.65 and effort > .15 and brake == 0 and not sand
		-- Shoe friction rises as the tires slow. Full service remains below
		-- dry adhesion. A dump or poor rail can lock the drivers near a stop.
		local shoe = 1 - .36*math.clamp((speed-3)/15,0,1)
		local demand = engineBrake * shoe * (if emergency then 1.24 else .87)
		local skidding=not sand and speed>3 and (if train then performance.slide(speed,engineBrake,grip)
			else demand>grip and math.max(brake,independent)>=.75)
		if skidding and now>=lockReady then lockUntil,lockReady=now+.55,now+1.35 end
		local lock=skidding and now<lockUntil
		local sliding = if train then lock else engineBrake > .1 and speed > 3 and wheel < speed*.56
		surface(if lock then "slide" elseif spinning then "spin" else "normal")
		mark("Sliding",sliding)
		mark("Emergency",emergency)
		-- Throttle controls effort. A train carries momentum when the regulator closes.
		-- Grade is sampled from the frame, smoothed to reject the motion at rail joints.
		local along=(if rail then rail.speed else proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector))
		local slope=if speed>1 then proxy.CFrame.LookVector.Y*math.sign(along) else 0
		if train then
			local direction=(if speed>.1 then math.sign(along) else reverser)*rail.sign
			slope=if cmd then cmd.slope or 0 else performance.slope(train,direction)
		end
		grade+=(math.clamp(slope,-.045,.045)-grade)*(1-math.exp(-dt/1.1))
		local boost=Engineer.powerMultiplier(model)
		local braking=number(model,"BrakeMultiplier",1,.25,5)
		if emergency or parking or blocked or (cmd and cmd.parking) then braking=math.max(1,braking) end
		local accel,pull,retard,resistance
		if train then
			pull=if reverser==0 or not ready then 0 else force*boost*(if spinning then .58 else 1)
			accel,retard,resistance=performance.accel(train,spec,speed,pull,grade,engineBrake,carBrake,lock,braking)
			if cmd and not ready then accel=-resistance-cmd.retard*braking end
			mark("RimForceLbf",math.round(pull/25)*25)
		else
			local ratio=speed/speedLimit
			local fill=1/(1+ratio*ratio*(2.1+2.4*gear))
			local power=3.6*math.sqrt(pullRating/48960)
			if hp then
				-- Notched diesel-electric drive. Starting current limits pull, then power caps force.
				power=math.min(2.7,hp*.11/math.max(1,speed))
				fill=1
			elseif seat:GetAttribute("LimaSerial")==8673 then
				-- Extra low-speed tractive effort under load; taper to baseline at 40 mph.
				power+=2.1*math.clamp(load/2,0,1)*math.clamp(1-2*ratio,0,1)
			end
			pull=if spinning or reverser==0 then 0 else effort*fill*power*boost/(1+load)
			resistance=.115+.39*ratio^2+.12*math.min(2,load)*ratio^2
			retard=(if emergency then 3.74 else 3.03)*brakeLine/(1+.16*load)
			accel=pull-resistance-retard*braking-grade*44.13
		end
		if cmd then
			rail.rimOverride=if lock then 0 elseif spinning then reverser*(speed+math.min(18,8+10*effort)) else nil
			report(slip,sand)
			return if train or ready then accel else -resistance-cmd.retard*braking-grade*44.13
		elseif units>1 then
			-- Solo pull is acceleration at that engine's simulated weight.
			-- Convert back to force, sum, and divide by total train inertia.
			local request={
				started=fire or (hp and pump),th=regulator,rev=reverser,br=brake,dump=emergency,
				independent=independent,auto=if hp then nil else automaticGear,gear=targetGear,
				sandUntil=sandUntil,sandReady=sandReady,parking=parking,retard=retard,slope=slope,
				parted=seat:GetAttribute("TrainParted")==true,
				carBrake=carBrake,tail=tail,auxiliary=auxiliary,
			}
			local total=accel*(if train then spec.weight else rail.mass)
			local running=if ready then 1 else 0
			for _,d in group.engines do
				if d==rail then continue end
				total+=d.sample(dt,request)*(if train then performance.spec(d.model).weight else d.mass)
				if d.ready() then running+=1 end
			end
			accel=total/(if train then train.engine else group.engineMass)
			for _,d in group.engines do d.status(running) end
		elseif rail then
			mark("EnginesReady",if ready then 1 else 0)
		end
		if speed>limit then accel=math.min(accel,-.24*(speed-limit)) end
		if train or lock or spinning or recovering then desired = speed end
		recovering = lock or spinning
		desired=math.clamp(desired,speed-1.6,speed+1.6)
		desired=math.max(0,desired+dt*accel)
		if accel>0 and desired>limit then desired=math.max(speed,limit) end
		if (desired<.12 and accel<=0) or (speed<.35 and brakeLine>.03) then desired=0 end
		local rim = if lock then 0 elseif spinning then speed+math.min(18,8+10*effort) else desired
		if rail then
			if not rail:move(reverser*desired,reverser*rim,dt) then
				desired,regulator,chest,brake=0,0,0,1
				if train then
					slip,slipUntil=false,0
					mark("Sliding",false)
				end
				mark("RailEnd",true)
			else
				desired=math.abs(rail.speed)
				if rail.speed~=0 or reverser==0 then mark("RailEnd",nil) end
			end
		else
			local torque=if pull>0 then seat.Torque*boost else seat.Torque
			output(reverser*rim, if spinning then seat.Torque*.28 else torque)
		end
		report(slip, sand)
	end
	local function disconnect()
		if connection then connection:Disconnect() connection = nil end
	end
	local elapsed = 0
	local function reset()
		if rail then
			parking=false
			mark("Parking",false)
			rail.rimOverride=nil
			lastGroup=nil
			vehicles=0
		end
		mark("TrainParted",false)
		surface("normal")
		emergency, recovering, opened = false,false,-math.huge
		mark("Sliding",false)
		mark("Emergency",false)
		spun = false
		mark("Injecting",false)
		clockExhaust(0,0,0)
		regulator, reverser, brake, brakeLine, chest, desired = 0, 0, 1, 1, 0, 0
		sandUntil, sandReady, slipUntil = 0, 0, 0
		if spec then mark("RimForceLbf",0) end
		if motors and pump then
			flow=spec.idleGPH
			mark("FuelGPH",flow)
			rpm=spec.idleRPM
			mark("EngineRPM",rpm)
			mark("MotorLimited",false)
			mark("MotorLoadPct",0)
		end
		if valves > 0 then pressure = .965 end
		valves, heat, charging, releaseUntil = 0, 0, false, 0
		independent,grade,tractive,steamRate=0,0,0,0
		mark("Compressor",false)
		mark("DrainOpenedAt",nil)
		mark("Drain",false)
		report(false, false)
	end
	local function park()
		-- Park unoccupied stock without losing stored boiler or main reservoir pressure.
		disconnect()
		if rail then
			if rail.group.lead~=rail then return end
			for _,d in rail.group.engines do d.reset() end
		else
			reset()
		end
		output(0, seat.Torque)
	end
	local function command(th,rev,br,sand,dump)
		local now = os.clock()
		if rail and parking then th,rev,br=0,reverser,1 end
		if rail and emergency and math.abs(rail.speed)>.65 then dump=true end
		if sand and now >= sandReady then sandUntil, sandReady = now+4, now+6 end
		if rev ~= reverser then
			desired, chest = 0, 0
			if rail then mark("RailEnd",nil) end
		end
		if regulator <= .125 and th > .125 then opened = now end
		if dump and ready then emergency,chest,slipUntil = true,0,0
		elseif br < 1 and th == 0 then emergency = false mark("TrainParted",false) end
		if emergency then th,br = 0,1 end
		mark("Emergency",emergency)
		reverser = rev
		regulator = if rev ~= 0 then math.round(th * 8)/8 else 0
		brake = math.round(br*4)/4
		if brake > 0 or independent>0 or brakeLine>=.05 or not ready or (rev<0 and model:GetAttribute("YardHold")) then regulator = 0 end
		report(now < slipUntil and now >= sandUntil, now < sandUntil)
	end
	local function update(th, rev, br, staffed, sand, dump, engineer)
		occupied=staffed
		local joining=rail and engineer and not rail.engineer
		if rail then
			rail.engineer,rail.staffed=engineer,staffed
			if rail.group.lead~=rail and not occupied then disconnect() return end
		end
		-- Keep the motor targets rolling down under full service until stopped,
		-- including when a fireman stays or a new engineer takes over mid-stop.
		if not engineer and connection and (not rail or rail.group.lead==rail) and reverser~=0 and
			math.abs((if rail then rail.speed else proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector)))>=.4 then
			parking=true
			mark("Parking",true)
			chest,slipUntil=0,0
		end
		if parking then th,rev,br=0,reverser,1
		elseif not occupied then park() return end
		if not connection then
			desired = 0
			elapsed = 0
			connection = RunService.Heartbeat:Connect(function(dt)
				if not seat:IsDescendantOf(workspace) or not proxy.Parent then disconnect() return end
				elapsed += dt
				if elapsed >= 0.05 then
					if rail and rail.group.lead~=rail then
						local lead=rail.group.lead
						if lead.speed==0 and not lead.engineer and (rail.engineer or not lead.staffed) then
							rail:claim()
						else
							elapsed=0
							return
						end
					end
					tickDrive(math.min(elapsed,0.16))
					if not occupied and not parking then park() end
					elapsed = 0
				end
			end)
		end
		if rail and rail.group.lead~=rail then
			local lead=rail.group.lead
			if engineer and not lead.engineer and lead.speed==0 then
				rail:claim()
			elseif engineer and lead.engineer and (not joining or dump) then
				lead.command(th,rev*rail.sign,br,sand,dump)
				return
			else
				return
			end
		end
		command(th,rev,br,sand,dump)
	end
	if rail then
		rail.command,rail.sample,rail.reset,rail.start=command,tickDrive,reset,start
		rail.ready=function() return ready end
		rail.status=function(count)
			local towed=0
			for _,d in rail.group.engines do
				if d.model:GetAttribute("DisplayReplica") then towed+=1 end
			end
			mark("Engines",#rail.group.engines-towed)
			mark("Cars",rail.group.cars+towed)
			if count~=nil then mark("EnginesReady",count) end
		end
	end
	model.Destroying:Connect(disconnect)
	seat.Destroying:Connect(disconnect)
	if not rail then return update,start end
	return update,function(commandName,value)
		local group=rail.group
		if commandName=="Independent" or commandName=="Cutoff" or commandName=="GearAuto" or commandName=="Drain" then
			for _,d in group.engines do d.start(commandName,value) end
		else
			start(commandName,value)
		end
	end
end

return Engineer
