-- Shared bindings for factory stock. The named seats, limits and hinge axes are authored on each model.
local Players = game:GetService("Players")
local Engineer = require(script.Parent:WaitForChild("StockEngineer"))
local Retirement = require(script.Parent:WaitForChild("StockRetirement"))
local Controls = {}
local remoteCabs, byId, physical = {}, {}, {}
local nextId = 0
local tuningKeys = {"PowerMultiplier","SpeedMultiplier","BrakeMultiplier","RailAdhesion",
	"LightEngineMPH","TractiveEffort","WorkingPSI","Horsepower"}
local tuningDefaults = {}

-- Snapshot the actual spawn after fleet conversion. A missing key is an
-- intentional default too (for example, Horsepower on a steam engine).
local function rememberTuning(model,id)
	local defaults={}
	tuningDefaults[id]=defaults
	for _,key in tuningKeys do
		local original=model:GetAttribute(key)
		if original~=nil then
			defaults[key]=original
			-- Keep individual SetAttribute(key,nil) resets consistent with a full reset.
			model:GetAttributeChangedSignal(key):Connect(function()
				if model:GetAttribute(key)==nil then model:SetAttribute(key,original) end
			end)
		end
	end
end

function Controls.resetTuning(id)
	local model=assert(byId[id],"No locomotive registered with that TrainId")
	local defaults=tuningDefaults[id]
	for _,key in tuningKeys do
		model:SetAttribute(key,defaults[key])
	end
	return model
end

function Controls.directory()
	local rows = {}
	for id, model in byId do
		if model.Parent == workspace then
			table.insert(rows, {id=id, name=model:GetAttribute("TrainDisplayName") or model.Name})
		end
	end
	table.sort(rows, function(a,b) return a.id<b.id end)
	return rows
end

function Controls.resolve(id)
	return byId[id]
end
function Controls.selectRemote(model, player, tool, released)
	local claim = remoteCabs[model]
	if not claim then return nil,"No driver controls" end
	return claim(player,tool,released)
end

