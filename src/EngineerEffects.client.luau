-- Spatial exhaust, steam and running gear for the Engineer V2 fleet.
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
	-- A right-drag may have ended during cab view. Let the player camera
	-- reapply active zoom or shift lock instead of replaying a stale mouse grab.
	if state.kind == Enum.CameraType.Scriptable and cam == workspace.CurrentCamera then
		input.MouseBehavior,input.MouseIconEnabled = state.behavior,state.icon
	end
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
		local over=false
		if gui then
			for _,o in gui:GetChildren() do
				if o:IsA("Frame") and o.Visible then
					local delta=Vector2.new(i.Position.X,i.Position.Y)-o.AbsolutePosition
					if delta.X>=0 and delta.Y>=0 and delta.X<=o.AbsoluteSize.X and delta.Y<=o.AbsoluteSize.Y then over=true break end
				end
			end
		end
		if not over then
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
	local eye = seat:GetAttribute("CabEye") or (seat.CFrame:PointToObjectSpace(head.Position) + Vector3.new(0,.18,-.28))
	session = {gui=player.PlayerGui:FindFirstChild("Car"),camera=cam,subject=cam.CameraSubject,kind=cam.CameraType,mode=player.CameraMode,
		frame=cam.CFrame,focus=cam.Focus,behavior=input.MouseBehavior,icon=input.MouseIconEnabled,
		yaw=seat:GetAttribute("CabYaw") or 0,
		pitch=seat:GetAttribute("CabPitch") or (if seat:GetAttribute("CabEye") then -.16 else 0),hidden={}}
	for _,part in character:GetDescendants() do
		if part:IsA("BasePart") and (seat:GetAttribute("CabEye") or part == head or part:FindFirstAncestorOfClass("Accessory")) then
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
		local view = seat.CFrame * CFrame.new(eye)
			* CFrame.Angles(0,session.yaw,0)*CFrame.Angles(session.pitch,0,0)
		cam.CFrame = view
		cam.Focus = view * CFrame.new(0,0,-30)
	end)
end)
script.Destroying:Connect(exit)
cameraToggle.Parent = player:WaitForChild("PlayerScripts")
player.CharacterRemoving:Connect(exit)

-- Changing to a remote exits cab view without capturing movement keys.
local pg=player:WaitForChild("PlayerGui")
local function checkCab(child)
	if child.Name~="Car" or not child:GetAttribute("RemoteCab") or not child:GetAttribute("EngineerV2") then return end
	if currentSeat then exit() end
end
pg.ChildAdded:Connect(checkCab)
pg.ChildRemoved:Connect(function(child)
	if session and session.gui==child then exit() end
end)
for _,child in pg:GetChildren() do checkCab(child) end
local Audio=require(script.Parent:WaitForChild("EngineerAudio"))
local sample=Audio.player
local bank=script:GetAttribute("No90Audio") or "125639236332936"
local function clip(at,name,first,last,loop,kind)
	local p=sample(at,name,bank,loop,kind)
	p.PlaybackRegion=NumberRange.new(first,last)
	if loop then p.LoopRegion=p.PlaybackRegion end
	return p
end
local function trigger(sound)
	if not sound.IsReady then return end
	sound.TimePosition=sound.PlaybackRegion.Min
	sound:Play()
end
local function remove(seat)
	local e=engines[seat]
	engines[seat]=nil
	if e and e.points then for _,p in e.points do p:Destroy() end end
end

