-- Spatial exhaust, steam and running gear for the Engineer V2 prototype.
-- All short transients use a bounded pool. No effect instances are replicated per beat.
local tags = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local engines = {}
-- The seat's UI can be removed by replication before LocalScript teardown fires.
-- Let the persistent client own first-person mode and restore the exact previous mode.
local player = game:GetService("Players").LocalPlayer
local cameraToggle = Instance.new("BindableEvent")
cameraToggle.Name = "EngineerView"
local currentSeat, oldMode
local function exit()
	if currentSeat then
		currentSeat = nil
		player.CameraMode = oldMode
	end
end
local function inCab(seat)
	local char = player.Character
	local human = char and char:FindFirstChildOfClass("Humanoid")
	return human and human.Health > 0 and human.SeatPart == seat and seat:IsDescendantOf(workspace)
end
cameraToggle.Event:Connect(function(seat, enable)
	if enable and seat:GetAttribute("EngineerV2") and inCab(seat) then
		if not currentSeat then oldMode = player.CameraMode end
		currentSeat = seat
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	elseif seat == currentSeat then exit() end
end)
cameraToggle.Parent = player:WaitForChild("PlayerScripts")
player.CharacterRemoving:Connect(exit)
local function sample(parent, name, id, loop, range)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = 0
	sound.Looped = loop
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 42, range
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.Parent = parent
	return sound
end

local function mix(sound, goal, pitch, dt)
	sound.Volume += (goal-sound.Volume)*math.min(dt*8, 1)
	sound.PlaybackSpeed = pitch
	if goal > 0.003 then
		if not sound.IsPlaying and sound.IsLoaded then sound:Play() end
	elseif sound.Volume < 0.003 and sound.IsPlaying then
		sound:Stop()
	end
end

local function remove(seat)
	local e = engines[seat]
	engines[seat] = nil
	if e and e.points then
		for _,p in e.points do p:Destroy() end
	end
end

