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
local input = game:GetService("UserInputService")
local menu = game:GetService("GuiService")
local currentSeat, session
local function inCab(seat)
	local char = player.Character
	local human = char and char:FindFirstChildOfClass("Humanoid")
	return human and human.Health > 0 and human.SeatPart == seat and seat:IsDescendantOf(workspace)
end
local function releaseLook()
	if not session then return end
	session.mouse,session.touch = false,nil
	input.MouseBehavior = Enum.MouseBehavior.Default
	input.MouseIconEnabled = true
end
local function exit()
	local state = session
	if not state then return end
	releaseLook()
	session,currentSeat = nil,nil
	RunService:UnbindFromRenderStep("No90CabLook")
	for part,old in state.hidden do
		if part.Parent then part.LocalTransparencyModifier = old end
	end
	local cam = state.camera
	if cam.Parent then
		if state.subject and state.subject.Parent then cam.CameraSubject = state.subject end
		cam.CameraType = state.kind
		if state.kind == Enum.CameraType.Scriptable then
			cam.CFrame,cam.Focus = state.frame,state.focus
		end
	end
	player.CameraMode = state.mode
	input.MouseBehavior,input.MouseIconEnabled = state.behavior,state.icon
end
local function look(dx,dy)
	session.yaw = (session.yaw-dx*.0045+math.pi)%(math.pi*2)-math.pi
	session.pitch = math.clamp(session.pitch-dy*.0045,-1.32,1.32)