local function mount(e,seat)
	local body = seat.Parent
	local proxy = body and body:FindFirstChild("GOING")
	local link = seat:FindFirstChild("DriverAxle")
	if not proxy or not link or not link.Value then return false end
	e.proxy, e.axle = proxy, link.Value
	e.points = {}
	e.calibrated=seat:GetAttribute("Calibrated")
	e.diesel=e.calibrated and seat:GetAttribute("Diesel")
	e.replica=e.calibrated and seat:GetAttribute("RequiresHelper")
	e.steam=not (e.diesel or e.replica)
	local function at(name, offset)
		local a = Instance.new("Attachment")
		local authored=({EngineerGear="GearPort",CylinderSteamPort="CylinderPort",FireboxDoor="GratePort"})[name]
		a.Position = (e.calibrated and seat:GetAttribute(authored or name.."Port")) or (authored and seat:GetAttribute(authored)) or offset
		a.Name = name
		a.Parent = proxy
		table.insert(e.points, a)
		return a
	end
	local stack = if not e.replica then at("EngineerStack",seat:GetAttribute("StackOffset")) else nil
	local lima = seat:GetAttribute("LimaSerial")==8673
	local function ft(x,y,z) return Vector3.new(x,y-5,z-29)*(6.4*12/56) end
	local gear = at("EngineerGear",if lima then ft(0,2,25) else Vector3.new(0,-3,-9))
	local pump,cylinders
	if e.steam then
		cylinders=at("CylinderSteamPort",if lima then ft(0,2,7.79) else Vector3.new(0,-3,-26.5))
		local grate=at("FireboxDoor",if lima then ft(0,8,49) else Vector3.new(0,2,9))
		pump = at("AirPump", if lima then ft(-1.24,6.65,4.02) else Vector3.new(-5.77,3.82,-5.66))
		e.pump = sample(pump,"SteamAirCompressor",99319115779794,true,"Steam")
		e.idle = sample(grate,"Firebox",123067080560750,true,"Fire")
		e.air = sample(cylinders,"CylinderSteam",if lima then 78654563606722 else 130730262452898,true,"Steam")
	end
	e.rail = sample(gear,"RunningGear",8280825027,true,"Wheels")
	e.squeal = sample(gear,"BrakeShoes",115235942061332,true,"Wheels")
	e.skid = sample(gear,"WheelSlip",3277777247,true,"Wheels")
	e.release = sample(gear,"AirRelease",7918847904,false,"Steam")
	e.pipe = sample(at("BrakePipe",if lima then ft(3.4,9,52) else Vector3.new(3.5,3,10)),"BrakePipeExhaust",130730262452898,true,"Steam")
	e.hissTime,e.hissGain,e.dump = 0,0,false
	e.locoBrake=seat:GetAttribute("Independent") or 0
	if e.steam then
		if lima then
			e.pumpBeats={.08,.59,1.07,1.60,2.06,2.57,3.05,3.56,4.04,4.55,5.02,5.53,6,6.51,6.98,7.49}
			e.recordedPump=sample(pump,"765AirPump",129609959036581,true,"Steam")
		else
			e.recordedPump=clip(pump,"No90Pump",0,3.456,true,"Steam")
		end
		e.startRush = clip(cylinders,"CylinderCockRush",3.706,7.398,false,"Steam")
	end
	local bellPort=at("BellAttack",seat:GetAttribute("BellPort") or (if lima then ft(0,13.847,4.16) else Vector3.new(0,12,-17)))
	e.bell = clip(bellPort,"FirstBellStroke",11.388,12.479,false,"Bell")
	if e.steam then
		e.slow,e.power = {},{}
		for i,start in {9.496,9.969,10.442,10.915} do
			e.slow[i] = clip(stack,"No90Slow"..i,start,start+.223,false,"Stack")
		end
		for i,start in {7.648,8.11,8.572,9.034} do
			e.power[i] = clip(stack,"No90Power"..i,start,start+.212,false,"Stack")
		end
		e.puffs = {}
		for i,id in {80009158006313,83016977291270,86490768657063,80009158006313,86490768657063,83016977291270} do
			e.puffs[i] = sample(stack,"Exhaust"..i,id,false,"Stack")
		end
	end
	local function mist(a)
		local p = Instance.new("ParticleEmitter")
		p.Name = "Steam"
		p.LightInfluence = 1
		p.LightEmission = 0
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
	e.valves,e.jets = {},{}
	if e.diesel then
		e.pickup={}
		local function exhaust(point)
			local jet=mist(point)
			jet.Name="DieselExhaust"
			jet.Lifetime=NumberRange.new(.8,1.65)
			jet.SpreadAngle=Vector2.new(8,8)
			jet.Drag=.85
			jet.WindAffectsDrag=true
			jet.VelocityInheritance=.25
			jet.Acceleration=Vector3.new(0,2,0)
			jet.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.58),NumberSequenceKeypoint.new(.26,2.4),NumberSequenceKeypoint.new(1,6.4)})
			jet.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.45),NumberSequenceKeypoint.new(.24,.74),NumberSequenceKeypoint.new(1,1)})
			-- A short, darker wisp when the rack opens. Keep its color and
			-- lifetime independent of the light, steady exhaust already aloft.
			local pickup=jet:Clone()
			pickup.Name="DieselPickup"
			pickup.Color=ColorSequence.new(Color3.fromRGB(47,47,44),Color3.fromRGB(122,123,121))
			pickup.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.2),NumberSequenceKeypoint.new(.30,2.95),NumberSequenceKeypoint.new(1,6.1)})
			pickup.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.19),NumberSequenceKeypoint.new(.33,.54),NumberSequenceKeypoint.new(1,1)})
			pickup.Lifetime=NumberRange.new(.68,1.28)
			pickup.Speed=NumberRange.new(9,13)
			pickup.Rate=17
			pickup.Parent=point
			table.insert(e.pickup,pickup)
			return jet
		end
		e.smoke=exhaust(stack)
		e.pipes={e.smoke}
		local second=seat:GetAttribute("SecondStack")
		if second then
			local rear=at("SecondStack",second)
			table.insert(e.pipes,exhaust(rear))
			-- GE 44-ton. The two Cat engines need independent playback phases.
			e.prime=sample(stack,"PrimeMover",130358902391681,true,"Stack")
			e.second=sample(rear,"RearPrimeMover",130358902391681,true,"Stack")
		else
			-- EMD 567B idle and loaded recordings crossfade as the governor opens.
			e.prime=sample(stack,"PrimeMover",95892587282993,true,"Stack")
			e.powerRun=sample(stack,"PrimeMoverRun",125016515393259,true,"Stack")
		end
	elseif e.steam then
		for i=1,(seat:GetAttribute("ValveCount") or 2) do
			local x=if i==1 then -.49 else .34
			local port = at("SafetyValve"..i, if lima then ft(if i==1 then -.843 else .843,15.604,37.065) else Vector3.new(x,12.56,-3.75))
			local jet = mist(port)
			local axis=e.calibrated and seat:GetAttribute("SafetyValve"..i.."Axis")
			if axis then
				port.CFrame=CFrame.lookAlong(port.Position,axis,Vector3.zAxis)
				jet.EmissionDirection=Enum.NormalId.Front
			end
			jet.SpreadAngle = Vector2.new(5,5)
			jet.Speed = NumberRange.new(34,44)
			jet.Drag = 1.9
			jet.Rate = 34
			jet.Lifetime = NumberRange.new(.64,1.05)
			jet.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,.34),NumberSequenceKeypoint.new(.25,1.65),NumberSequenceKeypoint.new(1,6.7)})
			jet.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.45,.42),NumberSequenceKeypoint.new(1,1)})
			jet.Acceleration = if e.calibrated then Vector3.new(0,5,0) else Vector3.new(if i == 1 then -3 else 3,5,0)
			if e.calibrated then
				jet.VelocityInheritance=.48
				jet.Rate=if seat:GetAttribute("ValveCount")==4 then 26 else 46
				jet.Speed=NumberRange.new(29,39)
				-- A short continuous core bridges the gaps between world-space
				-- puffs as a moving engine passes underneath the cloud.
				local core=jet:Clone()
				core.Name="ValveJet"
				core.LockedToPart=true
				core.VelocityInheritance=0
				core.Rate=90
				core.Lifetime=NumberRange.new(.17,.23)
				core.Speed=NumberRange.new(12,18)
				core.SpreadAngle=Vector2.new(3,3)
				core.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.31),NumberSequenceKeypoint.new(.5,.78),NumberSequenceKeypoint.new(1,1.6)})
				core.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.17),NumberSequenceKeypoint.new(.48,.55),NumberSequenceKeypoint.new(1,1)})
				core.Parent=port
				e.jets[i]=core
			end
			e.valves[i] = jet
		end
		e.vent = sample(e.valves[1].Parent,"SafetyValveHiss",130730262452898,true,"Valve")
		e.ventCount = 0
		if lima then
			-- Upper rims of the three exhaust pipes in NKP_TurboLines,
			-- measured in GOING space. Each puff remains in world space.
			e.dynamos={}
			for i,point in {Vector3.new(3.89,14.30,18.95),Vector3.new(-3.89,14.30,18.95),Vector3.new(-3.89,14.30,15.47)} do
				local vent=mist(at("DynamoOutlet"..i,point))
				vent.Name="Dynamo exhaust"
				vent.EmissionDirection=Enum.NormalId.Top
				vent.Speed=NumberRange.new(7,11)
				vent.SpreadAngle=Vector2.new(6,6)
				vent.Acceleration=Vector3.new(0,3,0)
				vent.Drag=1.8
				vent.Lifetime=NumberRange.new(.56,.98)
				vent.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.16),NumberSequenceKeypoint.new(.32,.83),NumberSequenceKeypoint.new(1,2.65)})
				vent.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.22),NumberSequenceKeypoint.new(.30,.52),NumberSequenceKeypoint.new(1,1)})
				e.dynamos[i]=vent
			end
			e.dynamoSeed=tonumber((seat:GetAttribute("TrainId") or ""):match("%d+")) or 0
		end
		e.pumpMist = mist(pump)
		e.pumpMist.Speed = NumberRange.new(4,7)
		e.pumpMist.Lifetime = NumberRange.new(.45,.9)
		e.pumpMist.Size = NumberSequence.new(.25,2)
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
		e.heavyExhaust=lima
		if lima then
			e.smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.8),NumberSequenceKeypoint.new(.16,6.7,1.2),NumberSequenceKeypoint.new(.56,13,2),NumberSequenceKeypoint.new(1,19,3)})
			e.smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.11),NumberSequenceKeypoint.new(.18,.31),NumberSequenceKeypoint.new(.68,.71),NumberSequenceKeypoint.new(1,1)})
		end
		-- Give only 765's steady column more buoyancy. The beat emitter keeps
		-- the original trajectory and never emits automatically.
		e.beatSmoke = e.smoke
		if lima then
			e.beatSmoke = e.smoke:Clone()
			e.beatSmoke.Name = "StackBeat"
			e.beatSmoke.Parent = stack
			e.smoke.Acceleration = Vector3.new(.8,4.15,.45)
		end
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
	end
	e.drains, e.sparks = {}, {}
	for _,side in {-1,1} do
		if e.steam then
			local nozzle = mist(at("CylinderDrain",seat:GetAttribute("DrainPort"..side) or (if lima then ft(3.58*side,1.15,7.79) else Vector3.new(4.6*side,-4.6,-26.5))))
			nozzle.EmissionDirection = if side==1 then Enum.NormalId.Right else Enum.NormalId.Left
			nozzle.Lifetime = NumberRange.new(.34,.74)
			nozzle.Size = NumberSequence.new(.48,3.5)
			nozzle.Speed = NumberRange.new(6,11)
			table.insert(e.drains,nozzle)
			if e.calibrated then
				local function aim(jet,sign)
					local port=jet.Parent
					local axis=seat:GetAttribute("DrainAxis"..side)+seat:GetAttribute("NoseAxis")*(.57*sign)
					port.CFrame=CFrame.lookAlong(port.Position,axis)
					jet.EmissionDirection=Enum.NormalId.Front
					jet.Speed=NumberRange.new(10,16)
					jet.Drag=2.3
					jet.Acceleration=Vector3.new(0,9,0)
					jet.Size=NumberSequence.new(.24,3.1)
					jet.Lifetime=NumberRange.new(.24,.61)
					jet.VelocityInheritance=.42
				end
				local back=nozzle:Clone()
				back.Parent=at("RearCylinderDrain",seat:GetAttribute("RearDrainPort"..side))
				table.insert(e.drains,back)
				aim(nozzle,1)
				aim(back,-1)
			elseif lima then
				e.clouds=e.clouds or {}
				local function outlet(jet,z,direction)
					local port=jet.Parent
					port.CFrame=CFrame.lookAlong(ft(3.58*side,1.301,z),Vector3.new(.49*side,-.18,direction))
					jet.EmissionDirection=Enum.NormalId.Front
					jet.VelocityInheritance=0
					jet.Lifetime=NumberRange.new(.15,.26)
					jet.Speed=NumberRange.new(18,28)
					jet.SpreadAngle=Vector2.new(10,12)
					jet.Drag=3.1
					jet.Size=NumberSequence.new(.26,2.4)
					jet.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.06),NumberSequenceKeypoint.new(.48,.19),NumberSequenceKeypoint.new(1,1)})
					local cloud=jet:Clone()
					cloud.Name="Drain plume"
					cloud.Speed=NumberRange.new(9,17)
					cloud.Lifetime=NumberRange.new(.48,.83)
					cloud.Drag=3.5
					cloud.Acceleration=Vector3.new(0,10,0)
					cloud.SpreadAngle=Vector2.new(22,24)
					cloud.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.46),NumberSequenceKeypoint.new(.24,3.3),NumberSequenceKeypoint.new(.58,5.25),NumberSequenceKeypoint.new(1,7.6)})
					cloud.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(.18,.16),NumberSequenceKeypoint.new(.55,.5),NumberSequenceKeypoint.new(1,1)})
					cloud.Parent=port
					table.insert(e.clouds,cloud)
				end
				local back=nozzle:Clone()
				back.Parent=at("RearCylinderDrain",Vector3.zero)
				table.insert(e.drains,back)
				outlet(nozzle,8.15,-1)
				outlet(back,11.01,1)
			end
		end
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
			local shoe=e.calibrated and seat:GetAttribute((if z< -10 then "FrontShoe" else "RearShoe")..side)
			spark.Parent = at("BrakeShoe",if shoe then shoe elseif lima then ft(2.41*side,.45,if z< -10 then 15.4375 else 33.6875) else Vector3.new(3.33*side,-5.9,z))
			table.insert(e.sparks,spark)
		end
	end
	-- Server publishes control state and source positions. The listener owns
	-- attack, sustain and release so neither signal plays through two paths.
	local whistlePort=at("WhistleMouth",seat:GetAttribute("WhistlePort") or Vector3.new(0,12,0))
	e.whistle=sample(whistlePort,"SteamWhistle",seat:GetAttribute("WhistleAsset") or 6436711573,true,"Whistle")
	if not seat:GetAttribute("Diesel") then
		-- One delay for the entire call, including the separate attack and release.
		e.echo=Audio.whistleEcho(whistlePort,whistlePort.ToneWhistle)
		e.echo(workspace.CurrentCamera.CFrame.Position)
	end
	local intro=seat:GetAttribute("WhistleIntro")
	if intro then
		e.intro=sample(whistlePort,"WhistleStart",intro,false,"Whistle")
		e.whistleEnd=sample(whistlePort,"WhistleEnd",seat:GetAttribute("WhistleOutro"),false,"Whistle")
		e.intro.Ended:Connect(function()
			if e.held and e.whistle.Parent then
				e.whistle.TimePosition=0
				e.whistle:Play()
			end
		end)
	elseif not seat:GetAttribute("FleetRig") then
		e.whistle.LoopRegion=NumberRange.new(.72,2.45)
	end
	if seat:GetAttribute("SyncWhistleSteam") then
		local axis=Vector3.new(0,129,290).Unit
		-- Blender stations .551 (sound port) and 2.151 (end of guard), in feet.
		local tip=whistlePort.Position+axis*(1.6*6.4*12/56)
		local nozzle=at("765WhistleTip",tip)
		nozzle.CFrame=CFrame.lookAt(tip,tip+axis)
		local jet=mist(nozzle)
		jet.Name="WhistleSteam"
		jet.EmissionDirection=Enum.NormalId.Front
		jet.SpreadAngle=Vector2.new(5,5)
		jet.Speed=NumberRange.new(34,42)
		jet.VelocityInheritance=1
		jet.Acceleration=Vector3.new(0,6,0)
		jet.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.44),NumberSequenceKeypoint.new(.28,2.15),NumberSequenceKeypoint.new(1,5.4)})
		jet.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(.38,.28),NumberSequenceKeypoint.new(1,1)})
		e.whistleJet=jet
	elseif e.calibrated and e.steam then
		local axis=seat:GetAttribute("WhistleAxis")
		whistlePort.CFrame=CFrame.lookAlong(whistlePort.Position,axis,Vector3.zAxis)
		local jet=mist(whistlePort)
		jet.Name="WhistleSteam"
		jet.EmissionDirection=Enum.NormalId.Front
		jet.SpreadAngle=Vector2.new(11,11)
		jet.Lifetime=NumberRange.new(.26,.47)
		jet.Speed=NumberRange.new(17,24)
		jet.VelocityInheritance=.7
		jet.Drag=2.5
		jet.Acceleration=Vector3.new(0,10,0)
		jet.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.58),NumberSequenceKeypoint.new(.34,1.44),NumberSequenceKeypoint.new(1,3.3)})
		jet.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.28,.36),NumberSequenceKeypoint.new(1,1)})
		e.whistleJet=jet
	end
	e.ring=sample(bellPort,"BellLoop",seat:GetAttribute("BellAsset") or 6391405059,true,"Bell") 
	e.bell90=seat:GetAttribute("PhysicsMode")=="Rail Drive" and seat:GetAttribute("BellAsset")=="rbxassetid://6391405059"
	local strikeId=seat:GetAttribute("BellStrikeAsset")
	if strikeId then
		e.strike=sample(bellPort,"BellRun",strikeId,true,"Bell")
		e.strike.LoopRegion=NumberRange.new(.25,2.78)
	end
	e.sand=sample(gear,"Sanders",130730262452898,true,"Contact")
	e.filters={}
	for _,point in e.points do
		for _,child in point:GetChildren() do
			if child:IsA("AudioEqualizer") then table.insert(e.filters,child) end
		end
	end
	e.cab,e.call,e.duck=0,0,0
	e.phase,e.beat,e.index,e.tick,e.lastBrake,e.sparkTimer = 0,0,0,0,seat:GetAttribute("Brake") or 4,0
	e.loops = {e.idle,e.air,e.rail,e.squeal,e.skid,e.vent,e.pump,e.pipe,e.recordedPump,e.startRush,e.bell,e.ring,e.whistle,e.sand,e.strike,e.prime,e.second,e.powerRun}
	if e.intro then table.insert(e.loops,e.intro) table.insert(e.loops,e.whistleEnd) end
	return true