local function mount(e,seat)
	local body = seat.Parent
	local proxy = body and body:FindFirstChild("GOING")
	local link = seat:FindFirstChild("DriverAxle")
	if not proxy or not link or not link.Value then return false end
	e.proxy, e.axle = proxy, link.Value
	e.points = {}
	local function at(name, offset)
		local a = Instance.new("Attachment")
		a.Position = offset
		a.Name = name
		a.Parent = proxy
		table.insert(e.points, a)
		return a
	end
	local stack = at("EngineerStack",seat:GetAttribute("StackOffset"))
	local gear = at("EngineerGear",Vector3.new(0,-3,-9))
	e.idle = sample(stack,"Firebox",123067080560750,true,270)
	e.air = sample(gear,"CylinderSteam",130730262452898,true,390)
	e.rail = sample(gear,"RunningGear",8280825027,true,460)
	e.squeal = sample(gear,"BrakeShoes",115235942061332,true,520)
	e.skid = sample(gear,"WheelSlip",3277777247,true,415)
	e.release = sample(gear,"AirRelease",7918847904,false,350)
	e.puffs = {}
	for i,id in {80009158006313,83016977291270,86490768657063,80009158006313,86490768657063,83016977291270} do
		e.puffs[i] = sample(stack,"Exhaust"..i,id,false,1060)
	end
	local function mist(a)
		local p = Instance.new("ParticleEmitter")
		p.Name = "Steam"
		p.Texture = "rbxasset://textures/particles/smoke_main.dds"
		p.Enabled = false
		p.Lifetime = NumberRange.new(1.25,2.1)
		p.Speed = NumberRange.new(7,12)
		p.Drag = 0.72
		p.SpreadAngle = Vector2.new(12,12)
		p.Rotation = NumberRange.new(-180,180)
		p.RotSpeed = NumberRange.new(-35,35)
		p.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,1.9),NumberSequenceKeypoint.new(.32,6),NumberSequenceKeypoint.new(1,12)})
		p.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,.31),NumberSequenceKeypoint.new(.4,.64),NumberSequenceKeypoint.new(1,1)})
		p.Parent = a
		return p
	end
	-- The paired fittings on the steam dome sit just ahead of the whistle.
	e.valves = {}
	for i,x in {-.49,.34} do
		local port = at("SafetyValve"..i, Vector3.new(x,12.56,-3.75))
		local jet = mist(port)
		jet.SpreadAngle = Vector2.new(5,5)
		jet.Speed = NumberRange.new(34,44)
		jet.Drag = 1.9
		jet.Rate = 34
		jet.Lifetime = NumberRange.new(.64,1.05)
		jet.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,.34),NumberSequenceKeypoint.new(.25,1.65),NumberSequenceKeypoint.new(1,6.7)})
		jet.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.45,.42),NumberSequenceKeypoint.new(1,1)})
		jet.Acceleration = Vector3.new(if i == 1 then -3 else 3,5,0)
		e.valves[i] = jet
	end
	e.vent = sample(e.valves[1].Parent,"SafetyValveHiss",130730262452898,true,560)
	e.ventCount = 0
	e.smoke = mist(stack)
	e.smoke.Acceleration = Vector3.new(0,4,0)
	e.drains, e.sparks = {}, {}
	for _,side in {-1,1} do
		local nozzle = mist(at("CylinderDrain", Vector3.new(4.6*side,-4.6,-26.5)))
		nozzle.EmissionDirection = if side==1 then Enum.NormalId.Right else Enum.NormalId.Left
		nozzle.Lifetime = NumberRange.new(.34,.74)
		nozzle.Size = NumberSequence.new(.48,3.5)
		nozzle.Speed = NumberRange.new(6,11)
		table.insert(e.drains,nozzle)
		for _,z in {-2.2,-15.8} do
			local spark = Instance.new("ParticleEmitter")
			spark.Name = "ShoeSparks"
			spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			spark.Enabled = false
			spark.LightEmission = 1
			spark.Color = ColorSequence.new(Color3.fromRGB(255,219,120),Color3.fromRGB(247,75,13))
			spark.Lifetime = NumberRange.new(.10,.25)
			spark.Speed = NumberRange.new(6,13)
			spark.SpreadAngle = Vector2.new(23,32)
			spark.Acceleration = Vector3.new(0,-44,0)
			spark.Size = NumberSequence.new(.32,.035)
			spark.Parent = at("BrakeShoe",Vector3.new(3.33*side,-5.9,z))
			table.insert(e.sparks,spark)
		end
	end
	e.phase,e.beat,e.index,e.tick,e.lastBrake,e.sparkTimer = 0,0,0,0,seat:GetAttribute("Brake") or 4,0
	e.loops = {e.idle,e.air,e.rail,e.squeal,e.skid,e.vent}
	return true
end