end
input.InputBegan:Connect(function(i,processed)
	if not session or menu.MenuIsOpen or input:GetFocusedTextBox() then return end
	if i.UserInputType == Enum.UserInputType.MouseButton2 then
		session.mouse = true
		session.cursor = input:GetMouseLocation()
		input.MouseBehavior = Enum.MouseBehavior.Default
	elseif i.UserInputType == Enum.UserInputType.Touch and not processed and not session.touch then
		local gui = player.PlayerGui:FindFirstChild("Car")
		local panel = gui and gui:FindFirstChild("Frame")
		if not panel or i.Position.X < panel.AbsolutePosition.X then
			session.touch = i
			session.last = i.Position
		end
	end
end)
input.InputChanged:Connect(function(i)
	if not session then return end
	if i == session.touch then
		local delta = i.Position-session.last
		session.last = i.Position
		look(delta.X,delta.Y)
	end
end)
input.InputEnded:Connect(function(i)
	if session and (i == session.touch or i.UserInputType == Enum.UserInputType.MouseButton2) then releaseLook() end
end)
input.WindowFocusReleased:Connect(releaseLook)
input.TextBoxFocused:Connect(releaseLook)
menu.MenuOpened:Connect(releaseLook)
cameraToggle.Event:Connect(function(seat,enable)
	if not enable then if seat == currentSeat then exit() end return end
	if currentSeat or not seat:GetAttribute("EngineerV2") or not inCab(seat) then return end
	local cam,character = workspace.CurrentCamera,player.Character
	local head = character:FindFirstChild("Head")
	if not cam or not head then return end
	currentSeat = seat
	local eye = seat.CFrame:PointToObjectSpace(head.Position)
	session = {camera=cam,subject=cam.CameraSubject,kind=cam.CameraType,mode=player.CameraMode,
		frame=cam.CFrame,focus=cam.Focus,behavior=input.MouseBehavior,icon=input.MouseIconEnabled,
		yaw=0,pitch=0,hidden={}}
	for _,part in character:GetDescendants() do
		if part:IsA("BasePart") and (part == head or part:FindFirstAncestorOfClass("Accessory")) then
			session.hidden[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
		end
	end
	player.CameraMode = Enum.CameraMode.Classic
	cam.CameraType = Enum.CameraType.Scriptable
	releaseLook()
	RunService:BindToRenderStep("No90CabLook",Enum.RenderPriority.Camera.Value+1,function()
		if not session or not inCab(seat) or cam ~= workspace.CurrentCamera then exit() return end
		if not menu.MenuIsOpen then
			if input.MouseBehavior ~= Enum.MouseBehavior.Default then input.MouseBehavior = Enum.MouseBehavior.Default end
			if session.mouse then
				local pos = input:GetMouseLocation()
				local delta = pos-session.cursor
				session.cursor = pos
				look(delta.X,delta.Y)
			end
		end
		local view = seat.CFrame * CFrame.new(eye.X,eye.Y+.18,eye.Z-.28)
			* CFrame.Angles(0,session.yaw,0)*CFrame.Angles(session.pitch,0,0)
		cam.CFrame = view
		cam.Focus = view * CFrame.new(0,0,-30)
	end)
end)
script.Destroying:Connect(exit)
cameraToggle.Parent = player:WaitForChild("PlayerScripts")
player.CharacterRemoving:Connect(exit)
local function sample(parent, name, id, loop, range)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. id
	sound.Volume = 0
	sound.Looped = loop
	sound.RollOffMinDistance, sound.RollOffMaxDistance = math.clamp(range*.063,19,67), range
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.Parent = parent
	return sound
end

-- One group-owned mono recording. Region endpoints match audio/90/regions.json.
local bank = script:GetAttribute("No90Audio") or "125639236332936"
local function clip(at,name,first,last,loop,range)
	if not bank then return nil end
	local audio = sample(at,name,bank,loop,range)
	audio.PlaybackRegionsEnabled = true
	audio.PlaybackRegion = NumberRange.new(first,last)
	if loop then audio.LoopRegion = audio.PlaybackRegion end
	return audio
end

local function trigger(sound)
	if sound.PlaybackRegionsEnabled then sound.TimePosition = sound.PlaybackRegion.Min end
	sound:Play()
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
		for snd,old in e.signals or {} do
			if snd.Parent and snd.SoundGroup==e.group then
				snd.SoundGroup=old[1]
				snd.RollOffMinDistance,snd.RollOffMaxDistance,snd.RollOffMode=old[2],old[3],old[4]
			end
		end
		if e.group then e.group:Destroy() end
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
	local pump = at("AirPump", Vector3.new(-5.77,3.82,-5.66))
	e.pump = sample(pump,"SteamAirCompressor",99319115779794,true,360)
	e.idle = sample(stack,"Firebox",123067080560750,true,270)
	e.air = sample(gear,"CylinderSteam",130730262452898,true,390)
	e.rail = sample(gear,"RunningGear",8280825027,true,460)
	e.squeal = sample(gear,"BrakeShoes",115235942061332,true,520)
	e.skid = sample(gear,"WheelSlip",3277777247,true,415)
	e.release = sample(gear,"AirRelease",7918847904,false,350)
	e.pipe = sample(at("BrakePipe",Vector3.new(3.5,3,10)),"BrakePipeExhaust",130730262452898,true,410)
	e.hissTime,e.hissGain,e.dump = 0,0,false
	e.recordedPump = clip(pump,"No90Pump",0,3.456,true,420)
	e.startRush = clip(gear,"CylinderCockRush",3.706,7.398,false,450)
	e.bell = clip(at("BellAttack",Vector3.new(0,12,-17)),"FirstBellStroke",11.388,12.479,false,750)
	e.slow,e.power = {},{}
	for i,start in {9.496,9.969,10.442,10.915} do
		e.slow[i] = clip(stack,"No90Slow"..i,start,start+.223,false,1060)
	end
	for i,start in {7.648,8.11,8.572,9.034} do
		e.power[i] = clip(stack,"No90Power"..i,start,start+.212,false,1060)
	end
	e.standing = 0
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
	e.pumpMist = mist(pump)
	e.pumpMist.Speed = NumberRange.new(4,7)
	e.pumpMist.Lifetime = NumberRange.new(.45,.9)
	e.pumpMist.Size = NumberSequence.new(.25,2)
	e.pumpTime = 0
	e.smoke = mist(stack)
	-- Exhaust leaves in world space. A little entrainment carries the
	-- first curl forward before drag and wind peel it off the train.
	e.smoke.Lifetime = NumberRange.new(2.15,3.25)
	e.smoke.SpreadAngle = Vector2.new(8,8)
	e.smoke.Drag = .88
	e.smoke.VelocityInheritance = .13
	e.smoke.WindAffectsDrag = true
	e.smoke.Acceleration = Vector3.new(.8,3,.45)
	e.smoke.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,1.55),NumberSequenceKeypoint.new(.16,5.6,1.2),NumberSequenceKeypoint.new(.56,11,2),NumberSequenceKeypoint.new(1,17,3)})
	e.smoke.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,.24),NumberSequenceKeypoint.new(.18,.47),NumberSequenceKeypoint.new(.68,.83),NumberSequenceKeypoint.new(1,1)})
	e.vapor = mist(stack)
	e.vapor.Name = "ExhaustSteam"
	e.vapor.Speed = NumberRange.new(21,31)
	e.vapor.SpreadAngle = Vector2.new(7,7)
	e.vapor.VelocityInheritance = .21
	e.vapor.Lifetime = NumberRange.new(.46,.94)
	e.vapor.Drag = 1.45
	e.vapor.WindAffectsDrag = true
	e.vapor.Size = NumberSequence.new(.85,8)
	e.vapor.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,.28),NumberSequenceKeypoint.new(.33,.69),NumberSequenceKeypoint.new(1,1)})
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
	-- A single spatial mix per streamed locomotive, with an outdoor reflection
	-- tail and distance-dependent loss of high frequencies.
	local group = Instance.new("SoundGroup")
	group.Name = "No90Outdoor"
	group.Parent = game:GetService("SoundService")
	e.group = group
	local eq = Instance.new("EqualizerSoundEffect")
	e.eq = eq
	eq.LowGain,eq.MidGain,eq.HighGain = 1.3,-.65,0
	eq.Priority = 1
	eq.Parent = group
	local dynamics = Instance.new("CompressorSoundEffect")
	dynamics.Threshold,dynamics.Ratio,dynamics.Attack,dynamics.Release = -7,2,.024,.24
	dynamics.Priority = 2
	dynamics.Parent = group
	local tail = Instance.new("ReverbSoundEffect")
	tail.DecayTime,tail.Density,tail.Diffusion = 1.32,.63,.75
	tail.DryLevel,tail.WetLevel = 0,-20
	tail.Priority = 3
	tail.Parent = group
	e.tail = tail
	for _,point in e.points do
		for _,snd in point:GetChildren() do
			if snd:IsA("Sound") then snd.SoundGroup=group end
		end
	end
	e.signals = {}
	local function placeSignal(snd,near,far)
		if not snd or not snd:IsA("Sound") then return end
		e.signals[snd]={snd.SoundGroup,snd.RollOffMinDistance,snd.RollOffMaxDistance,snd.RollOffMode}
		snd.SoundGroup = group
		snd.RollOffMinDistance,snd.RollOffMaxDistance = near,far
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
	end
	local whistle = body:FindFirstChild("Whistle")
	placeSignal(whistle and whistle:FindFirstChild("Sound"),92,1650)
	placeSignal(body.Parent:FindFirstChild("BellLoop",true),47,750)
	e.phase,e.beat,e.index,e.tick,e.lastBrake,e.sparkTimer = 0,0,0,0,seat:GetAttribute("Brake") or 4,0
	e.loops = {e.idle,e.air,e.rail,e.squeal,e.skid,e.vent,e.pump,e.pipe,e.recordedPump,e.startRush,e.bell}
	return true