end

-- 765 mounts front then rear on the fireman's side, then the engineer's.
-- Feed each diagonal pair for two seconds from the replicated opening
-- time. Neither the wheel angle nor the exhaust beats control the drains.
local drainPairs={{1,4},{2,3}}
local function cylinderFlow(e,opened,now,period,distance,steam,effort)
	if not opened or steam<=.08 then return 0 end
	local elapsed=math.max(0,now-opened)
	local phase=elapsed%2
	local rise=math.min(1,phase/.10)
	local tail=math.clamp((phase-1.45)/.55,0,1)
	local flow=steam*(.66+.34*math.sqrt(effort))*(.72+.28*rise)*(1-.8*tail*tail)
	-- Keep feeding the jet, with no backlog after a frame hitch.
	local amount=flow*math.min(period,.13)*(if distance>170 then .54 else 1)
	if e.clouds and distance<340 then
		local pair=drainPairs[1+math.floor(elapsed/2)%2]
		local jets=math.ceil(54*amount)
		local plumes=math.ceil(33*amount)
		for _,i in pair do
			e.drains[i]:Emit(jets)
			e.clouds[i]:Emit(plumes)
		end
	elseif not e.clouds and distance<260 then
		-- No. 90 has one outlet on each side.
		for _,jet in e.drains do jet:Emit(math.ceil(45*amount)) end
	end
	return flow
