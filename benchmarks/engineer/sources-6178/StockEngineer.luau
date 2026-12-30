-- No. 90 pilot. Regulate the five existing hinge motors through their GOING proxy.
-- Targets are wheel-rim studs/second. The 1-stud motor stub drives a 3.2-stud tire.
local RunService = game:GetService("RunService")
local Engineer = {}

-- Lightweight coupler graph. Follow incoming and outgoing ropes, including
-- independent cars inside one stock set. Cache each car's fixed physical mass.
local function consist(engine)
	local byPort = {}
	local function index(root)
		local nodes = {}
		local ports = {}
		for _,part in root:GetDescendants() do
			if part:IsA("BasePart") and part:GetAttribute("StockCoupler") then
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
					if not other or other == port or not other:GetAttribute("StockCoupler") then continue end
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
local LIGHT_LIMIT = 50 / MPH_PER_STUD

function Engineer.bind(model, seat, proxy)
	local radius = model:GetAttribute("DriverRadius") or 3.2
	local powered = {}
	for _,j in model:GetDescendants() do
		if j:IsA("HingeConstraint") and j.Name == "VS2Motor" and j.Attachment1 then
			table.insert(powered, j.Attachment1.Parent)
		end
	end
	assert(#powered == 5, "Engineer V2 needs No. 90's five driver axles")
	local regulator, reverser, brake = 0, 0, 1
	local desired, pressure, brakeLine, cutoff = 0, 0, 1, 0
	local heat, valves = 0, 0
	local sandUntil, sandReady, slipUntil = 0, 0, 0
	local driver, connection, spun
	local function mark(name, value)
		if seat:GetAttribute(name) ~= value then seat:SetAttribute(name, value) end
	end
	local inspect = consist(model)
	local nextWeigh, cars, mass, load = 0,0,0,0
	local fire, blower, pump, charging, ready, hot = false,false,false,false,false,false
	local air, lastBrake, lastCommand, releaseUntil = 0,1,0,0
	local lamps, flame = {}
	-- Retire the always-on legacy effects on this spawned pilot only.
	for _,obj in model:GetDescendants() do
		if obj:IsA("ParticleEmitter") and obj:HasTag("RailSteam") then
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
	local lastLever = {}
	local function fireman(dt,ratio)
		if automatic then
			if glass < .57 then feeding = true elseif glass > .70 then feeding = false end
			injector = if feeding then .65 else 0
			draft = if hot then math.clamp(.28+.61*cutoff+(.96-pressure)*3,.20,1) else .8
			stoker = if fire then math.clamp(.11+.38*glow+(.66-bed)*4,0,1) else 0
		end
		local feed = if coal > 0 and bed < 1 and fire then stoker*.008 else 0
		local fill = if (pressure > .20 or (glass < .22 and brake > .5)) and water > 0 and glass < .97 then injector*.011 else 0
		local draw = if fire then math.clamp(.10+.78*draft+.19*cutoff+.06*ratio,0,1) else 0
		local firebed = math.clamp(bed/.51,0,1) * math.clamp(1-(bed-.80)*1.7,.56,1)
		glow += (draw*firebed-glow)*(1-math.exp(-dt/(if hot then 5.5 else 1.6)))
		local burn = if fire then .00088+.00304*glow else 0
		local lost = if fire then .00065+.0028*cutoff*(.4+.6*ratio)+.0013*valves else 0
		bed = math.clamp(bed+dt*(feed-burn),0,1)
		glass = math.clamp(glass+dt*(fill-lost),0,1)
		water = math.max(0,water-dt*fill*.12)
		coal = math.max(0,coal-dt*feed*.11)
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
	end
	local function start(command,value)
		local now = os.clock()
		if command == "Auto" and type(value) == "boolean" then
			automatic = value
			return
		elseif command == "Stoker" or command == "Draft" or command == "Injector" then
			if automatic or type(value) ~= "number" or not (value >= 0 and value <= 1) then return end
			if now - (lastLever[command] or 0) < .035 then return end
			lastLever[command] = now
			if command == "Stoker" then stoker = value
			elseif command == "Draft" then draft = value
			else injector = value end
			return
		elseif command == "Refill" and proxy.AssemblyLinearVelocity.Magnitude < .4 and brake > .5 then
			-- A stationary top-up refills the tender, never the boiler itself.
			coal,water = 1,1
			return
		end
		if now - lastCommand < .16 then return end
		lastCommand = now
		if command == "Fire" and not fire then
			fire = true
			if flame then flame.Enabled = true end
		elseif command == "Blower" and fire and pressure >= .095 then
			blower = true
		elseif command == "Pump" and blower and pressure >= .345 then
			pump = true
		elseif command == "Drain" and pressure > .4 and now >= releaseUntil + 3 then
			releaseUntil = now + 1.6
		end
	end
	local function report(slipping, sand)
		mark("Regulator", math.round(regulator * 8))
		mark("Direction", reverser)
		mark("Brake", math.round(brake * 4))
		mark("BrakeLine", math.round(brakeLine * 20))
		mark("Pressure", math.round(pressure * 100))
		mark("SafetyValves", valves)
		mark("Effort", math.round(cutoff * 20))
		mark("Slipping", slipping)
		mark("Sanding", sand)
	end
	local function output(target, torque)
		local sign = math.sign(target)
		local angular = math.abs(target)/radius
		if proxy.Torque ~= torque then proxy.Torque = torque end
		if proxy.Throttle ~= sign then proxy.Throttle = sign end
		proxy.MaxSpeed = angular
	end
	-- Normalized gameplay setpoints. A hot fire keeps making steam as the
	-- regulator closes. The second valve only lifts if pressure keeps rising.
	local function boiler(dt, speedRatio)
		fireman(dt,speedRatio)
		if not fire then return end
		if not hot then
			local ceiling = if blower then .985 else .15
			pressure = math.min(ceiling,pressure+dt*(if blower then .044 else .022)*(if automatic then 1 else math.min(1.15,glow/.60)))
			hot = pressure >= .985
			return
		end
		local fireTarget = math.min(1, cutoff * 1.35)
		local timeConstant = if valves > 0 then 1.1 elseif fireTarget > heat then 1.8 else 18
		heat += (fireTarget - heat) * (1 - math.exp(-dt / timeConstant))
		local firing = if pressure < .96 then 1 else .055 + .945 * heat
		local supply = .012 * (1 - cutoff) * firing + math.min(.0102,.0088*(.25+speedRatio)) * cutoff * heat
		local capacity = math.clamp(glow/(.28+.64*cutoff),0,1.22)
		supply *= capacity
		if not automatic then
			-- Overfiring keeps generating steam at rest. An overfull boiler primes.
			supply += math.max(0,glow-.55)*.009
			if glass > .86 then supply *= .58 end
		end
		if glass < .22 then supply = 0 end
		local demand = .009 * cutoff * (.25 + speedRatio) * (1 + math.min(.4,load*.15))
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

	local function auxiliaries(dt,now)
		local wasReady = ready
		local manual = now < releaseUntil
		local airUse = math.max(0,lastBrake-brake) * (8 + math.min(8,cars*.8))
		lastBrake = brake
		air = math.max(0,air-airUse-.55*dt)
		if pump and pressure > .32 then
			if air <= 98 then charging = true end
			if charging then
				air = math.min(115,air + dt*(if air < 90 then 8.6 else 5.5))
				if air >= 115 then charging = false end
			end
		else charging = false end
		local steamUse = (if charging then .0009 else 0) + (if manual then .012 else 0)
		pressure = math.max(0,pressure-dt*steamUse)
		ready = pump and glass >= .22 and pressure >= (if wasReady then .36 else .80)
			and air >= (if wasReady then 65 else 90)
		if ready ~= wasReady then
			for _,lamp in lamps do lamp.Enabled = ready end
		end
		if not ready then
			regulator,brake = 0,1
			if wasReady then cutoff = 0 end
			if proxy.AssemblyLinearVelocity.Magnitude < .4 then reverser,desired = 0,0 end
		end
		mark("FireLit",fire)
		mark("Blower",blower)
		mark("PumpOpen",pump)
		mark("Compressor",charging)
		mark("Drain",manual)
		mark("AirPSI",math.round(air))
		mark("BoilerPSI",math.round(pressure*200))
		mark("Ready",ready)
	end
	local opened, emergency, recovering = -math.huge,false,false
	local tires, mode = {}, "normal"
	local function surface(nextMode)
		if mode == nextMode then return end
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
	local function tickDrive(dt)
		local now = os.clock()
		local speed = math.abs(proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector))
		local wheel = 0
		for _,p in powered do
			wheel += math.abs(p.AssemblyAngularVelocity:Dot(p.CFrame.RightVector))*radius
		end
		wheel /= #powered
		local sand = now < sandUntil
		if now >= nextWeigh then
			nextWeigh = now + 1
			cars,mass = inspect()
			load = mass + cars * .035
			mark("Cars",cars)
			mark("LoadPercent",math.round(100*mass))
			mark("LimitMPH",math.round(500/math.sqrt(1+.62*load))/10)
		end
		local limit = LIGHT_LIMIT / math.sqrt(1+.62*load)
		local speedRatio = math.clamp(speed / limit, 0, 1)
		auxiliaries(dt,now)
		brakeLine += math.clamp(brake-brakeLine, -dt*1.05, dt*(if emergency then 2.8 else .67)/(1+.035*cars))
		local admission = if reverser ~= 0 and brake == 0 then regulator else 0
		cutoff += math.clamp(admission-cutoff, -dt*2.8, dt*1.7)
		boiler(dt, speedRatio)
		local effort = cutoff * math.min(1,pressure/.92)
		-- Sand or easing off restores adhesion. Only the ten tire contact
		-- surfaces change grip. Flanges, guides and the couplers stay untouched.
		local grip = math.clamp(model:GetAttribute("RailAdhesion") or 1,.45,1.3)
		local overload = not spun and not sand and brake == 0 and brakeLine < .04
			and now - opened < 2.3 and speed < 14 and effort*(1+.15*load) > .76*grip
		if overload then
			spun = true
			slipUntil = now + math.clamp(.7+effort*.65+.24*load,.9,1.8)
		end
		if speed < .65 and regulator < .25 then spun = false end
		if brake > 0 or sand or regulator < .45 then slipUntil = 0 end
		local spinning = now < slipUntil
		local slip = wheel > speed+1.65 and effort > .15 and brake == 0 and not sand
		-- Shoe friction rises as the tires slow. Full service remains below
		-- dry adhesion. A dump or poor rail can lock the drivers near a stop.
		local shoe = 1 - .36*math.clamp((speed-3)/15,0,1)
		local demand = brakeLine * shoe * (if emergency then 1.24 else .87)
		local lock = not sand and speed > 3 and demand > grip and brake >= .75
		local sliding = brake > 0 and speed > 3 and wheel < speed*.56
		surface(if lock then "slide" elseif spinning then "spin" else "normal")
		mark("Sliding",sliding)
		mark("Emergency",emergency)
		local target = if reverser == 0 or brakeLine > .01 then 0 else limit * effort
		local traction = (if sand then 4.1 else 3.6)/(1+.7*load)
		-- In this model 1 stud = 0.22225 m. On level track full service
		-- targets 0.70 m/s² before the trailing-load correction.
		local drag = if brakeLine > .01 then
			.12 + (if emergency then 3.7 else 3.03)*brakeLine/(1+.5*load)
			elseif regulator == 0 then .36 else 1.1
		if lock or spinning or recovering then desired = speed end
		recovering = lock or spinning
		desired = math.min(desired, speed+1.6)
		desired += math.clamp(target-desired, -dt*drag, dt*traction)
		if desired < .12 and target == 0 then desired = 0 end
		local rim = if lock then 0 elseif spinning then speed+math.min(18,8+10*effort) else desired
		output(reverser*rim, if spinning then seat.Torque*.28 else seat.Torque)
		report(slip, sand)
	end
	local function disconnect()
		if connection then connection:Disconnect() connection = nil end
	end
	local elapsed = 0
	local function update(th, rev, br, occupied, sand, dump)
		if not occupied then
			disconnect()
			surface("normal")
			emergency, recovering, opened = false,false,-math.huge
			mark("Sliding",false)
			mark("Emergency",false)
			driver, spun = nil, false
			regulator, reverser, brake, brakeLine, cutoff, desired = 0, 0, 1, 1, 0, 0
			sandUntil, sandReady, slipUntil = 0, 0, 0
			if valves > 0 then pressure = .965 end
			valves, heat, charging, releaseUntil, lastBrake = 0, 0, false, 0, 1
			mark("Compressor",false)
			mark("Drain",false)
			output(0, seat.Torque)
			report(false, false)
			return
		end
		if not driver then
			driver = true
			desired = 0
			elapsed = 0
			connection = RunService.Heartbeat:Connect(function(dt)
				if not seat:IsDescendantOf(workspace) or not proxy.Parent then disconnect() return end
				elapsed += dt
				if elapsed >= 0.05 then
					tickDrive(math.min(elapsed,0.16))
					elapsed = 0
				end
			end)
		end
		local now = os.clock()
		if sand and now >= sandReady then sandUntil, sandReady = now+4, now+6 end
		if rev ~= reverser then desired, cutoff = 0, 0 end
		if regulator <= .125 and th > .125 then opened = now end
		if dump and ready then emergency = true
		elseif br < 1 and th == 0 then emergency = false end
		if emergency then th,br = 0,1 end
		reverser = rev
		regulator = if rev ~= 0 then math.round(th * 8)/8 else 0
		brake = math.round(br*4)/4
		if brake > 0 then regulator = 0 end
		report(now < slipUntil and now >= sandUntil, now < sandUntil)
	end
	model.Destroying:Connect(disconnect)
	seat.Destroying:Connect(disconnect)
	return update, start
end

return Engineer