end

local function step(e,seat,dt,distance)
	local proxy = e.proxy
	local signed = proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector)
	local speed = math.abs(signed)
	local axle = e.axle
	local spin = math.abs(axle.AssemblyAngularVelocity:Dot(axle.CFrame.RightVector))
	local wheel = if seat:GetAttribute("Sliding") then spin else math.max(spin, speed/3.2)
	local effort = (seat:GetAttribute("Effort") or 0)/20
	local line = (seat:GetAttribute("BrakeLine") or 0)/20
	local brake = seat:GetAttribute("Brake") or 0
	local slipping = seat:GetAttribute("Slipping")
	local ratio = math.min(1,speed/100.57)
	local fire = seat:GetAttribute("FireLit")
	local steam = math.clamp((seat:GetAttribute("BoilerPSI") or 0)/160,0,1)
	local open = seat:GetAttribute("Drain")
	local drain = effort * math.clamp(1-speed/13,0,1)
	-- Two double-acting cylinders give four exhaust beats per driver revolution.
	if fire and wheel > .09 and steam > .15 and effort > .01 then
		e.phase += wheel*dt*2/math.pi
		if e.phase >= 1 then
			e.phase %= 1
			e.index = (e.index % #e.puffs)+1
			e.beat = (e.beat%4)+1
			local take = if wheel < 6.8 then e.slow[e.beat] else e.power[e.beat]
			local snd = if take and take.IsLoaded then take else e.puffs[e.index]
			snd.Volume = (.13 + 1.85*effort^0.7) * (if e.beat == 1 then 1.1 else .97) / (1+0.54*ratio)
			snd.PlaybackSpeed = .90 + .17*effort + .09*ratio + .012*(e.beat-2)
			if take and take.IsLoaded then snd.Volume *= .72 end
			trigger(snd)
			if distance < 720 and effort > .025 then
				e.smoke:Emit(if distance < 310 then 2+math.round(2*effort) else 1)
				if distance < 400 then e.vapor:Emit(if slipping then 6 else 2) end
				if drain>.09 and distance<200 then e.drains[1+e.beat%2]:Emit(3) end
			end
		end
	else e.phase = .93 end
	e.tick += dt
	if e.tick < .08 then return end
	local period = e.tick
	e.tick = 0
	local depth = math.clamp((distance-35)/690,0,1)
	local cabin = seat == currentSeat
	local tone = math.round(depth*24) + (if cabin then 30 else 0)
	if tone ~= e.tone then
		e.tone = tone
		e.eq.HighGain = -10*depth - (if cabin then 2.8 else 0)
		e.tail.WetLevel = -21+depth*5+(if cabin then 2 else 0)
	end
	local bell = seat:GetAttribute("BellActive")
	if bell and not e.bellOn and e.bell and e.bell.IsLoaded and distance < 750 then
		e.bell.Volume = 1.35
		trigger(e.bell)
	end
	e.bellOn = bell
	if speed < .6 and effort == 0 then
		e.standing += period
	elseif effort > .025 then
		if e.standing >= 10 and distance < 450 and e.startRush and e.startRush.IsLoaded then
			e.startRush.Volume = .9
			trigger(e.startRush)
		end
		e.standing = 0
	end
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
	local pumping = seat:GetAttribute("Compressor") and distance < 360
	local pitch = .81+.22*steam-.13*(seat:GetAttribute("AirPSI") or 0)/115
	local useRecording = e.recordedPump and e.recordedPump.IsLoaded
	mix(e.pump, if pumping and not useRecording then 1.18-.28*rolling else 0,pitch,period)
	if useRecording then mix(e.recordedPump,if pumping then 1.18-.28*rolling else 0,pitch,period) end
	e.pumpTime -= period
	if pumping and distance < 245 and e.pumpTime <= 0 then
		e.pumpTime = .432/pitch
		e.pumpMist:Emit(2)
	end
	if open and distance < 260 then
		for _,nozzle in e.drains do nozzle:Emit(4) end
	end
	mix(e.idle, if fire then .48-.28*effort else 0, .97+.06*effort, period)
	mix(e.rail, rolling*(.12+.24*ratio), .63+.88*ratio, period)
	mix(e.air,if open then 1.26 else .1*steam+.52*drain+.19*effort, .94+.16*effort, period)
	mix(e.squeal,line*math.clamp((speed-.6)/6,0,1)*.92, .81+.34*ratio, period)
	local sliding = seat:GetAttribute("Sliding")
	mix(e.skid,if sliding then 1.17 elseif slipping then .88 else 0, if sliding then .78 else 1.08+.23*effort, period)
	local dump = seat:GetAttribute("Emergency") == true
	if brake > e.lastBrake or (dump and not e.dump) then
		local steps = math.max(1,brake-e.lastBrake)
		e.hissGain = if dump then 1.8 else .68+.17*steps
		e.hissTime = if dump then 2.9 else math.min(1.8,e.hissTime+.22+.26*steps)
	end
	e.dump = dump
	local exhausting = e.hissTime > 0 and distance < 410
	mix(e.pipe, if exhausting then e.hissGain*math.min(1,e.hissTime*4) else 0,if dump then .79 else 1.04,period)
	e.hissTime = math.max(0,e.hissTime-period)
	if brake<e.lastBrake and distance<340 then
		e.release.Volume = .3+.18*(e.lastBrake-brake)
		e.release:Play()
	end
	e.lastBrake = brake
	local heat = (seat:GetAttribute("Heat") or 0)/100
	local grate = (seat:GetAttribute("Firebed") or 0)/100
	local rich = math.max(0,grate-.67) + math.max(0,(seat:GetAttribute("Stoker") or 0)/100-heat)*.32
	local band = math.clamp(math.round(effort*5+heat*2+rich*5),0,8)
	if e.band ~= band then
		e.band = band
		local tint = Color3.fromRGB(211,215,210):Lerp(Color3.fromRGB(83,82,79),band/8)
		e.smoke.Color = ColorSequence.new(tint, Color3.fromRGB(214,212,207))
		e.smoke.Speed = NumberRange.new(4+band*1.6,8+band*2.2)
		e.smoke.Rate = 4+band*.5
	end
	e.smoke.Enabled = fire == true and heat > .01 and distance < 720
	e.sparkTimer -= period
	if distance<220 and (sliding or line>=.75) and speed>14 and e.sparkTimer<=0 then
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