end

local function dynamoExhaust(e,now,distance,steam)
	-- One 765 outlet at a time. Extend the discharge without keeping
	-- every particle alive for the full duration.
	local time=now+e.dynamoSeed*1.73
	local window=math.floor(time/25)
	local phase=time%25-(.95+.86*math.sin(window*2.17))
	local duration=30*(.42+.35*steam)
	if phase>=0 and phase<duration then
		e.dynamos[1+window%3]:Emit(if phase<.12 and distance<160 then 2 else 1)
	end
end

local function step(e,seat,dt,distance,eye)
	local proxy = e.proxy
	local signed = proxy:GetAttribute("RailSpeed") or proxy.AssemblyLinearVelocity:Dot(proxy.CFrame.LookVector)
	local speed = math.abs(signed)
	local clock = seat:GetAttribute("ExhaustClock")
	local epoch = seat:GetAttribute("BeatOrigin")
	local now=workspace:GetServerTimeNow()
	local effort = (seat:GetAttribute("Effort") or 0)/20
	local line = (seat:GetAttribute("BrakeLine") or 0)/20
	local brake = seat:GetAttribute("Brake") or 0
	local slipping = seat:GetAttribute("Slipping")
	local ratio = math.min(1,speed * (56/12)/6.4 * 3600/5280 / (seat:GetAttribute("LightEngineMPH") or 50))
	local fire = seat:GetAttribute("FireLit")
	local steam=if not e.steam then math.clamp((seat:GetAttribute("AirPSI") or 0)/90,0,1) else math.clamp((seat:GetAttribute("Pressure") or 0)/100,0,1)
	local bearing=(proxy.Position-eye).Magnitude
	local shift=Audio.shift(e,bearing,dt)
	local cab=seat==currentSeat or (currentSeat and currentSeat.Parent==seat.Parent)
	local windows=(if seat:GetAttribute("LeftWindowOpen") then 1 else 0)+(if seat:GetAttribute("RightWindowOpen") then 1 else 0)
	e.cab+=((if cab then 1-.29*windows else 0)-e.cab)*(1-math.exp(-dt*6))
	local whistle=seat:GetAttribute("WhistleActive")==true and distance<2050 and (not e.replica or steam>=40/90)
	local bell=seat:GetAttribute("BellActive")==true and distance<1020
	local opening=seat:GetAttribute("WhistlePull") or 1
	e.call+=((if whistle then opening else 0)-e.call)*(1-math.exp(-dt*(if whistle then 8 else 5)))
	local duck=if whistle then .33 elseif bell then .12 else 0
	e.duck+=(duck-e.duck)*(1-math.exp(-dt*(if duck>e.duck then 10 else 3.5)))
	local bed=1-e.duck
	local outside=1-.20*e.cab
	local callPitch=(seat:GetAttribute("WhistleSpeed") or 1)*(if seat:GetAttribute("Diesel") then 1 else .925+.042*steam+.033*e.call)
	if e.intro then
		-- Keep the release at the last opening, even after the handle springs home.
		if whistle then
			e.opening=if not e.held then opening else (e.opening or 1)+(opening-(e.opening or 1))*(1-math.exp(-dt*12))
		end
		local level=(.55+.41*steam)*outside*(e.opening or 1)^.72
		for _,p in {e.intro,e.whistle,e.whistleEnd} do
			p.Volume=level
			p.PlaybackSpeed=1
		end
		-- Ease the original recording's loud initial transient without stretching it.
		local attack=math.clamp(e.intro.TimePosition/.19,0,1)
		e.intro.Volume=level*(.18+.82*attack*attack*(3-2*attack))
		local active=whistle and e.intro.IsReady and e.whistle.IsReady and e.whistleEnd.IsReady
		local start=seat:GetAttribute("WhistleStart") or e.whistleAt or now
		if active and (not e.held or e.whistleAt~=start) then
			e.held=true
			e.tailLength=nil
			e.whistleAt=start
			e.whistleEnd:Stop()
			e.whistle:Stop()
			local age=now-start
			if age>e.intro.TimeLength then
				e.whistle.TimePosition=(age-e.intro.TimeLength)%math.max(.01,e.whistle.TimeLength)
				e.whistle:Play()
			else
				e.intro.Volume=level*.18
				trigger(e.intro)
			end
		elseif not active and e.held then
			local duration=math.max(0,now-e.whistleAt)
			local fill=math.clamp(duration/2.5,0,1)
			local full=e.whistleEnd.TimeLength
			e.tailLength=math.min(full,.09+.12*duration)
			e.tailLevel=math.min(.18+.82*math.clamp(duration/.19,0,1),.48+.52*math.sqrt(fill))
			e.held=false
			e.whistleAt=nil
			e.intro:Stop()
			e.whistle:Stop()
			if distance<2050 then
				e.whistleEnd.Volume=level*e.tailLevel
				trigger(e.whistleEnd)
			end
		end
		if e.tailLength and e.whistleEnd.IsPlaying then
			local fade=0
			if e.tailLength<e.whistleEnd.TimeLength then
				local progress=e.whistleEnd.TimePosition/math.max(.001,e.tailLength)
				fade=math.clamp((progress-.28)/.72,0,1)
			end
			e.whistleEnd.Volume=level*e.tailLevel*(1-fade*fade*(3-2*fade))
			if fade>=1 then e.whistleEnd:Stop() end
		end
		local jet=e.whistleJet
		if jet then
			local sounding=e.intro.IsPlaying or e.whistle.IsPlaying or (e.whistleEnd.IsPlaying and e.whistleEnd.Volume>.002)
			if sounding and not jet.Enabled then jet:Emit(5) end
			jet.Rate=math.clamp(92*e.call,14,92)
			jet.Enabled=sounding
		end
	else
		local fresh=not e.whistle.IsPlaying
		Audio.loop(e.whistle,if whistle then (.55+.41*steam)*outside else 0,callPitch*shift,dt,.105,.123)
		if e.calibrated and e.whistleJet then
			local jet=e.whistleJet
			local open=whistle and steam>.1 and distance<475
			if open and not jet.Enabled then jet:Emit(4) end
			jet.Rate=math.floor(30+34*steam*e.call)
			jet.Enabled=open
		end
		if not seat:GetAttribute("FleetRig") and fresh and e.whistle.IsPlaying and now-(seat:GetAttribute("WhistleStart") or now)>.8 then
			e.whistle.TimePosition=.72+(now-seat:GetAttribute("WhistleStart"))%1.73
		end
	end
	local bellTime=seat:GetAttribute("BellStart") or 0
	if e.bell90 and bell and e.pullStart~=bellTime then
		-- Start from rest even if the previous ring is still fading out.
		e.pullStart=bellTime
		e.firstStrike=now+.46 -- No. 90's first pull in RailMotion90
		e.ring:Stop()
		e.ring.Volume=0
		e.bell:Stop()
	end
	if e.strike and e.strike.IsReady then
		if e.ring.IsPlaying then e.ring:Stop() end
		local freshBell=not e.strike.IsPlaying
		Audio.loop(e.strike,if bell then .68*outside*(1-.24*e.call) else 0,1,dt,.012,.09)
		if freshBell and e.strike.IsPlaying then
			local age=now-(seat:GetAttribute("BellStart") or now)
			e.strike.TimePosition=if age>.25 then .25+(age-.25)%2.53 else 0
		end
	else
		local sound=bell and (not e.bell90 or now>=e.firstStrike)
		Audio.loop(e.ring,if sound then .52*outside*(1-.24*e.call) else 0,(seat:GetAttribute("BellSpeed") or 1)*shift,
			dt,if e.bell90 then .012 else .12,if e.bell90 then .045 else .18)
	end
	-- Two double-acting cylinders give four exhaust beats per driver revolution.
	if e.steam and distance<1525 and fire and steam > .15 and effort > .01 and clock and epoch and clock.Z>0 then
		local age=math.clamp(now-epoch-clock.X,0,.75)
		local current=math.floor(clock.Y+age*clock.Z)
		if not e.lastBeat or current>e.lastBeat then
			e.lastBeat=current
			e.index = current%#e.puffs+1
			e.beat = current%4+1
			-- Blend the two recorded banks across the crossover. Faster beats
			-- overlap, so budget per-stroke energy instead of piling up gain.
			local blend=math.clamp((clock.Z-3.35)/2,0,1)
			local cutoff=math.clamp((seat:GetAttribute("CutoffPct") or 75)/75,0,1)
			local level=(.095+.93*effort^.68)*(.82+.18*cutoff)*bed*outside
				*(if e.beat==1 then 1.055 else .98)/math.sqrt(math.max(1,clock.Z*.205))
			local pitch=(.915+.105*effort+.085*ratio+.009*(e.beat-2))*shift
			local slow,fast=e.slow[e.beat],e.power[e.beat]
			if slow.IsReady and fast.IsReady then
				if blend<1 then slow.Volume,slow.PlaybackSpeed=level*math.sqrt(1-blend),pitch trigger(slow) end
				if blend>0 then fast.Volume,fast.PlaybackSpeed=level*math.sqrt(blend),pitch trigger(fast) end
			else
				local snd=e.puffs[e.index]
				snd.Volume,snd.PlaybackSpeed=level,pitch
				trigger(snd)
			end
			if distance < 720 and effort > .025 then
				e.beatSmoke:Emit(if distance < 310 then (if e.heavyExhaust then 3+math.round(3*effort) else 2+math.round(2*effort)) else 1)
				if distance < 400 then e.vapor:Emit(if slipping then 6 elseif e.heavyExhaust then 3 else 2) end
			end
		end
	else e.lastBeat = nil end
	e.tick += dt
	if e.tick < .08 then return end
	local period = e.tick
	e.tick = 0
	if not e.lastEye or (eye-e.lastEye).Magnitude>.65 or (proxy.Position-e.lastSource).Magnitude>.65 or math.abs(e.cab-e.lastCab)>.01 then
		e.lastEye,e.lastSource,e.lastCab=eye,proxy.Position,e.cab
		if e.echo then e.echo(eye) end
		-- Rail Drive filters the entire exterior at the listener, including
		-- nearby trains. Keep the source-side cab EQ only on legacy rigs.
		local sourceCab=if proxy:GetAttribute("RailSpeed")~=nil then 0 else e.cab
		for _,eq in e.filters do
			if eq.Parent then Audio.tone(eq,(eq.Parent.WorldPosition-eye).Magnitude,sourceCab) end
		end
	end
	local function mix(sound,goal,pitch)
		Audio.loop(sound,goal*bed,pitch*shift,period)
	end
	-- Preserve the transient on a newly delivered bell strike even with replication delay.
	if not bell or (e.strike and e.strike.IsReady) then e.bellTime=nil
	elseif not seat:GetAttribute("FleetRig") and e.bellTime~=bellTime and now-bellTime<.85 and e.bell and e.bell.IsReady
		and (not e.bell90 or now>=e.firstStrike-.15/shift) then
		-- No. 90's extra first-stroke recording has 150 ms of lead-in.
		e.bellTime=bellTime
		e.bell.Volume,e.bell.PlaybackSpeed=.55*outside*bed,shift
		trigger(e.bell)
		if e.bell90 then e.bell.TimePosition+=math.clamp(.15+(now-e.firstStrike)*shift,0,.15) end
	end
	local rolling = math.clamp(speed/12,0,1)
	local open,flow=false,0
	if e.steam then
		local rush=seat:GetAttribute("RushAt")
		if rush and rush~=e.rush and now-rush<3.65 and distance<450 and e.startRush and e.startRush.IsReady then
			e.rush=rush
			e.startRush.Volume,e.startRush.PlaybackSpeed=.56*outside*bed,shift
			trigger(e.startRush)
			if now-rush>.3 then e.startRush.TimePosition=e.startRush.PlaybackRegion.Min+now-rush end
		end
		local count = seat:GetAttribute("SafetyValves") or 0
		if e.calibrated then count=math.min(#e.valves,if #e.valves==4 then count*2 else count) end
		if count > e.ventCount then
			e.surge = 1
			for i=e.ventCount+1,count do
				if distance < 425 then e.valves[i]:Emit(7) end
			end
		end
		for i,jet in e.valves do
			local visible = i <= count and distance < 675
			if jet.Enabled ~= visible then jet.Enabled = visible end
			local core=e.jets[i]
			if core then
				local close=visible and distance<275
				if core.Enabled~=close then core.Enabled=close end
			end
		end
		e.ventCount = count
		e.surge = (e.surge or 0)*math.exp(-period*4)
		local hiss = if count > 0 and distance < 730 then (.31+.17*count+.35*e.surge)*outside else 0
		mix(e.vent, hiss, 1.18+.08*count+.2*e.surge)
		local pumping = not seat:GetAttribute("Diesel") and seat:GetAttribute("Compressor") and distance < 490
		local pitch = if e.pumpBeats then 1 else (seat:GetAttribute("PumpPitch") or .95)
		local phase=math.max(0,now-(seat:GetAttribute("PumpStart") or now))*pitch
		local useRecording = e.recordedPump and e.recordedPump.IsReady
		mix(e.pump, if pumping and not useRecording then (.48-.12*rolling)*(.78+.22*steam)*outside else 0,pitch)
		if useRecording then
			local starting = pumping and not e.recordedPump.IsPlaying
			mix(e.recordedPump,if pumping then (.48-.12*rolling)*(.78+.22*steam)*outside else 0,pitch)
			if starting then e.recordedPump.TimePosition=phase%(if e.pumpBeats then 7.88 else 3.456) end
		end
		local stroke=math.floor(phase/.432)
		if e.pumpBeats and useRecording then
			local pos=e.recordedPump.TimePosition
			stroke=#e.pumpBeats
			for index,beat in e.pumpBeats do
				if beat>pos then break end
				stroke=index
			end
			if not e.pumpStroke and pos<.08 and pumping then e.pumpStroke=stroke end
		end
		if e.dynamos and distance<385 and seat:GetAttribute("Ready") and steam>.35 then
			dynamoExhaust(e,now,distance,steam)
		end
		if pumping and distance < 245 and stroke~=e.pumpStroke then e.pumpMist:Emit(2) end
		e.pumpStroke=if pumping then stroke else nil
		open=seat:GetAttribute("Drain")
		if open then
			e.opened=seat:GetAttribute("DrainOpenedAt") or e.opened or now
		else
			e.opened=nil
		end
		flow=cylinderFlow(e,e.opened,now,period,distance,steam,effort)
	end
	local heat=(seat:GetAttribute("Heat") or 0)/100
	local shoe=math.max(line,(seat:GetAttribute("CylinderPSI") or 0)/65)
	local sliding=seat:GetAttribute("Sliding")
	local clatter=rolling*(.10+.32*math.sqrt(ratio))*(1-.27*effort)
	local squeal=shoe*math.clamp((speed-.65)/5,0,1)*(.65-.27*ratio)
	if e.idle then mix(e.idle,if fire and distance<270 then (.085+.14*heat)*(1-.4*effort) else 0,.91+.12*heat) end
	mix(e.rail,if distance<630 then clatter else 0,.58+.91*math.sqrt(ratio))
	local ventLevel=if open then (.18*steam+.59*flow)*outside else .034*steam+.075*effort
	if e.air then mix(e.air,if seat:GetAttribute("Diesel") or distance>500 then 0 else ventLevel,.87+.19*effort+.08*flow) end
	mix(e.sand,if distance<330 and seat:GetAttribute("Sanding") then .13+.07*rolling else 0,1.47)
	mix(e.squeal,if distance<630 and not sliding then squeal else 0,.82+.21*ratio+.055*shoe)
	mix(e.skid,if distance>630 then 0 elseif sliding then .68 elseif slipping then .49 else 0,if sliding then .78 else 1.08+.18*effort)
	local dump = seat:GetAttribute("Emergency") == true
	local locoBrake=seat:GetAttribute("Independent") or 0
	if locoBrake>e.locoBrake then e.hissTime,e.hissGain=.26+.045*(locoBrake-e.locoBrake),.36 end
	if brake > e.lastBrake or (dump and not e.dump) then
		local steps = math.max(1,brake-e.lastBrake)
		local age = math.max(0,now-(seat:GetAttribute("BrakeAt") or now))
		e.hissGain = if dump then .81 else .32+.10*steps
		e.hissTime = if dump then 2.9 else math.max(0,math.min(1.8,e.hissTime+.22+.26*steps)-math.min(.15,age))
	end
	e.dump = dump
	local exhausting = e.hissTime > 0 and distance < 495
	mix(e.pipe, if exhausting then e.hissGain*math.min(1,e.hissTime*4) else 0,if dump then .79 else 1.04)
	e.hissTime = math.max(0,e.hissTime-period)
	if (brake<e.lastBrake or locoBrake<e.locoBrake) and distance<490 then
		e.release.Volume=bed*(.16+.10*math.max(e.lastBrake-brake,(e.locoBrake-locoBrake)/2))
		e.release.PlaybackSpeed=shift
		trigger(e.release)
	end
	e.lastBrake,e.locoBrake=brake,locoBrake
	if e.diesel then
		local running=seat:GetAttribute("EngineRunning")==true
		local band=math.clamp(math.round(effort*8),0,8)
		local rpm=seat:GetAttribute("EngineRPM") or 0
		local gain=if running and distance<1200 then outside*(.48+.52*effort) else 0
		if e.second then
			local rate=math.clamp((rpm-400)/600,0,1)
			local pitch=1+.86*rate
			local was=e.second.IsPlaying
			mix(e.prime,.51*gain,pitch)
			mix(e.second,.51*gain,pitch*.994)
			if not was and e.second.IsPlaying then e.second.TimePosition=e.second.TimeLength*.418 end
		else
			local rate=math.clamp((rpm-275)/525,0,1)
			local run=if e.powerRun.IsReady then math.clamp(1.25*rate-.045,0,1) else 0
			mix(e.prime,.32*gain*math.sqrt(1-run),1+.82*rate)
			mix(e.powerRun,.34*gain*math.sqrt(run),.64+.36*rate)
		end
		-- Notches can change in one packet. Effort rises gradually and
		-- its individual steps seldom cross two bands in one sample.
		local notch=seat:GetAttribute("Regulator") or 0
		local rise=notch-(e.notch or notch)
		local rpmGoal=if e.second then 550+450*(notch-1)/7 else 275+525*(notch-1)/7
		if not running or rise<0 or rpm>=rpmGoal-20 then
			e.pulseUntil=0
		elseif rise>=2 or (rise==1 and notch>=2 and rpmGoal-rpm>=115) then
			e.pulseUntil=now+.23+.086*rise
		end
		local pickingUp=running and distance<370 and now<(e.pulseUntil or 0)
		for i,jet in e.pipes do
			if band~=e.band then
				local tint=Color3.fromRGB(174,181,185):Lerp(Color3.fromRGB(66,66,63),band/8)
				jet.Color=ColorSequence.new(tint,Color3.fromRGB(184,186,186))
				jet.Speed=NumberRange.new(3+band*.8,6+band*1.1)
				jet.Rate=(1.2+band*1.8)/math.sqrt(#e.pipes)
			end
			if running and distance<370 and e.running==false then jet:Emit(3) end
			local pickup=e.pickup[i]
			if pickingUp and not pickup.Enabled then pickup:Emit(3) end
			pickup.Enabled=pickingUp
			jet.Enabled=running and distance<650
		end
		e.running,e.band,e.notch=running,band,notch
	elseif e.steam then
		local grate = (seat:GetAttribute("Firebed") or 0)/100
		local rich = math.max(0,grate-.67) + math.max(0,(seat:GetAttribute("Stoker") or 0)/100-heat)*.32
		local band = math.clamp(math.round(effort*5+heat*2+rich*5),0,8)
		if e.band ~= band then
			e.band = band
			local tint = Color3.fromRGB(211,215,210):Lerp(Color3.fromRGB(83,82,79),band/8)
			e.smoke.Color = ColorSequence.new(tint, Color3.fromRGB(214,212,207))
			e.smoke.Speed = NumberRange.new(4+band*1.6,8+band*2.2)
			if e.heavyExhaust then
				e.beatSmoke.Color = e.smoke.Color
				e.beatSmoke.Speed = e.smoke.Speed
			end
			e.smoke.Rate = if e.heavyExhaust then 7+band*.85 else 4+band*.5
		end
		e.smoke.Enabled = fire == true and heat > .01 and distance < 720
	end
	e.sparkTimer -= period
	if distance<220 and (sliding or (line>=.75 and (not e.calibrated or dump))) and speed>14 and e.sparkTimer<=0 then
		e.sparkTimer=.21
		for _,p in e.sparks do
			p.EmissionDirection = if (if e.calibrated then signed*(seat:GetAttribute("NoseAxis") or -Vector3.zAxis).Z<0 else signed>0) then Enum.NormalId.Back else Enum.NormalId.Front
			p:Emit(2)
		end
	end
end

-- Coupling impacts and manual cylinder blowdowns have a bounded voice
-- per tagged source. Ignore old events during stream-in.
local spots={}
local function off(s)
	local spot=spots[s]
	if not spot then return end
	spots[s]=nil
	spot.link:Disconnect()
	if spot.point then spot.point:Destroy() end
end
local function watch(s)
	if not s:IsDescendantOf(workspace) or spots[s] then return end
	local spot={}
	spots[s]=spot
	local function play()
		local at=s:GetAttribute("SpotAt")
		local camera=workspace.CurrentCamera
		if not at or not camera or workspace:GetServerTimeNow()-at>.6 then return end
		local distance=(camera.CFrame.Position-s.Parent.Position).Magnitude
		if distance>420 then return end
		if not spot.point then
			spot.point=Instance.new("Attachment")
			spot.point.Name="EngineerSpot"
			spot.point.Parent=s.Parent
			spot.player=sample(spot.point,s:GetAttribute("SpotKind"),s.SoundId,false,"Steam")
		end
		Audio.tone(spot.point.ToneSteam,distance,0)
		spot.player.Volume=s:GetAttribute("SpotGain") or .3
		spot.player.PlaybackSpeed=s.PlaybackSpeed
		spot.player.TimePosition=0
		spot.player:Play()
	end
	spot.link=s:GetAttributeChangedSignal("SpotAt"):Connect(play)
	play()
end
tags:GetInstanceAddedSignal("EngineerSpot"):Connect(watch)
tags:GetInstanceRemovedSignal("EngineerSpot"):Connect(off)
for _,s in tags:GetTagged("EngineerSpot") do watch(s) end

-- Legacy Sound cannot feed a Wire. Follow its actual playback only on
-- the wet path, including the original volume ramp and loop points.
local legacyWhistles={}
local function trackWhistle(sound)
	if legacyWhistles[sound] or not sound:IsDescendantOf(workspace) then return end
	local point=Instance.new("Attachment")
	point.Name="LegacyWhistleMouth"
	point.Parent=sound.Parent
	local voice=Instance.new("AudioPlayer")
	voice.Asset=sound.SoundId
	voice.Looping=sound.Looped
	if sound.PlaybackRegionsEnabled then
		voice.PlaybackRegion=sound.PlaybackRegion
		voice.LoopRegion=sound.LoopRegion
	end
	voice.Parent=point
	legacyWhistles[sound]={point=point,voice=voice,echo=Audio.whistleEcho(point,voice,sound)}
end
tags:GetInstanceAddedSignal("LegacyWhistle"):Connect(trackWhistle)
tags:GetInstanceRemovedSignal("LegacyWhistle"):Connect(function(sound)
	local state=legacyWhistles[sound]
	if state then state.point:Destroy() legacyWhistles[sound]=nil end
end)
for _,sound in tags:GetTagged("LegacyWhistle") do trackWhistle(sound) end
local function updateWhistles(eye)
	for sound,state in legacyWhistles do
		local voice=state.voice
		if sound.IsPlaying and voice.IsReady and (state.point.WorldPosition-eye).Magnitude<2050 then
			voice.Volume=math.clamp(sound.Volume/math.max(.1,sound:GetAttribute("WhistleFullVolume") or 1),0,1)
			voice.PlaybackSpeed=sound.PlaybackSpeed
			if not voice.IsPlaying or math.abs(voice.TimePosition-sound.TimePosition)>.12 then
				voice.TimePosition=sound.TimePosition
			end
			if not voice.IsPlaying then voice:Play() end
			state.untilTime=os.clock()+4.5
		elseif voice.IsPlaying then
			voice:Stop()
		end
		if state.untilTime then
			if os.clock()<state.untilTime then state.echo(eye) else state.untilTime=nil end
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
	updateWhistles(camera.CFrame.Position)
	for seat,e in engines do
		local distance = (seat.Position-camera.CFrame.Position).Magnitude
		if e.proxy and (not e.proxy.Parent or not e.axle.Parent) then
			remove(seat)
			add(seat)
		elseif distance > 2100 then
			if e.proxy and not e.sleep then
				e.sleep = true
				if e.echo then e.echo(camera.CFrame.Position) end
				e.lastEye,e.interval=nil,0
				e.lastBeat,e.hissTime,e.range,e.call,e.duck = nil,0,nil,0,0
				if e.smoke then e.smoke.Enabled = false end
				if e.pipes then
					for i,jet in e.pipes do jet.Enabled=false e.pickup[i].Enabled=false end
					e.pulseUntil,e.notch=0,nil
				end
				for _,jet in e.valves do jet.Enabled = false end
				for _,jet in e.jets do jet.Enabled=false end
				for _,sound in e.loops do sound:Stop() end
				e.held=false e.whistleAt=nil if e.whistleJet then e.whistleJet.Enabled=false end
			end
		elseif e.proxy or mount(e,seat) then
			if e.sleep then
				e.lastBrake = seat:GetAttribute("Brake") or 4
				e.locoBrake=seat:GetAttribute("Independent") or 0
				e.dump = seat:GetAttribute("Emergency")==true
			end
			e.sleep = false
			-- Keep exhaust onset resolution near the camera. Idle engines and
			-- distant whistles do not need a full simulation on every frame.
			e.interval=(e.interval or 0)+dt
			local idle=not seat:GetAttribute("FireLit") and not seat:GetAttribute("BellActive") and not seat:GetAttribute("WhistleActive") and math.abs(e.proxy:GetAttribute("RailSpeed") or e.proxy.AssemblyLinearVelocity.Magnitude)<.3
			local period=if idle or distance>1525 then .08 elseif distance>680 then .032 else 0
			if e.interval>=period then
				step(e,seat,math.min(e.interval,.12),distance,camera.CFrame.Position)
				e.interval=0
			end
		end
	end
end)