-- Preserve the held part of the recording across rapid re-presses.
local function envelope(sound, start, full, attack, release, pitch)
	local volumeRamp, current
	local speed = sound.PlaybackSpeed
	return function(on)
		if not sound.Parent or sound.SoundId == "" then return end
		if volumeRamp then volumeRamp:Cancel() end
		if on and not sound.IsPlaying then
			sound.Volume = start
			sound.PlaybackSpeed = speed * (1-pitch)
			sound:Play()
		end
		local tween = game:GetService("TweenService"):Create(sound,
			TweenInfo.new(if on then attack else release, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{Volume = if on then full else 0, PlaybackSpeed = if on then speed else speed*(1-pitch)})
		current = on
		volumeRamp = tween
		if not on then
			tween.Completed:Once(function(status)
				if status == Enum.PlaybackState.Completed and volumeRamp == tween and not current and sound.Parent then
					sound:Stop()
					sound.PlaybackSpeed = speed
				end
			end)
		end
		tween:Play()
	end
end

local function bindMotor(config, variant)
	local seat = config.DriverSeat.Value
	if not seat then return end
	local motors = {}
	for _, hinge in config.Parent:GetDescendants() do
		if not hinge:IsA("HingeConstraint") or not hinge.Name:find("VS2Motor", 1, true) then continue end
		local a, b = hinge.Attachment0, hinge.Attachment1
		if not a or not b then continue end
		local props = variant == 215 and hinge:FindFirstChild("MotorProperties")
		local direction = if props then props.Value.X else math.sign(-a.Axis.X)
		local radius = if props then props.Value.Z else math.max(0.05, b.Parent.Size.Z * 0.5)
		local offset = if props then props.Value.Y else a.Position.X
		table.insert(motors, {joint = hinge, direction = direction, offset = offset, radius = if radius == 0 then 1 else radius})
	end
	if #motors == 0 then return end
	local acceleration = config:FindFirstChild("Acceleration")
	local function update()
		local speed = seat.ThrottleFloat * seat.MaxSpeed
		local turn = -seat.SteerFloat * seat.TurnSpeed
		for _, m in motors do
			local hinge = m.joint
			if not hinge.Parent then continue end
			hinge.MotorMaxTorque = seat.Torque
			if variant == 100 then
				hinge.MotorMaxAcceleration = seat.TurnSpeed
			elseif variant == 215 then
				hinge.MotorMaxAcceleration = if acceleration and acceleration.Value ~= 0
					then acceleration.Value / m.radius else math.huge
			end
			local angular = if speed < 0 then speed - turn*m.offset else speed + turn*m.offset
			hinge.AngularVelocity = angular * m.direction / m.radius
		end
	end
	for _, prop in {"ThrottleFloat", "SteerFloat", "MaxSpeed", "Torque", "TurnSpeed"} do
		seat:GetPropertyChangedSignal(prop):Connect(update)
	end
	if acceleration then acceleration:GetPropertyChangedSignal("Value"):Connect(update) end
	update()
end

-- Optional, independently sliding cab windows. The server owns the travel
-- limits and checks proximity for both physical clicks and cab shortcuts.
local function bindWindows(model, seat)
	local tweenService = game:GetService("TweenService")
	local toggles = {}
	for _, side in {"Left", "Right"} do
		local joint = model.AHandle[side.."Sash"]
		local handle = joint.Part1
		local detector = handle.ClickDetector
		local closed = joint.C0
		local opened = closed * CFrame.new(joint:GetAttribute("Travel"),0,0)
		local busy = false
		local function toggle(player)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local human = char and char:FindFirstChildOfClass("Humanoid")
			local rank = player:GetAttribute("RailroadRank")
			if busy or not root or not human or human.Health<=0 or model.Parent~=workspace then return end
			if typeof(rank)~="number" or rank<(seat:GetAttribute("MinimumEngineerRank") or 0) then return end
			if (root.Position-handle.Position).Magnitude>detector.MaxActivationDistance then return end
			busy = true
			local key = side.."WindowOpen"
			local opening = not seat:GetAttribute(key)
			local tween = tweenService:Create(joint,TweenInfo.new(.58,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
				{C0=if opening then opened else closed})
			tween.Completed:Once(function() busy = false end)
			seat:SetAttribute(key,opening)
			tween:Play()
		end
		detector.MouseClick:Connect(toggle)
		toggles[side.."Window"] = toggle
	end
	return toggles
end

-- The covers and the free surface travel with the tender on a curve.
-- Store both endpoints in weld space. Do not tween world-space coordinates.
local function bindFillers(model,seat)
	local tender=model.Tender
	local tweens=game:GetService("TweenService")
	local travel=TweenInfo.new(.74,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
	for index=1,3 do
		local lid=tender["NKP_Hatch"..index]
		local click=lid.ClickDetector
		local busy=false
		click.MouseClick:Connect(function(who)
			if busy or model.Parent~=workspace then return end
			local char=who.Character
			local root=char and char:FindFirstChild("HumanoidRootPart")
			local human=char and char:FindFirstChildOfClass("Humanoid")
			local rank=who:GetAttribute("RailroadRank")
			if not root or not human or human.Health<=0 then return end
			if typeof(rank)~="number" or rank<(seat:GetAttribute("MinimumEngineerRank") or 0) then return end
			if (root.Position-lid.Position).Magnitude>click.MaxActivationDistance then return end
			local joint=lid:FindFirstChild("FillerHinge")
			if not joint then return end
			local open=not lid:GetAttribute("Open")
			local rest=joint:GetAttribute("Rest")
			local target=if open then rest*CFrame.Angles(math.rad(-103),0,0) else rest
			local tween=tweens:Create(joint,travel,{C0=target})
			busy=true
			lid:SetAttribute("Open",open)
			tween.Completed:Once(function() busy=false end)
			tween:Play()
		end)
	end
	local surface=tender.NKP_TankWater
	local function level()
		local joint=surface:FindFirstChild("WaterLevel")
		if not joint then return end
		local fraction=math.clamp((seat:GetAttribute("TenderWater") or 100)/100,0,1)
		joint.C0=joint:GetAttribute("Rest")*CFrame.new(0,(fraction-1)*9.48,0)
	end
	surface.ChildAdded:Connect(function(child)
		if child.Name=="WaterLevel" then level() end
	end)
	seat:GetAttributeChangedSignal("TenderWater"):Connect(level)
	level()
end

-- The four small reflector cups are part of NKP_Optics along with the headlight.
-- Light the pair of faces on each housing without tinting the shared glass.
local function bindMarkers765(model,seat)
	if not model:GetAttribute("RailDrive") or model:GetAttribute("StockId")~="stock-765" then return end
	local optics=model:FindFirstChild("NKP_Optics")
	if not optics then return end
	local colors={
		Red=Color3.fromRGB(255,34,20),
		Green=Color3.fromRGB(25,247,91),
		White=Color3.fromRGB(255,244,211),
	}
	local advance={Off="Red",Red="Green",Green="White",White="Off"}
	local function mount(parent,name,cf,size,clickable)
		local part=Instance.new("Part")
		part.Name,part.Size,part.CFrame=name,size,optics.CFrame*cf
		part.Transparency=1
		part.Massless,part.CastShadow=true,false
		part.CanCollide,part.CanTouch=false,false
		part.CanQuery=clickable
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1=optics,part
		weld.Parent=part
		part.Parent=parent
		return part
	end
	for _,side in {-1,1} do
		local name=if side<0 then "FiremanMarker" else "EngineerMarker"
		local housing=mount(model,name,CFrame.new(-1.343,2.172,4.285*side),Vector3.new(1.36,1.06,1.43),true)
		local faces={}
		local function lens(label,cf,radius)
			-- The reflector lip has radius .82r. Leave the metal rim exposed.
			local pane=mount(housing,label,cf*CFrame.new(radius*.023,0,0),Vector3.new(.009,radius*1.60,radius*1.60),false)
			local bulb=mount(housing,label.."Core",cf*CFrame.new(radius*.061,0,0),Vector3.new(.012,radius*.75,radius*.75),false)
			pane.Shape,bulb.Shape=Enum.PartType.Cylinder,Enum.PartType.Cylinder
			pane.Material,bulb.Material=Enum.Material.Neon,Enum.Material.Neon
			local beam=Instance.new("SpotLight")
			beam.Face=Enum.NormalId.Right
			beam.Angle,beam.Range,beam.Brightness=104,7,.82
			beam.Enabled=false
			beam.Parent=bulb
			table.insert(faces,{pane=pane,bulb=bulb,beam=beam})
		end
		lens("Front",CFrame.new(-.82889,2.17203,4.1623*side),.306)
		lens("Side",CFrame.new(-1.40189,2.17203,4.838*side)*CFrame.Angles(0,-side*math.pi/2,0),.282)
		local function display(state)
			local color=colors[state]
			for _,face in faces do
				if color then
					face.pane.Color=color
					face.bulb.Color=color:Lerp(Color3.new(1,1,1),.23)
					face.beam.Color=color
				end
				face.pane.Transparency=if color then .17 else 1
				face.bulb.Transparency=if color then .04 else 1
				face.beam.Enabled=color~=nil
			end
			seat:SetAttribute(name,state)
		end
		display("Off")
		local detector=Instance.new("ClickDetector")
		detector.MaxActivationDistance=32
		detector.Parent=housing
		local last=-1
		detector.MouseClick:Connect(function(who)
			local now=os.clock()
			if now-last<.18 or model.Parent~=workspace then return end
			local rank=who:GetAttribute("RailroadRank")
			if typeof(rank)~="number" or rank<(seat:GetAttribute("MinimumEngineerRank") or 0) then return end
			local char=who.Character
			local root=char and char:FindFirstChild("HumanoidRootPart")
			local human=char and char:FindFirstChildOfClass("Humanoid")
			if not root or not human or human.Health<=0 then return end
			if (root.Position-housing.Position).Magnitude>detector.MaxActivationDistance then return end
			last=now
			display(advance[seat:GetAttribute(name)] or "Off")
		end)
	end
end

-- 765 has independent electrical switches. The firedoor is also reachable
-- from the footplate without occupying either seat.
local function bind765(model,seat)
	if model:GetAttribute("NKP765Graphite") then
		bindFillers(model,seat)
		bindMarkers765(model,seat)
	end
	local handle=model.FireLever.FiredoorHandle
	local detector=handle.ClickDetector
	local last={}
	local function toggle(name)
		local now=os.clock()
		if now-(last[name] or -1)<(if name=="FiredoorOpen" then .32 else .12) then return end
		last[name]=now
		local on=not seat:GetAttribute(name)
		if name=="MarsLight" and on then seat:SetAttribute("MarsStart",workspace:GetServerTimeNow()) end
		seat:SetAttribute(name,on)
	end
	local function click(who)
		local char=who.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local human=char and char:FindFirstChildOfClass("Humanoid")
		local rank=who:GetAttribute("RailroadRank")
		if not root or not human or human.Health<=0 or model.Parent~=workspace then return end
		if typeof(rank)~="number" or rank<(seat:GetAttribute("MinimumEngineerRank") or 0) then return end
		if (root.Position-handle.Position).Magnitude<=detector.MaxActivationDistance then toggle("FiredoorOpen") end
	end
	detector.MouseClick:Connect(click)
	return function(name,fireman)
		if name=="FiredoorOpen" or name=="CabLight" or (not fireman and (name=="Headlight" or name=="MarsLight")) then
			toggle(name)
		end
	end
end

-- All inputs are intents. Never replay a client's copy of the other levers.
local sessions = {}
local function bindCab(seat, signals, model)
	if model:GetAttribute("FleetRig") then
		-- One spatial voice per signal, including seats with duplicated legacy horn layers.
		signals.whistle=function(down)
			if down then seat:SetAttribute("WhistleStart",workspace:GetServerTimeNow()) end
			-- Calibrated steam jets are mounted once by EngineerEffects.
			if seat:GetAttribute("Calibrated") then return end
			for _,p in seat.Parent:GetChildren() do
				if p.Name=="Whistle Emitter" then
					for _,v in p:GetChildren() do if v:IsA("ParticleEmitter") then v.Enabled=down end end
				end
			end
		end
		signals.bell=function(value)
			if value==nil then value=not seat:GetAttribute("BellActive") end
			if value then seat:SetAttribute("BellStart",workspace:GetServerTimeNow()) end
			return value
		end
	end
	local car = seat:FindFirstChild("Car")
	local proxy = seat.Parent:FindFirstChild("GOING",true)
	if not car or not proxy then return end
	local whistle = signals.whistle or signals.horn
	local bell = signals.switch or signals.bell
	seat:SetAttribute("StockKeyH", if model:GetAttribute("RailCalibration") and seat:GetAttribute("Diesel") then "Horn" elseif signals.whistle then "Whistle" elseif signals.horn then "Horn" else nil)
	seat:SetAttribute("StockKeyB", if signals.switch then "Switch" elseif signals.bell then "Bell" else nil)
	local drive,startup
	if model:GetAttribute("EngineerV2") then drive,startup=Engineer.bind(model,seat,proxy) end
	local windows = if seat:GetAttribute("SlidingCabWindows") then bindWindows(model,seat) else nil
	local switch765 = if model:GetAttribute("NKP765Controls") then bind765(model,seat) else nil
	local members = {}
	local fireSeat=drive and seat.Parent:FindFirstChild("FiremanSeat")
	local function hasEngineer()
		for _,member in members do if not member.fireman then return true end end
		return false
	end
	local input
	nextId+=1
	local trainId=string.format("L%04d",nextId)
	model:SetAttribute("TrainId",trainId)
	seat:SetAttribute("TrainId",trainId)
	rememberTuning(model,trainId)
	byId[trainId]=model
	local seated, lastBell, sounding = nil,-math.huge,false
	local sequence,crossingTone=nil,false
	local th,rev,br=0,0,if drive then 1 else 0
	local function mark(k,v)
		if seat:GetAttribute(k)~=v then seat:SetAttribute(k,v) end
	end
	local function legacyMotor()
		if not proxy.Parent then return end
		proxy.MaxSpeed=th*seat.MaxSpeed*Engineer.speedMultiplier(model)
		-- The same motors stop the train when the throttle closes.
		proxy.Torque=if th>0 and rev~=0 then seat.Torque*Engineer.powerMultiplier(model) else seat.Torque
		proxy.Throttle=rev
	end
	if not drive then
		model:GetAttributeChangedSignal("PowerMultiplier"):Connect(legacyMotor)
		model:GetAttributeChangedSignal("SpeedMultiplier"):Connect(legacyMotor)
	end
	local function write(sand,dump)
		if not proxy.Parent then return end
		if drive then
			drive(th,rev,br,next(members)~=nil,sand==true,dump==true,hasEngineer())
		else
			legacyMotor()
			mark("Direction",rev)
			mark("Regulator",math.round(th*8))
			mark("Brake",math.round(br*4))
		end
		local relay=seat:FindFirstChild("Locotrol")
		if relay and relay:IsA("BindableEvent") then relay:Fire({Th=th,Rev=rev,Br=br}) end
	end
	local function reconcile()
		th=(seat:GetAttribute("Regulator") or 0)/8
		rev=seat:GetAttribute("Direction") or 0
		br=(seat:GetAttribute("Brake") or 0)/4
	end
	local function refreshMembers()
		local count,remotes,id,fireman=0,0,nil,false
		local held=crossingTone
		local opening=0
		for who,entry in members do
			count+=1
			if entry.fireman then fireman=true end
			if entry.tool then remotes+=1 id=who.UserId end
			if entry.key or entry.button then held=true end
			opening=math.max(opening,entry.lever or 0)
		end
		mark("OperatorCount",count)
		mark("RemoteCount",remotes)
		if drive then mark("FiremanAboard",fireman) end
		model:SetAttribute("RemoteEngineer",id)
		if seat:GetAttribute("WhistleLever") then
			mark("WhistlePull",if held or signals.buttonHeld then 1 elseif opening>0 then opening else nil)
			held=held or opening>0
		end
		if whistle and held~=sounding then
			sounding=held
			mark("WhistleActive",held or signals.buttonHeld==true)
			whistle(held)
		end
	end
	-- The player starts the crossing call. The server times it once for every listener.
	local function cancelCall()
		sequence,crossingTone=nil,false
		mark("CrossingCall",false)
		refreshMembers()
	end
	local supply=if seat:GetAttribute("Diesel") or seat:GetAttribute("RequiresHelper") then "AirPSI" else "BoilerPSI"
	if model:GetAttribute("RailCalibration") then
		-- A held signal must close on pressure loss, including a detached
		-- display engine. Restoring pressure requires a new whistle command.
		seat:GetAttributeChangedSignal(supply):Connect(function()
			if (seat:GetAttribute(supply) or 0)>=40 or not (sequence or sounding) then return end
			for _,entry in members do entry.key,entry.button,entry.lever=false,false,0 end
			cancelCall()
		end)
	end
	local function crossing()
		if sequence then cancelCall() return end
		if not drive or not whistle or sounding or (seat:GetAttribute(supply) or 0)<40 then return end
		local token={}
		sequence=token
		mark("CrossingCall",true)
		task.spawn(function()
			for i,seconds in {3.6,1.15,3.6,1.15,1.05,1.15,4.3} do
				if sequence~=token then return end
				if not seat.Parent or (seat:GetAttribute(supply) or 0)<40 then break end
				crossingTone=i%2==1
				refreshMembers()
				task.wait(seconds)
			end
			if sequence==token then cancelCall() end
		end)
	end
	local function allowedRank(who)
		local minimum = seat:GetAttribute("MinimumEngineerRank")
		local rank = who:GetAttribute("RailroadRank")
		return not minimum or (typeof(rank) == "number" and rank >= minimum)
	end
	local function unseat(human,place)
		-- Let Roblox finish attaching the rider before asking it to release
		-- the seat. Controls stay locked throughout the transition.
		task.delay(.12,function()
			if (place or seat).Occupant == human then human.Sit = false end
		end)
	end
	local function valid(who,tool,place)
		local char=who.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		if not h or h.Health<=0 or model.Parent~=workspace then return false end
		if not allowedRank(who) then return false end
		if not tool then return (place or seat).Occupant==h end
		return (who:GetAttribute("RailroadRank") or 0)>=250
			and tool.Parent==char
	end
	local function stop()
		if signals.keyBell and bell and seat.Parent then bell(false) end
		signals.keyBell=false
		mark("BellActive",false)
		th,rev,br=0,0,if drive then 1 else 0
		write()
	end
	local function detach(who,entry,transfer,reason)
		if not entry or members[who]~=entry then return end
		members[who]=nil
		if seated==who then seated=nil end
		if sessions[who]==entry then sessions[who]=nil end
		if entry.rankChanged then entry.rankChanged:Disconnect() end
		if entry.mirror then entry.mirror:Disconnect() end
		if entry.gui then entry.gui:Destroy() end
		if entry.released then entry.released(reason) end
		if not hasEngineer() and sequence then cancelCall() end
		refreshMembers()
		local resume = entry.tool and physical[who]
		if resume and not transfer and resume.seat.Parent and model.Parent==workspace then
			resume.occupant()
		end
		if not transfer and not hasEngineer() then stop() end
	end
	local function attach(who,tool,released,place)
		local fireman=place~=nil and place==fireSeat
		local pg=who:FindFirstChildOfClass("PlayerGui")
		if not pg or not valid(who,tool,place) then return nil,"Cab unavailable" end
		local old=sessions[who]
		if old then
			if old.tool then return nil,"Deselect the current train" end
			old.close(old.seat==seat and not fireman)
		end
		if pg:FindFirstChild("Car") then return nil,"Close the current cab" end
		local first=not next(members)
		local gui=car:Clone()
		if drive then
			local shared = game.ServerStorage.EngineerV2Cab:Clone()
			shared.Name = "LocalScript"
			shared.Parent = gui.Frame
		end
		local entry={seat=seat,place=place,fireman=fireman,gui=gui,tool=tool,released=released}
		gui:SetAttribute("FiremanCab",fireman)
		gui:SetAttribute("EngineerV2",drive~=nil)
		if fireman then
			local ref=Instance.new("ObjectValue")
			ref.Name,ref.Value,ref.Parent="CrewSeat",place,gui
		end
		entry.close=function(transfer,reason) detach(who,entry,transfer,reason) end
		members[who],sessions[who]=entry,entry
		if seat:GetAttribute("MinimumEngineerRank") then
			entry.rankChanged=who:GetAttributeChangedSignal("RailroadRank"):Connect(function()
				if members[who]==entry and not valid(who,tool,place) then
					entry.close(false)
					local rider=place and place.Occupant
					if rider and rider.Parent==who.Character then unseat(rider,place) end
				end
			end)
		end
		if not tool and not fireman then seated=who end
		if first or (model:GetAttribute("RailDrive") and not fireman and seat:GetAttribute("FiremanAboard")) then reconcile() write() end
		refreshMembers()
		gui:SetAttribute("RemoteCab",tool~=nil)
		if tool then
			-- All remote references live in PlayerGui. Streaming the seat out cannot tear down the HUD.
			local state=Instance.new("Folder")
			state.Name="RemoteState"
			local controller=Instance.new("RemoteEvent")
			controller.Name="Controller"
			controller.Parent=state
			-- Confirmation belongs only to this player's current selection.
			local armedUntil=0
			controller.OnServerEvent:Connect(function(sender,packet)
				if sender~=who or sessions[who]~=entry then return end
				if packet=="Deselect" then entry.close(false,packet) return end
				if packet=="ArmDelete" or packet=="Delete" then
					if not valid(who,tool) or tool.Selected.Value~=seat
						or tool:GetAttribute("SelectedId")~=trainId or byId[trainId]~=model then
						armedUntil=0
						return
					end
					if packet=="ArmDelete" then
						armedUntil=os.clock()+.85 -- allow for replication jitter
					elseif os.clock()<armedUntil then
						armedUntil=0
						model:Destroy()
					end
					return
				end
				input(sender,packet)
			end)
			-- Render-only event clocks and sound parameters stay on the physical cab.
			local localOnly={ExhaustClock=true,BeatOrigin=true,RushAt=true,BrakeChange=true,BrakeAt=true,
				PumpStart=true,PumpPitch=true,WhistleStart=true,BellStart=true,Effort=true,Pressure=true,RimForceLbf=true}
			for key,value in seat:GetAttributes() do
				if not drive or not localOnly[key] then state:SetAttribute(key,value) end
			end
			entry.mirror=seat.AttributeChanged:Connect(function(key)
				if sessions[who]==entry and (not drive or not localOnly[key]) then state:SetAttribute(key,seat:GetAttribute(key)) end
			end)
			local function speed()
				local velocity=seat.AssemblyLinearVelocity
				local rate=if seat:GetAttribute("RailSpeed") then math.abs(seat:GetAttribute("RailSpeed")) elseif drive then math.abs(velocity:Dot(seat.CFrame.LookVector)) else velocity.Magnitude
				local value=math.round(rate*100)/100
				if state:GetAttribute("Speed")~=value then state:SetAttribute("Speed",value) end
				if state:GetAttribute("SpeedMax")~=seat.MaxSpeed then state:SetAttribute("SpeedMax",seat.MaxSpeed) end
			end
			speed()
			task.defer(function()
				while sessions[who]==entry and state.Parent and seat.Parent do
					speed()
					task.wait(.1)
				end
			end)
			state.Parent=gui
			gui.Frame.Seat.Value=state
		else
			gui.Frame.Seat.Value=seat
		end
		gui.Frame.TrainName.Text=seat.NameOfTrain.Value
		gui.Frame.LocalScript.Enabled=true
		gui.Parent=pg
		return seat,function() entry.close(false) end
	end
	remoteCabs[model]=attach
	local physicalPlayer
	local function occupant()
		local h=seat.Occupant
		local who=h and Players:GetPlayerFromCharacter(h.Parent)
		if physicalPlayer and physicalPlayer~=who and physical[physicalPlayer] and physical[physicalPlayer].seat==seat then
			physical[physicalPlayer]=nil
		end
		physicalPlayer=who
		if seated and seated~=who then detach(seated,members[seated],false) end
		if who and not allowedRank(who) then
			unseat(h)
			return
		end
		if who then physical[who]={seat=seat,occupant=occupant} end
		if who and sessions[who] and sessions[who].tool then return end
		if who and who~=seated then
			local ok=attach(who,nil,nil,seat)
			if not ok then h.Sit=false if not next(members) then stop() end end
		end
	end
	-- The second crew member operates the same boiler. A fireman keeps
	-- the boiler ticking while the last engineer leaving parks the train.
	local firing
	local function fireOccupant()
		local h=fireSeat.Occupant
		local who=h and Players:GetPlayerFromCharacter(h.Parent)
		if firing and firing~=who then
			local prior=members[firing]
			if physical[firing] and physical[firing].seat==fireSeat then physical[firing]=nil end
			if prior and prior.fireman then detach(firing,prior,false) end
			firing=nil
		end
		if not who then return end
		if not allowedRank(who) then unseat(h,fireSeat) return end
		firing=who
		physical[who]={seat=fireSeat,occupant=fireOccupant}
		if sessions[who] and sessions[who].tool or members[who] and members[who].fireman then return end
		if not attach(who,nil,nil,fireSeat) then unseat(h,fireSeat) end
	end
	local fireCommands={Fire=true,Blower=true,Pump=true,Auto=true,Stoker=true,Draft=true,Injector=true,Refill=true}
	if switch765 then fireCommands.BoilerBlowdown=true end
	input=function(who,packet)
		local entry=members[who]
		if not entry or type(packet)~="table" then return end
		if not valid(who,entry.tool,entry.place) then entry.close(false) return end
		if switch765 and packet.Switch then
			if packet.Switch=="CabLight" and entry.tool then return end
			switch765(packet.Switch,entry.fireman)
			return
		end
		if entry.fireman then
			if not fireCommands[packet.Start] then return end
			startup(packet.Start,packet.Value)
			return
		end
		if packet.Signal then
			if packet.Signal=="Crossing" and drive then crossing()
			elseif packet.Signal=="H" and whistle and type(packet.Down)=="boolean" then
				if packet.Down and drive and (seat:GetAttribute(supply) or 0)<40 then return end
				if packet.Lever then
					if entry.tool or not seat:GetAttribute("WhistleLever") then return end
					local pull=packet.Value
					if packet.Down and (type(pull)~="number" or not (pull>=.1 and pull<=1)) then return end
					entry.lever=if packet.Down then math.round(pull*20)/20 else nil
				elseif packet.Button then entry.button=packet.Down else entry.key=packet.Down end
				if packet.Down and sequence then cancelCall() end
				refreshMembers()
			elseif packet.Signal=="B" and bell and os.clock()-lastBell>=.13 then
				lastBell=os.clock()
				signals.keyBell=bell()
				mark("BellActive",signals.keyBell==true)
			end
			return
		end
		if startup and packet.Start~=nil then
			startup(packet.Start,packet.Value)
			return
		end
		if windows and type(packet.Action)=="string" and windows[packet.Action] then
			if not entry.tool then windows[packet.Action](who) end
			return
		end
		if drive and not seat:GetAttribute("Ready") then return end
		local a,v=packet.Action,packet.Value
		if type(a)~="string" then return end
		-- Keyboard motion is available from any actual seat while using a remote.
		-- Clicks and sliders use separate commands and still work on foot.
		if entry.tool and (a=="BlendUp" or a=="BlendDown") then
			local char=who.Character
			local rider=char and char:FindFirstChildOfClass("Humanoid")
			if not rider or not rider.Sit or not rider.SeatPart then return end
			if not drive then a=if a=="BlendUp" then "ThrUp" else "ThrDn" end
		end
		if v~=nil and (type(v)~="number" or not (v>=0 and v<=1)) then return end
		reconcile()
		local emergency=drive and seat:GetAttribute("Emergency")
		if drive and seat:GetAttribute("Parking") and a~="Emergency" then return end
		if drive and rev<0 and model:GetAttribute("YardHold") and
			(a=="BlendUp" or a=="Release" or a=="Brake" or a=="ThrUp" or a=="Power") then return end
		local dump=false
		-- Resolve the notch here so a remote and seated engineer cannot
		-- turn a stale brake reading into a throttle command.
		if drive and a=="BlendUp" then
			if emergency then return end
			a=if br>0 then "Release" else "ThrUp"
		elseif drive and a=="BlendDown" then a="ThrDn" end
		if a=="Emergency" and drive then th,br,dump=0,1,true
		elseif a=="Release" and drive then
			if emergency and math.abs(proxy:GetAttribute("RailSpeed") or proxy.AssemblyLinearVelocity.Magnitude)>.65 then return end
			br=if emergency then 0 else math.max(0,br-.25)
		elseif a=="Sand" and drive then write(true,emergency) return
		elseif emergency then return
		elseif a=="SetDirection" and drive and v then
			if th~=0 or math.abs(proxy:GetAttribute("RailSpeed") or proxy.AssemblyLinearVelocity.Magnitude)>.65 then return end
			rev=math.round(v*2)-1
		elseif a=="RevUp" or a=="RevDn" or a=="Neutral" then
			if th~=0 or (drive and math.abs(proxy:GetAttribute("RailSpeed") or proxy.AssemblyLinearVelocity.Magnitude)>.65) then return end
			rev=if a=="Neutral" then 0 else math.clamp(rev+(if a=="RevUp" then 1 else -1),-1,1)
		elseif a=="ThrUp" or (a=="Power" and v) then
			local target=if a=="Power" then math.round(v*8)/8 else math.min(1,th+.125)
			if target>th and (rev==0 or (drive and (br>0 or seat:GetAttribute("PowerLocked")
				or (seat:GetAttribute("Independent") or 0)>0))) then return end
			th=target
			if th>0 then br=0 end
		elseif a=="ThrDn" then
			if th==0 and drive then br=math.min(1,br+.25) end
			th=math.max(0,th-.125)
		elseif a=="Apply" and drive then th,br=0,math.min(1,br+.25)
		elseif a=="Brake" and v then th,br=0,math.round(v*4)/4
		elseif a=="Stop" and not drive then th=0
		else return end
		write(false,dump)
	end
	seat.Controller.OnServerEvent:Connect(input)
	seat:GetPropertyChangedSignal("Occupant"):Connect(occupant)
	if fireSeat then fireSeat:GetPropertyChangedSignal("Occupant"):Connect(fireOccupant) end
	local function changed() reconcile() write(false,seat:GetAttribute("Emergency")) end
	seat:GetPropertyChangedSignal("MaxSpeed"):Connect(changed)
	seat:GetPropertyChangedSignal("Torque"):Connect(changed)
	local closed=false
	local function shutdown()
		if closed then return end
		closed=true
		if firing and physical[firing] and physical[firing].seat==fireSeat then physical[firing]=nil end
		remoteCabs[model],byId[trainId],tuningDefaults[trainId]=nil,nil,nil
		if physicalPlayer and physical[physicalPlayer] and physical[physicalPlayer].seat==seat then physical[physicalPlayer]=nil end
		for who,entry in table.clone(members) do detach(who,entry,true) end
	end
	seat.Destroying:Connect(shutdown)
	model.Destroying:Connect(shutdown)
	model.AncestryChanged:Connect(function()
		if model.Parent~=workspace then shutdown() end
	end)
	refreshMembers()
	stop()
	occupant()
	if fireSeat then fireOccupant() end
end
Players.PlayerRemoving:Connect(function(p)
	physical[p]=nil
	local entry=sessions[p]
	if entry then entry.close(false) end
end)

-- Short world events keep their position on the moving coupler / cylinder.
-- Publish the onset only. Each client plays the original asset through V2.
local function spot(sound,kind,gain)
	sound:SetAttribute("SpotGain",gain)
	sound:SetAttribute("SpotKind",kind)
	sound:SetAttribute("SpotAt",workspace:GetServerTimeNow())
	sound:AddTag("EngineerSpot")
end
-- Both ends stay open after a cut until the cars actually pull apart.
local uncouple=game:GetService("ReplicatedStorage"):WaitForChild("UncoupleStock")
local couplerAudio=game.ReplicatedStorage:WaitForChild("CouplerAudio")
local separating={}
local function indicate(port,closed)
	local parent=port.Parent
	local holder=parent and (parent.Parent or parent)
	local lamp=holder and holder:FindFirstChild("Signal")
	if lamp and lamp:IsA("BasePart") then
		lamp.BrickColor=BrickColor.new(if closed then "Lime green" else "Really red")
	end
end
local function releaseCoupler(player,port)
	if typeof(port)~="Instance" or not port:IsA("BasePart") or not port:GetAttribute("StockCoupler")
		or not port:IsDescendantOf(workspace) then return end
	local click=port:FindFirstChildOfClass("ClickDetector")
	local own=port:FindFirstChild("Attachment")
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not root or not click or not own or (port.Position-root.Position).Magnitude>click.MaxActivationDistance+1 then return end
	for _,link in own:GetConstraints() do
		if not link:IsA("RopeConstraint") or link.Attachment0==link.Attachment1 then continue end
		local back=link.Attachment0
		local other=if back==own then link.Attachment1 else back
		local mate=other and other.Parent
		if not back or not mate or mate.Name~="Connect" or not mate:GetAttribute("StockCoupler")
			or link.Parent~=back.Parent or mate:FindFirstChild("Attachment")~=other then continue end
		if port:HasTag("MovingCoupler") or port:GetAttribute("GuidedCoach") or mate:GetAttribute("GuidedCoach") then
			require(script.Parent.RailCoaches).release(port,mate)
		end
		Retirement.uncoupled(port,mate)
		link.Attachment1=back
		indicate(port,false)
		indicate(mate,false)
		if separating[port]==mate then continue end
		separating[port],separating[mate]=mate,port
		couplerAudio:FireAllClients(port,mate,0,true)
		task.spawn(function()
			while separating[port]==mate and port:IsDescendantOf(workspace) and mate:IsDescendantOf(workspace)
				and (port.Position-mate.Position).Magnitude<2.05 do task.wait(.1) end
			if separating[port]==mate then separating[port]=nil end
			if separating[mate]==port then separating[mate]=nil end
		end)
	end
end
uncouple.OnServerEvent:Connect(function(player,port)
	-- Only client-rendered Rail Drive jaws use this event. Regular stock
	-- continues to release through its original server ClickDetector.
	if typeof(port)=="Instance" and port:HasTag("MovingCoupler") then releaseCoupler(player,port) end
end)

local function contactSpeed(port,at)
	local root=port.AssemblyRootPart
	if root and root.Parent and root.Parent:HasTag("RailGuided90") then
		local drive=root.Parent:FindFirstChild("Drive",true)
		if drive then return root.CFrame.RightVector*(drive:GetAttribute("RailSpeed") or 0) end
	end
	return port:GetVelocityAtPosition(at)
end

local function bindCoupler(part,v2,railDrive)
	local rope = part:FindFirstChild("RopeConstraint")
	local own = part:FindFirstChild("Attachment")
	local click = part:FindFirstChildOfClass("ClickDetector")
	if not rope or not own then return end
	if railDrive then
		rope.Visible=false
		local ref=part:FindFirstChild("StaticCasting")
		if ref and ref.Value then
			ref.Value.Transparency=1
			ref.Value.CanQuery=false
		end
		part:RemoveTag("LegacyCrossingCoupler")
		part:AddTag("MovingCoupler")
	else
		part:RemoveTag("MovingCoupler")
		part:AddTag("LegacyCrossingCoupler")
	end
	part.Touched:Connect(function(hit)
		if railDrive or hit.Name ~= "Connect" or hit:HasTag("MovingCoupler")~=part:HasTag("MovingCoupler") or hit == part or part:GetAttribute("GuidedCoach") or hit:GetAttribute("GuidedCoach") or separating[part]==hit or separating[hit]==part then return end
		local other = hit:FindFirstChild("Attachment")
		if not other or not other:IsA("Attachment") or rope.Attachment1 == other then return end
		if rope.Attachment1 and not rope.Attachment1:IsDescendantOf(workspace) then
			rope.Attachment1 = own
		end
		local current = rope.Attachment1
		if current and current ~= own then return end
		local opposite = hit:FindFirstChildOfClass("RopeConstraint")
		if opposite and opposite.Attachment1 and not opposite.Attachment1:IsDescendantOf(workspace) then
			opposite.Attachment1 = other
		end
		if opposite and opposite.Attachment1 and opposite.Attachment1 ~= other and opposite.Attachment1 ~= own then return end
		local fresh = not opposite or opposite.Attachment1 ~= own
		rope.Attachment1 = other
		indicate(part,true)
		indicate(hit,true)
		if fresh then
			local relative=contactSpeed(part,own.WorldPosition)-contactSpeed(hit,other.WorldPosition)
			local closing=math.abs(relative:Dot(part.CFrame.ZVector))
			couplerAudio:FireAllClients(part,hit,closing,false)
		end
	end)
	if click then
		local function release(player) releaseCoupler(player,part) end
		click.MouseClick:Connect(release)
		local ref=part:FindFirstChild("StaticCasting")
		local casting=ref and ref.Value
		if not railDrive and casting and casting.CanQuery then
			local detector=casting:FindFirstChildOfClass("ClickDetector") or click:Clone()
			detector.MaxActivationDistance=click.MaxActivationDistance
			detector.MouseClick:Connect(release)
			detector.Parent=casting
		end
	end
end

local function recordPort(seat,sound,key)
	local point=sound.Parent
	local position=if point:IsA("Attachment") then point.WorldPosition else point.Position
	seat:SetAttribute(key.."Port",seat.Parent.GOING.CFrame:PointToObjectSpace(position))
	seat:SetAttribute(key.."Asset",sound.SoundId)
	seat:SetAttribute(key.."Speed",sound.PlaybackSpeed)
end

local function bindBell(seat, horns, signals)
	local bells, hornSounds = {}, {}
	local bellLink=seat:FindFirstChild("BellSound")
	if bellLink and bellLink.Value and bellLink.Value:IsA("Sound") then
		table.insert(bells,bellLink.Value)
	end
	for _, child in seat:GetChildren() do
		if not child:IsA("Sound") or child.SoundId == "" then continue end
		if child.Name:match("^Bell%d$") then
			table.insert(bells, child)
		elseif horns and child.Name:match("^Horn%d$") then
			table.insert(hornSounds, child)
		end
	end
	local function playback(sounds, value)
		for _, sound in sounds do
			if not sound.Parent then continue end
			if value and sound.SoundId ~= "" then
				if not sound.IsPlaying then sound:Play() end
			else
				sound:Stop()
			end
		end
	end
	if #bells > 0 then
		if bellLink and seat:GetAttribute("EngineerV2") then
			recordPort(seat,bells[1],"Bell") 
			local valve=bells[1].Parent:FindFirstChild("BellValve")
			if valve and valve:IsA("Sound") then
				local ringing=seat:GetAttribute("BellActive")==true
				seat:GetAttributeChangedSignal("BellActive"):Connect(function()
					local active=seat:GetAttribute("BellActive")==true
					if active==ringing then return end
					ringing=active
					if valve:IsDescendantOf(workspace) then
						valve:Stop()
						valve:Play()
					end
				end)
			end
			signals.bell=function(value)
				if value==nil then value=not seat:GetAttribute("BellActive") end
				if value then seat:SetAttribute("BellStart",workspace:GetServerTimeNow()) end
				return value
			end
		else
			signals.bell = function(value)
				if value == nil then value = not bells[1].IsPlaying end
				if value and bellLink then seat:SetAttribute("BellStart",workspace:GetServerTimeNow()) end
				playback(bells, value)
				return value
			end
		end
	end
	if #hornSounds > 0 then
		signals.horn = function(value)
			playback(hornSounds, value)
		end
	end
end

local function bindWhistle(seat, key, template, signals)
	local secondary = key == "Whistle2"
	local origin = if seat:GetAttribute("CagneyCab") then seat.Parent.Locomotive else seat.Parent
	local source = origin:FindFirstChild(key)
	local sound = source and source:FindFirstChild(if secondary then "Sound2" else "Sound")
	local remote = seat:FindFirstChild("RemoteEvent")
	if not remote then return end
	local emitters = {}
	for _, part in origin:GetChildren() do
		if part.Name == key .. " Emitter" then
			for _, fx in part:GetChildren() do
				if fx:IsA("ParticleEmitter") then table.insert(emitters, fx) end
			end
		end
	end
	if (not sound or sound.SoundId == "") and #emitters == 0 then return end
	if secondary then seat:SetAttribute("SecondaryWhistle",true) end
	local spatial=not secondary and seat:GetAttribute("EngineerV2") and sound and sound.SoundId~=""
	if spatial then recordPort(seat,sound,"Whistle") end
	if spatial and seat:GetAttribute("SyncWhistleSteam") then table.clear(emitters) end
	local range = template:GetAttribute("Ramp")
	if not spatial and sound and sound.SoundId~="" then
		-- The client supplies one valley return. Leave the original dry
		-- whistle and its short reverb in place on this spawned copy.
		for _,effect in sound:GetChildren() do
			if effect:IsA("EchoSoundEffect") then effect.Enabled=false end
		end
		sound:SetAttribute("WhistleFullVolume",range.Y/10)
		sound:AddTag("LegacyWhistle")
	end
	local smooth
	if signals.smooth and not secondary and sound and not spatial then
		sound.PlaybackRegionsEnabled = true
		sound.LoopRegion = NumberRange.new(0.72, 2.45)
		sound.Looped = true
		smooth = envelope(sound, 0.05, range.Y / 10, 0.37, 0.56, 0.042)
	end
	local active, gui, ramp
	local function set(value)
		if value and seat:GetAttribute("EngineerV2") and (seat:GetAttribute("BoilerPSI") or 0) < 40 then return end
		if active == value then return end
		active = value
		for _, fx in emitters do fx.Enabled = value end
		if not sound or sound.SoundId == "" then return end
		if spatial then
			if value then seat:SetAttribute("WhistleStart",workspace:GetServerTimeNow()) end
			return
		end
		if smooth then smooth(value) return end
		if ramp then ramp:Cancel() ramp = nil end
		if value then
			sound.Volume = range.X / 10
			sound:Play()
			ramp = game:GetService("TweenService"):Create(sound,
				TweenInfo.new((range.Y-range.X)/30, Enum.EasingStyle.Linear), {Volume = range.Y/10})
			ramp:Play()
		else
			sound:Stop()
		end
	end
	-- The whistle button and H are independent. Keep sounding until both are released.
	local buttonHeld, keyboardHeld = false, false
	if not secondary or not signals.whistle then
		signals.whistle = function(value)
			keyboardHeld = value
			set(buttonHeld or keyboardHeld)
		end
	end
	local function leave()
		buttonHeld = false
		if not secondary then signals.buttonHeld=false seat:SetAttribute("WhistleActive",keyboardHeld) end
		set(keyboardHeld)
		if gui then gui:Destroy() gui = nil end
	end
	local function occupant()
		leave()
		local human = seat.Occupant
		local player = human and Players:GetPlayerFromCharacter(human.Parent)
		local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
		if not playerGui or seat:GetAttribute("EngineerV2") or (seat:GetAttribute("StockCab") and seat:FindFirstChild("Car")) then return end
		gui = template:Clone()
		gui.Name = "TrainGui"
		gui.Seat.Value = seat
		gui.Parent = playerGui
	end
	remote.OnServerEvent:Connect(function(player, packet)
		if not seat.Occupant or seat.Occupant.Parent ~= player.Character or type(packet) ~= "table" then return end
		local minimum=seat:GetAttribute("MinimumEngineerRank")
		if minimum and (player:GetAttribute("RailroadRank") or 0)<minimum then return end
		if type(packet[key]) == "boolean" then
			buttonHeld = packet[key]
			if not secondary then signals.buttonHeld=buttonHeld seat:SetAttribute("WhistleActive",buttonHeld or keyboardHeld) end
			set(buttonHeld or keyboardHeld)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(occupant)
	seat.Destroying:Connect(leave)
	occupant()
end

local function bindCylinder(button,engine)
	local detector = button:FindFirstChildOfClass("ClickDetector")
	local horns, emitters = {}, {}
	for _, child in button.Parent:GetChildren() do
		if child.Name == "Horn" and child:FindFirstChild("Sound") then
			table.insert(horns, child.Sound)
		elseif child.Name == "FX" and child:FindFirstChild("ParticleEmitter") then
			table.insert(emitters, child.ParticleEmitter)
		end
	end
	local busy = false
	detector.MouseClick:Connect(function()
		if engine:GetAttribute("EngineerV2") then
			local seat = engine:FindFirstChild("Drive",true)
			if not seat or (seat:GetAttribute(if seat:GetAttribute("Diesel") or seat:GetAttribute("RequiresHelper") then "AirPSI" else "BoilerPSI") or 0)<40 then return end
		end
		if busy then return end
		busy = true
		detector.MaxActivationDistance = 0
		for _, sound in horns do
			if sound.SoundId~="" then
				if engine:GetAttribute("EngineerV2") then spot(sound,"Blowdown",.33)
				else sound:Play() end
			end
		end
		for _, fx in emitters do fx.Enabled = true end
		task.delay(5.87, function()
			for _, fx in emitters do if fx.Parent then fx.Enabled = false end end
			task.delay(3, function()
				if detector.Parent then detector.MaxActivationDistance = 16 end
				busy = false
			end)
		end)
	end)
end

-- Bind both legacy click scripts once. The kit creates its motors when the engine enters Workspace.
local function bindBellSwitch(button, signals, model)
	local panel = button.Parent
	local bell = panel.Parent
	local playing = false
	local pilot = model:FindFirstChild("Drive",true)
	local loop = bell.Top.BL.BellLoop
	local spatial=pilot and pilot:GetAttribute("EngineerV2")
	if spatial then recordPort(pilot,loop,"Bell") end
	local smooth = signals.smooth and not spatial and envelope(loop, 0.18, loop.Volume, 0.22, 1.05, 0)
	local function toggle(value)
		if value == playing or not button.Parent or not bell.Parent then return playing end
		local click = button:FindFirstChild("Click")
		if click and click.SoundId ~= "" then click:Play() end
		playing = if value == nil then not playing else value
		panel.Switch2.Transparency = 1
		panel.Switch1.Transparency = 1
		panel.Off.Value = playing
		if pilot then
			if playing then pilot:SetAttribute("BellStart",workspace:GetServerTimeNow()) end
			pilot:SetAttribute("BellActive",playing)
		end
		if not model:GetAttribute("RailDrive") then
			bell.Top.Swing.Enabled = playing
			bell.Clanger.Swing.Enabled = playing
		end
		local top, clanger = bell.Top.BL, bell.Clanger.CL
		if playing then
			if not spatial then
				if smooth then smooth(true) elseif top.BellLoop.SoundId ~= "" then top.BellLoop:Play() end
			end
		else
			if smooth then smooth(false) else top.BellLoop:Stop() end
			for _, pivot in {top, clanger} do
				local motor = pivot:FindFirstChild("Motor")
				if motor then motor.DesiredAngle = 0 end
			end
		end
		return playing
	end
	button.ClickDetector.MouseClick:Connect(function()
		signals.keyBell = toggle()
	end)
	signals.switch = toggle
end

-- Two older templates use the same GOING motor with private, seat-only notch scripts.
-- Adapt the spawned copy. Keep their weld scripts and the original release delay.
local function adaptLegacy(model,signals)
	local id=model:GetAttribute("StockId")
	if id~="stock-005" and id~="stock-095" then return nil end
	local seat=model:FindFirstChild("Drive",true)
	local standard=game.ServerStorage.RailroadStock["SRC 89"]:FindFirstChild("Drive",true)
	for _,v in seat:GetChildren() do
		if v:IsA("Script") and (v.Name=="Train" or v.Name=="Script" or v:FindFirstChild("Car")) then
			v.Enabled=false
		end
	end
	standard.Car:Clone().Parent=seat
	seat:SetAttribute("StockCab",true)
	if id=="stock-005" then seat:SetAttribute("CagneyCab",true) else bindBell(seat,true,signals) end
	local whistle=standard.StockWhistle:Clone()
	whistle:SetAttribute("Ramp",Vector2.new(1,5))
	whistle.Parent=seat
	bindWhistle(seat,"Whistle",whistle,signals)
	model.AncestryChanged:Once(function()
		task.delay(1.1,function()
			if model.Parent~=workspace then return end
			for _,part in seat.Parent:GetDescendants() do
				if part:IsA("BasePart") and part.Anchored then part.Anchored=false end
			end
		end)
	end)
	return seat
end

function Controls.bind(model, objects)
	-- Collect the instruments before binding the driver. Descendant order varies between templates.
	local signals, cab = {smooth = model:GetAttribute("StockId") == "stock-083" or model:GetAttribute("EngineerV2")}
	local rolling = false
	for _, obj in objects do
		local name = obj.Name
		if obj:IsA("Sound") and obj:HasTag("RailRolling") and obj.SoundId ~= "" then rolling = true end
		if model:GetAttribute("FleetRig") and (name=="StockWhistle" or name=="StockWhistle2" or name=="Clicker" or name=="Button") then continue end
		if name == "StockWhistle" or name == "StockWhistle2" then
			if obj:IsA("ScreenGui") and obj:GetAttribute("Ramp") then
				bindWhistle(obj.Parent, name:sub(6), obj, signals)
			end
		elseif name == "VehicleSeat2 Configuration" then
			local variant = obj:GetAttribute("MotorVariant")
			if variant then bindMotor(obj, variant) end
		elseif name == "Drive" and obj:IsA("VehicleSeat") then
			if obj:GetAttribute("StockCab") then cab = obj end
			local bell = obj:GetAttribute("StockBell")
			if bell and not model:GetAttribute("FleetRig") then bindBell(obj, bell == "Horns", signals) end
		elseif name == "Connect" and obj:GetAttribute("StockCoupler") then
			bindCoupler(obj,model:GetAttribute("EngineerV2"),model:GetAttribute("RailDrive"))
		elseif name == "Button" and obj:GetAttribute("CylinderButton") then
			bindCylinder(obj,model)
		elseif name == "Clicker" and obj:GetAttribute("BellSwitch") then
			bindBellSwitch(obj, signals, model)
		elseif name == "Delete" and obj:IsA("BasePart") then
			local levels = obj:GetAttribute("DeleteLevels")
			if not levels then continue end
			local target = if levels == 2 then obj.Parent.Parent else obj.Parent
			if target ~= model and not target:IsDescendantOf(model) then continue end
			obj.ClickDetector.MouseClick:Connect(function()
				if target == model or target:IsDescendantOf(model) then target:Destroy() end
			end)
		end
	end
	cab=cab or adaptLegacy(model,signals)
	if cab then
		if not rolling and signals.whistle and not model:GetAttribute("EngineerV2") then
			-- Leave archived IDs on the templates. Supply a working sound on the spawned copy.
			local sound = Instance.new("Sound")
			sound.Name = "Exhaust"
			sound.SoundId = "rbxassetid://6450329524"
			sound.RollOffMinDistance, sound.RollOffMaxDistance = 32, 800
			sound.Looped = true
			sound:SetAttribute("VolumeCurve", Vector2.new(50, 0))
			sound:SetAttribute("PitchCurve", Vector2.new(48, 0.52))
			sound:AddTag("RailRolling")
			sound.Parent = cab
		end
		bindCab(cab, signals, model)
	end
end

return Controls
