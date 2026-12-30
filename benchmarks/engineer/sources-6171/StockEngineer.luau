-- No. 90 pilot. Regulate the five existing hinge motors through their GOING proxy.
-- Targets are wheel-rim studs/second. The 1-stud motor stub drives a 3.2-stud tire.
local RunService = game:GetService("RunService")
local Engineer = {}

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
	local desired, pressure, brakeLine, cutoff = 0, 0.995, 1, 0
	local heat, valves = 0, 0
	local sandUntil, sandReady, slipUntil = 0, 0, 0
	local driver, connection, spun
	local function mark(name, value)
		if seat:GetAttribute(name) ~= value then seat:SetAttribute(name, value) end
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
		local fireTarget = math.min(1, cutoff * 1.35)
		local timeConstant = if valves > 0 then 1.1 elseif fireTarget > heat then 1.8 else 18
		heat += (fireTarget - heat) * (1 - math.exp(-dt / timeConstant))
		local firing = if pressure < .96 then 1 else .055 + .945 * heat
		local supply = .012 * (1 - cutoff) * firing
		local demand = .009 * cutoff * (.25 + speedRatio)
		local vent = if valves == 2 then .019 elseif valves == 1 then .007 else 0
		pressure = math.clamp(pressure + dt * (supply - demand - vent), .48, 1)
		if valves == 0 and pressure >= .999 then
			valves = 1
		elseif valves == 1 and pressure >= 1 then
			valves = 2
		elseif valves > 0 and pressure <= .965 then
			valves = 0
		end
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
		local limit = seat.MaxSpeed * radius
		local speedRatio = math.clamp(speed / limit, 0, 1)
		brakeLine += math.clamp(brake-brakeLine, -dt*1.65, dt*2.5)
		local admission = if reverser ~= 0 and brake == 0 then regulator else 0
		cutoff += math.clamp(admission-cutoff, -dt*2.8, dt*1.7)
		boiler(dt, speedRatio)
		local effort = cutoff * pressure
		-- A hard start can exceed adhesion. Actual axle overspeed triggers the cutback.
		if speed < 0.65 and regulator < 0.5 then spun = false end
		local overload = not spun and not sand and effort > 0.73 and desired < 10 and brakeLine < 0.05
		if wheel-speed > 1.65 and effort > 0.15 and brake == 0 then
			slipUntil = now + 0.65
			spun = true
		end
		local slip = now < slipUntil and brake == 0 and not sand
		local target = if reverser == 0 then 0 else limit * effort
		local traction = if slip then 1.1 elseif sand then 6.4 else 4.7
		local drag = if brakeLine > 0.01 then 0.6 + 14*brakeLine elseif regulator == 0 then 0.52 else 3.8
		if reverser == 0 then drag = math.max(drag, 5.5) end
		if brakeLine > 0.01 then target = 0 end
		if slip then desired = math.max(desired, math.min(speed, target)) end
		desired = math.min(desired, speed+1.6)
		desired += math.clamp(target-desired, -dt*drag, dt*traction)
		if desired < 0.1 and target == 0 then desired = 0 end
		local push = if overload and not slip then math.min(3.7,10-desired) else 0
		local torque = if slip then seat.Torque * 0.23 else seat.Torque
		output(reverser * (desired + push), torque)
		report(slip, sand)
	end
	local function disconnect()
		if connection then connection:Disconnect() connection = nil end
	end
	local elapsed = 0
	local function update(th, rev, br, occupied, sand)
		if not occupied then
			disconnect()
			driver, spun = nil, false
			regulator, reverser, brake, brakeLine, cutoff, desired = 0, 0, 1, 1, 0, 0
			sandUntil, sandReady, slipUntil = 0, 0, 0
			if valves > 0 then pressure = .965 end
			valves, heat = 0, 0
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
		reverser = rev
		regulator = if rev ~= 0 then math.round(th * 8)/8 else 0
		brake = math.round(br*4)/4
		if brake > 0 then regulator = 0 end
		report(now < slipUntil and now >= sandUntil, now < sandUntil)
	end
	model.Destroying:Connect(disconnect)
	return update
end

return Engineer
