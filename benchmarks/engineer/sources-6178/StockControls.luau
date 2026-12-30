-- Shared bindings for factory stock. The named seats, limits and hinge axes are authored on each model.
local Players = game:GetService("Players")
local Engineer = require(script.Parent:WaitForChild("StockEngineer"))
local Controls = {}
local remoteCabs = {}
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

local function bindCab(seat, signals, model)
	local car = seat:FindFirstChild("Car")
	local proxy = seat.Parent:FindFirstChild("GOING", true)
	if not car or not proxy then return end
	local whistle = signals.whistle or signals.horn
	local bell = signals.switch or signals.bell
	seat:SetAttribute("StockKeyH", if signals.whistle then "Whistle" elseif signals.horn then "Horn" else nil)
	seat:SetAttribute("StockKeyB", if signals.switch then "Switch" elseif signals.bell then "Bell" else nil)
	local sounding, lastBell = false, -math.huge
	local function signal(packet)
		if packet.Signal == "H" and whistle and type(packet.Down) == "boolean" and sounding ~= packet.Down then
			sounding = packet.Down
			whistle(sounding)
		elseif packet.Signal == "B" and bell and os.clock() - lastBell >= 0.1 then
			lastBell = os.clock()
			signals.keyBell = bell()
		end
	end
	local driver, gui, remoteTool, onRelease
	local throttle, reverse, braking = 0, 0, 0
	local drive, startup
	if model:GetAttribute("EngineerV2") then drive, startup = Engineer.bind(model, seat, proxy) end

	local function setSpeed(sand, dump)
		if drive then drive(throttle, reverse, braking, driver ~= nil, sand == true, dump == true) return end
		proxy.MaxSpeed = throttle * seat.MaxSpeed
		proxy.Torque = seat.Torque
		proxy.Throttle = reverse
	end
	local function leave()
		if sounding then whistle(false) end
		if signals.keyBell and seat.Parent then bell(false) end
		signals.keyBell = false
		sounding, lastBell = false, -math.huge
		throttle, reverse, braking = 0, 0, 0
		driver = nil
		if proxy.Parent then setSpeed() end
		if gui then gui:Destroy() end
		gui, driver = nil, nil
		if remoteTool then
			local done = onRelease
			remoteTool,onRelease = nil,nil
			model:SetAttribute("RemoteEngineer",nil)
			done()
		end
	end
	local function occupant()
		leave()
		local human = seat.Occupant
		local player = human and Players:GetPlayerFromCharacter(human.Parent)
		local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
		if not playerGui then return end
		if playerGui:FindFirstChild("Car") then human.Sit = false return end
		driver = player
		if drive then braking = 1 end
		setSpeed()
		gui = car:Clone()
		gui.Frame.Seat.Value = seat
		gui.Frame.TrainName.Text = seat.NameOfTrain.Value
		gui.Frame.LocalScript.Enabled = true
		gui.Parent = playerGui
	end
	local function remoteValid(player,tool)
		local char = player.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		return (player:GetAttribute("RailroadRank") or 0) >= 250 and h and h.Health>0 and not h.SeatPart
			and tool.Parent == char and model.Parent == workspace and not seat.Occupant
			and char.PrimaryPart and (char.PrimaryPart.Position-seat.Position).Magnitude <= 350
	end
	remoteCabs[model] = function(player,tool,released)
		if driver or seat.Occupant then return nil,"Engineer already in control" end
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg or pg:FindFirstChild("Car") or not remoteValid(player,tool) then return nil,"Move closer and stand up" end
		driver,remoteTool,onRelease = player,tool,released
		model:SetAttribute("RemoteEngineer",player.UserId)
		if drive then
			braking = 1
			gui = car:Clone()
			gui:SetAttribute("RemoteCab",true)
			gui.Frame.Seat.Value = seat
			gui.Frame.LocalScript.Enabled = true
			gui.Parent = pg
		end
		setSpeed()
		return seat,function()
			if driver==player and remoteTool==tool then leave() end
		end
	end
	seat.Controller.OnServerEvent:Connect(function(player, packet)
		if player ~= driver or type(packet) ~= "table" then return end
		if remoteTool then
			if not remoteValid(player,remoteTool) then leave() return end
		elseif not seat.Occupant or seat.Occupant.Parent ~= player.Character then return end
		if startup and packet.Start ~= nil then
			startup(packet.Start,packet.Value)
			return
		end
		if packet.Signal ~= nil then
			signal(packet)
			return
		end
		local th, rev, brake = packet.Th, packet.Rev, packet.Br
		if type(th) ~= "number" or not (th >= 0 and th <= 1)
			or (rev ~= -1 and rev ~= 0 and rev ~= 1)
			or type(brake) ~= "number" or not (brake >= 0 and brake <= 1) then return end
		if drive then
			if not seat:GetAttribute("Ready") then
				th, rev, brake = 0,0,1
			elseif rev ~= reverse and (th ~= 0 or throttle ~= 0 or proxy.AssemblyLinearVelocity.Magnitude > 0.65) then
				-- Reject reversals under load, including unauthorised direct remote calls.
				return
			end
		end
		if drive and (brake > 0 or rev == 0) then th = 0 end
		throttle, reverse, braking = th, rev, brake
		setSpeed(packet.Sand == true, packet.Emergency == true and brake == 1)
		local relay = seat:FindFirstChild("Locotrol")
		if relay and relay:IsA("BindableEvent") then relay:Fire({ Th = th, Rev = rev, Br = brake }) end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(occupant)
	seat:GetPropertyChangedSignal("MaxSpeed"):Connect(setSpeed)
	seat:GetPropertyChangedSignal("Torque"):Connect(setSpeed)
	seat.Destroying:Connect(function()
		remoteCabs[model] = nil
		leave()
	end)
	occupant()
end

local function bindCoupler(part)
	local rope = part:FindFirstChild("RopeConstraint")
	local own = part:FindFirstChild("Attachment")
	local click = part:FindFirstChildOfClass("ClickDetector")
	if not rope or not own then return end
	local sound = part:FindFirstChildOfClass("Sound")
	local signal = part.Parent.Parent:FindFirstChild("Signal")
	local last = -math.huge
	part.Touched:Connect(function(hit)
		if hit.Name ~= "Connect" or hit == part then return end
		local other = hit:FindFirstChild("Attachment")
		if not other or not other:IsA("Attachment") or rope.Attachment1 == other then return end
		local current = rope.Attachment1
		if current and current ~= own then return end
		local opposite = hit:FindFirstChildOfClass("RopeConstraint")
		if opposite and opposite.Attachment1 and opposite.Attachment1 ~= other and opposite.Attachment1 ~= own then return end
		rope.Attachment1 = other
		if signal and signal:IsA("BasePart") then signal.BrickColor = BrickColor.new("Lime green") end
		if sound and sound.SoundId ~= "" and os.clock() - last > 1 then
			last = os.clock()
			sound:Play()
		end
	end)
	if click then
		click.MouseClick:Connect(function()
			-- The other end can be the only one with an outgoing rope.
			for _, link in own:GetConstraints() do
				if link:IsA("RopeConstraint") and link ~= rope and link.Attachment1 == own then
					local back = link.Attachment0
					local opposite = back and back.Parent
					if opposite and opposite.Name == "Connect" and opposite:GetAttribute("StockCoupler")
						and link.Parent == opposite and opposite:FindFirstChild("Attachment") == back then
						link.Attachment1 = back
						local root = opposite.Parent and opposite.Parent.Parent
						local indicator = root and root:FindFirstChild("Signal")
						if indicator and indicator:IsA("BasePart") then indicator.BrickColor = BrickColor.new("Really red") end
					end
				end
			end
			rope.Attachment1 = own
			if signal and signal:IsA("BasePart") then signal.BrickColor = BrickColor.new("Really red") end
		end)
	end
end

local function bindBell(seat, horns, signals)
	local bells, hornSounds = {}, {}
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
		signals.bell = function(value)
			if value == nil then value = not bells[1].IsPlaying end
			playback(bells, value)
			return value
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
	local source = seat.Parent:FindFirstChild(key)
	local sound = source and source:FindFirstChild(if secondary then "Sound2" else "Sound")
	local remote = seat:FindFirstChild("RemoteEvent")
	if not remote then return end
	local emitters = {}
	for _, part in seat.Parent:GetChildren() do
		if part.Name == key .. " Emitter" then
			for _, fx in part:GetChildren() do
				if fx:IsA("ParticleEmitter") then table.insert(emitters, fx) end
			end
		end
	end
	if (not sound or sound.SoundId == "") and #emitters == 0 then return end
	local range = template:GetAttribute("Ramp")
	local smooth
	if signals.smooth and not secondary and sound then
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
		buttonHeld, keyboardHeld = false, false
		if active then set(false) end
		if gui then gui:Destroy() gui = nil end
	end
	local function occupant()
		leave()
		local human = seat.Occupant
		local player = human and Players:GetPlayerFromCharacter(human.Parent)
		local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
		if not playerGui or seat:GetAttribute("EngineerV2") then return end
		gui = template:Clone()
		gui.Name = "TrainGui"
		gui.Seat.Value = seat
		gui.Parent = playerGui
	end
	remote.OnServerEvent:Connect(function(player, packet)
		if not seat.Occupant or seat.Occupant.Parent ~= player.Character or type(packet) ~= "table" then return end
		if type(packet[key]) == "boolean" then
			buttonHeld = packet[key]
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
			if not seat or (seat:GetAttribute("BoilerPSI") or 0)<40 then return end
		end
		if busy then return end
		busy = true
		detector.MaxActivationDistance = 0
		for _, sound in horns do if sound.SoundId ~= "" then sound:Play() end end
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
	local pilot = model:GetAttribute("EngineerV2") and model:FindFirstChild("Drive",true)
	local loop = bell.Top.BL.BellLoop
	local smooth = signals.smooth and envelope(loop, 0.18, loop.Volume, 0.22, 1.05, 0)
	local function toggle(value)
		if value == playing or not button.Parent or not bell.Parent then return playing end
		local click = button:FindFirstChild("Click")
		if click and click.SoundId ~= "" then click:Play() end
		playing = if value == nil then not playing else value
		panel.Switch2.Transparency = 1
		panel.Switch1.Transparency = 1
		panel.Off.Value = playing
		if pilot then pilot:SetAttribute("BellActive",playing) end
		bell.Top.Swing.Enabled = playing
		bell.Clanger.Swing.Enabled = playing
		local top, clanger = bell.Top.BL, bell.Clanger.CL
		if playing then
			if smooth then smooth(true) elseif top.BellLoop.SoundId ~= "" then top.BellLoop:Play() end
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
		signals.keyBell = false
		toggle()
	end)
	signals.switch = toggle
end

function Controls.bind(model, objects)
	-- Collect the instruments before binding the driver. Descendant order varies between templates.
	local signals, cab = {smooth = model:GetAttribute("StockId") == "stock-083" or model:GetAttribute("EngineerV2")}
	local rolling = false
	for _, obj in objects do
		local name = obj.Name
		if obj:IsA("Sound") and obj:HasTag("RailRolling") and obj.SoundId ~= "" then rolling = true end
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
			if bell then bindBell(obj, bell == "Horns", signals) end
		elseif name == "Connect" and obj:GetAttribute("StockCoupler") then
			bindCoupler(obj)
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
