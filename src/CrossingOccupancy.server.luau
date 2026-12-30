-- Each crossing has approaches on both sides. All four sites run along the X axis.
local crossing = script.Parent
local control = crossing:WaitForChild("ControlBox")
local state = control:WaitForChild("IsOn")
local center = control.Up.Position
local minX, maxX = center.X, center.X
local minZ, maxZ = center.Z, center.Z
local tracked = {}
local holdUntil = 0
local automatic = false
local running = false
local manual = false

-- Drive the existing hinge to its stops. The old vertical velocity control
-- could stall near vertical, and took longer than a fast approach to lower.
local gateCommand = control.CrossingValues.Gate
for _,gate in crossing:GetChildren() do
	if gate.Name ~= "Crossing Gate" then continue end
	local arm = gate.CrossingArms
	local hinge = gate:FindFirstChildWhichIsA("HingeConstraint",true)
	local velocity = arm.Engine:FindFirstChildOfClass("BodyVelocity")
	if not hinge then continue end
	if velocity then velocity.MaxForce = Vector3.zero end
	hinge.AngularSpeed = .45
	hinge.ServoMaxTorque = 25000
	local function command()
		hinge.TargetAngle = if gateCommand.Value then -89 else -2
	end
	command()
	hinge.ActuatorType = Enum.ActuatorType.Servo
	gateCommand.Changed:Connect(command)
end

local function getVehicle(hit)
	if hit.Anchored then return nil end
	local model = hit.Parent
	while model and model ~= workspace do
		if model:IsA("Model") and model:FindFirstChild("Track") and model.Track:IsA("StringValue") then
			return model
		end
		model = model.Parent
	end
	return nil
end

local function setAutomatic(down)
	automatic = down
	state.Value = manual or automatic
end

-- Touch events only add an assembly. One loop handles all cars and expires stale entries.
local function monitor()
	running = true
	while crossing.Parent do
		local occupied = false
		for root, vehicle in tracked do
			if not root:IsDescendantOf(vehicle) or not vehicle:IsDescendantOf(workspace) then
				tracked[root] = nil
			else
				local x = root.Position.X
				if x < minX - 100 or x > maxX + 100 then
					tracked[root] = nil
				else
					occupied = true
				end
			end
		end
		if occupied then holdUntil = os.clock() + 10 end
		if os.clock() >= holdUntil then break end
		task.wait(0.5)
	end
	setAutomatic(false)
	running = false
end

local function approach(hit)
	local root = hit.AssemblyRootPart or hit
	if root.Anchored or tracked[root] then return end
	local vehicle = getVehicle(hit)
	if not vehicle then return end
	tracked[root] = vehicle
	holdUntil = os.clock() + 10
	setAutomatic(true)
	if not running then task.spawn(monitor) end
end

for _, sensor in crossing:GetChildren() do
	if sensor:IsA("BasePart") and sensor.Name == "Activate" then
		minX = math.min(minX, sensor.Position.X)
		maxX = math.max(maxX, sensor.Position.X)
		minZ = math.min(minZ, sensor.Position.Z)
		maxZ = math.max(maxZ, sensor.Position.Z)
		sensor.Touched:Connect(approach)
	end
end

-- Rail Drive sets anchored frames directly, so wheel touches are unreliable.
-- Both ends of every locomotive and coach are already tagged by StockControls.
-- Use the same approach limits as the sensors, including the diverging track.
local tags = game:GetService("CollectionService")
local ends = {}
local scanning = false
local function scan()
	scanning = true
	while crossing.Parent and next(ends) do
		local occupied = false
		local now = os.clock()
		for port, sample in ends do
			if not port:IsDescendantOf(workspace) then
				ends[port] = nil
				continue
			end
			local pos = port.Position
			local dx = pos.X - center.X
			local step = pos.X - (sample.x or pos.X)
			local elapsed = math.max(.05, now - (sample.time or now))
			local first = sample.x == nil
			sample.x, sample.time = pos.X, now
			-- The far end of the map doubles back at the same X, thousands
			-- of studs away. Keep the detector on this section of the line.
			local onLine = pos.Z >= minZ - 125 and pos.Z <= maxZ + 125
				and math.abs(pos.Y - center.Y) <= 45
			local inbound = step * dx < 0
			local approach = if dx < 0 then center.X - minX else maxX - center.X
			local distance = math.abs(dx)
			-- Give faster trains advance warning on the short approaches.
			-- Keep a stopped train protected after it has entered the section.
			local reach = math.max(approach, math.min(1050, math.abs(step) / elapsed * 10))
			if not onLine or distance > math.max(approach, 1050) + 100 then
				sample.active = false
			elseif distance <= 100 then
				sample.active = true
			elseif first or math.abs(step) > .002 then
				sample.active = (inbound or first) and (distance <= reach or sample.active == true)
			end
			if sample.active then occupied = true end
		end
		if occupied then
			holdUntil = now + 10
			if not automatic then setAutomatic(true) end
			if not running then task.spawn(monitor) end
		end
		task.wait(.1)
	end
	scanning = false
end
local function register(port)
	if not port:IsA("BasePart") or not port:IsDescendantOf(workspace) then return end
	ends[port] = {}
	if not scanning then task.spawn(scan) end
end
tags:GetInstanceAddedSignal("MovingCoupler"):Connect(register)
tags:GetInstanceRemovedSignal("MovingCoupler"):Connect(function(port)
	ends[port] = nil
end)
for _, port in tags:GetTagged("MovingCoupler") do register(port) end

-- Manual lowering latches. Manual release still respects detected traffic.
control.Down.ClickDetector.MouseClick:Connect(function()
	manual = true
	state.Value = true
end)
control.Up.ClickDetector.MouseClick:Connect(function()
	manual = false
	state.Value = automatic
end)