local function step(e,seat,dt,distance)
	local proxy = e.proxy
	local signed = proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector)
	local speed = math.abs(signed)
	local axle = e.axle
	local spin = math.abs(axle.AssemblyAngularVelocity:Dot(axle.CFrame.RightVector))
	local wheel = math.max(spin, speed/3.2)
	local effort = (seat:GetAttribute("Effort") or 0)/20
	local line = (seat:GetAttribute("BrakeLine") or 0)/20
	local brake = seat:GetAttribute("Brake") or 0
	local slipping = seat:GetAttribute("Slipping")
	local ratio = math.min(1,speed/57.6)
	local drain = effort * math.clamp(1-speed/13,0,1)
	-- Two double-acting cylinders give four exhaust beats per driver revolution.
	if wheel > .09 then
		e.phase += wheel*dt*2/math.pi
		if e.phase >= 1 then
			e.phase %= 1
			e.index = (e.index % #e.puffs)+1
			e.beat = (e.beat%4)+1
			local snd = e.puffs[e.index]
			snd.Volume = (.13 + 1.85*effort^0.7) * (if e.beat == 1 then 1.1 else .97) / (1+0.54*ratio)
			snd.PlaybackSpeed = .90 + .17*effort + .09*ratio + .012*(e.beat-2)
			snd:Play()
			if distance < 720 and effort > .025 then
				e.smoke:Emit(if distance < 310 then 2+math.round(3*effort) else 1)
				if drain>.09 and distance<200 then e.drains[1+e.beat%2]:Emit(3) end
			end
		end
	else e.phase = .93 end
	e.tick += dt
	if e.tick < .08 then return end
	local period = e.tick
	e.tick = 0
	local count = seat:GetAttribute("SafetyValves") or 0
	if count > e.ventCount then
		e.surge = 1
		for i=e.ventCount+1,count do
			if distance < 425 then e.valves[i]:Emit(7) end
		end
	end
	for i,jet in e.valves do
		local visible = i <= count and distance < 675
		if jet.Enabled ~= visible then jet.Enabled = visible end
	end
	e.ventCount = count
	e.surge = (e.surge or 0)*math.exp(-period*4)
	local hiss = if count > 0 and distance < 560 then .96+.36*count+1.1*e.surge else 0
	mix(e.vent, hiss, 1.18+.08*count+.2*e.surge, period)
	local rolling = math.clamp(speed/12,0,1)
	mix(e.idle, .48-.28*effort, .97+.06*effort, period)
	mix(e.rail, rolling*(.12+.24*ratio), .63+.88*ratio, period)
	mix(e.air,.1+.52*drain+.19*effort, .94+.16*effort, period)
	mix(e.squeal,line*math.clamp((speed-.6)/6,0,1)*.92, .81+.34*ratio, period)
	mix(e.skid,if slipping then .88 else 0, 1.08+.23*effort, period)
	if brake<e.lastBrake and distance<340 then
		e.release.Volume = .3+.18*(e.lastBrake-brake)
		e.release:Play()
	end
	e.lastBrake = brake
	local band = math.round(effort*8)
	if e.band ~= band then
		e.band = band
		local tint = Color3.fromRGB(211,215,210):Lerp(Color3.fromRGB(83,82,79),band/8)
		e.smoke.Color = ColorSequence.new(tint, Color3.fromRGB(214,212,207))
		e.smoke.Speed = NumberRange.new(5+band,9+band*2)
		e.smoke.Rate = 4+band
	end
	e.smoke.Enabled = distance < 720
	e.sparkTimer -= period
	if distance<220 and line>=.75 and speed>14 and e.sparkTimer<=0 then
		e.sparkTimer=.21
		for _,p in e.sparks do
			p.EmissionDirection = if signed>0 then Enum.NormalId.Back else Enum.NormalId.Front
			p:Emit(2)
		end
	end
end

local function add(s)
	if s:IsDescendantOf(workspace) then engines[s]={} end
end
tags:GetInstanceAddedSignal("EngineerCab"):Connect(add)
tags:GetInstanceRemovedSignal("EngineerCab"):Connect(remove)
for _,s in tags:GetTagged("EngineerCab") do add(s) end
RunService.Heartbeat:Connect(function(dt)
	if currentSeat and not inCab(currentSeat) then exit() end
	local camera = workspace.CurrentCamera
	if not camera then return end
	for seat,e in engines do
		local distance = (seat.Position-camera.CFrame.Position).Magnitude
		if e.proxy and (not e.proxy.Parent or not e.axle.Parent) then
			remove(seat)
			add(seat)
		elseif distance > 1100 then
			if e.proxy and not e.sleep then
				e.sleep = true
				e.smoke.Enabled = false
				for _,jet in e.valves do jet.Enabled = false end
				for _,sound in e.loops do sound:Stop() end
			end
		elseif e.proxy or mount(e,seat) then
			e.sleep = false
			step(e,seat,math.min(dt,.12),distance)
		end
	end
end)
