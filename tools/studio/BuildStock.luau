local known = {
	[3988561978] = 7,
	[1336360456] = 29,
	[2786370755] = 30,
	[4221190034] = 45,
	[1339136808] = 48,
	[353812847] = 49,
	[2271219032] = 50,
	[3611639190] = 52,
	[1598616817] = 53,
	[1356470023] = 54,
	[2811280524] = 60,
	[1218685066] = 61,
	[3554186343] = 63,
	[3943927015] = 78,
	[1282568882] = 80,
	[745426614] = 82,
	[2773516354] = 83,
	[281247537] = 84,
	[2187162237] = 99,
	[3231937215] = 100,
	[1798976612] = 101,
	[281247537] = 106,
	[2305250810] = 111,
	[864527343] = 114,
	[717170079] = 118,
	[2280445755] = 125,
	[1837258416] = 126,
	[3253377959] = 127,
	[4223457483] = 128,
	[4165321718] = 129,
	[2499537977] = 130,
	[3395118335] = 131,
	[2490099574] = 132,
	[1295735209] = 133,
	[1365140802] = 134,
	[3157887994] = 135,
	[2252520317] = 136,
	[2992345503] = 137,
	[9280832] = 138,
	[3336811777] = 139,
	[2003584382] = 140,
	[4061174574] = 141,
	[4008819179] = 142,
	[3982387168] = 143,
	[2285927105] = 144,
	[2549055024] = 145,
	[2120778985] = 146,
	[165816411] = 147,
	[2227472378] = 148,
	[3751141388] = 149,
	[4047416055] = 150,
	[3292384805] = 151,
	[3194162994] = 152,
	[3617050174] = 153,
	[2916673965] = 155,
	[3543197132] = 156,
	[836150961] = 157,
	[1251626714] = 158,
	[64452993] = 159,
	[3518129739] = 161,
	[1756515560] = 162,
	[613576834] = 163,
	[2907115636] = 166,
	[704614587] = 167,
	[4095769605] = 168,
	[1287813774] = 169,
	[173700402] = 170,
	[2935666925] = 171,
	[1402324395] = 172,
	[2967958966] = 175,
	[2376100673] = 176,
	[1880841699] = 177,
	[3097518982] = 178,
	[1410716278] = 179,
	[2775504289] = 180,
	[2045259315] = 182,
	[1185605605] = 183,
	[2496477487] = 184,
	[1532658339] = 185,
	[3949867457] = 186,
	[1042599909] = 187,
	[3741598714] = 188,
	[695315868] = 189,
	[2426755384] = 190,
	[3158319222] = 192,
	[4270844529] = 193,
	[2595841785] = 194,
	[809329387] = 195,
	[3052191336] = 196,
	[611895890] = 197,
	[2360671838] = 198,
	[2841994037] = 199,
	[1679804808] = 200,
	[2130373781] = 201,
	[1062857637] = 202,
	[2956126909] = 203,
	[3124768132] = 204,
	[3024430688] = 205,
	[1945165076] = 206,
	[2721414608] = 207,
	[1994490881] = 208,
	[447169244] = 209,
	[2878013107] = 210,
	[3548170009] = 211,
	[1189891220] = 213,
	[384889808] = 214,
	[2386221430] = 215,
	[3174645763] = 216,
	[3376804076] = 218,
	[2483443650] = 219,
	[2317727347] = 220,
	[4244847488] = 221,
	[3077479252] = 222,
	[607526840] = 224,
	[3873510562] = 225,
	[1322418203] = 226,
	[3099059536] = 227,
	[2724087689] = 229,
	[651233942] = 230,
	[3835769820] = 231,
	[3624025195] = 233,
	[1696839013] = 234,
	[580093078] = 235,
	[3023105173] = 236,
}
local function sourceId(source)
	local h = 5381
	source = string.gsub(source, "\r", "")
	for i = 1, #source do h = (33*h + source:byte(i)) % 4294967296 end
	return known[h]
end

local failed = {
	["0"] = "Invalid asset ID",
	["187120161"] = "Access denied",
	["188608071"] = "Access denied",
	["247466897"] = "Archived",
	["247466938"] = "Archived",
	["263097421"] = "Access denied",
	["314002449"] = "Access denied",
	["1008576387"] = "Access denied",
	["2913172740"] = "Archived",
	["6076305675"] = "Access denied",
	["6416718586"] = "Access denied",
	["7267358842"] = "Access denied",
	["6385941565"] = "Access denied",
	["4503199855"] = "Access denied",
	["5253867009"] = "Access denied",
	["5753460942"] = "Archived",
	["5088463592"] = "Archived",
	["5288671641"] = "Access denied",
	["6256944154"] = "Archived",
	["5656824237"] = "Access denied",
	["6390925302"] = "Archived",
	["5708771274"] = "Access denied",
}
local function mute(sound, note)
	local id = sound.SoundId:match("%d+")
	if not id or not failed[id] then return end
	sound:SetAttribute("OriginalSoundId", sound.SoundId)
	sound:SetAttribute("OriginalPlaying", sound.Playing)
	sound:SetAttribute("SoundFailure", failed[id])
	sound.Playing = false
	sound.SoundId = ""
	note("muted")
end

local curves = { [148]=true,[162]=true,[163]=true,[167]=true,[168]=true,[179]=true,[184]=true,
	[185]=true,[193]=true,[203]=true,[213]=true,[219]=true,[220]=true,[224]=true,[230]=true,[231]=true,[236]=true }
local horns = { [48]={1,6},[152]={50,70},[155]={40,60},[166]={70,100},[218]={80,100},[227]={50,60},[234]={1,6} }

local cabGuiSource = [====[--SPACEK531
MAX_THROTTLE = 8
task.wait(.1)
script.Parent.Visible = true
player = game.Players.LocalPlayer
mouse = player:GetMouse()
TrainId = 0
local ref = script.Parent:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local Seat = ref.Value
if not Seat then script.Parent.Parent:Destroy() return end
TrainObj = Seat.Parent
ButtonLock = false
Reverser = 0
Throttle = 0
Brakef = 1
GuiName = script.Parent.TrainName
Th = script.Parent.NumberFrame
Rv = script.Parent.ReverserFrame
ImpButtons = {script.Parent.RevDn, script.Parent.RevUp, script.Parent.ThrDn, script.Parent.ThrUp}
BrakeBt = script.Parent.BrakeFrame.Frame
Needle = script.Parent.SpedometerFrame.Needle
CamToggle = false
CamBtn = script.Parent.CamToggle
CamBrick = TrainObj:FindFirstChild("Camera")
Camera = workspace.CurrentCamera
if not CamBrick then
	CamBtn:Destroy()
	CamBtn = nil
end


--APPLY GUI CHANGES
function watdo()
	Th.Frame:TweenPosition(UDim2.new(0,0,0,-322+Throttle*40),"Out", "Quad",0.3,true)
	Rv.Frame:TweenPosition(UDim2.new(0,0,0,-41+Reverser*40),"Out", "Quad",0.3,true)
	for _,i in pairs (ImpButtons) do
		if string.sub(i.Name,1,3) == "Rev" then
			if not ButtonLock then
				if Throttle == 0 then
					if string.sub(i.Name,4,5) == "Up" then
						i.BorderColor3 = Reverser > 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					else
						i.BorderColor3 = Reverser < 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					end
				else
					i.BorderColor3 = Color3.new(0.3,0.3,0.3)
				end
			else
				i.BorderColor3 =Color3.new(0.3,0.3,0.3)
			end
		else
			if not ButtonLock then
				if Reverser ~= 0 then
					if string.sub(i.Name,4,5) == "Up" then
						i.BorderColor3 = Throttle == 8 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					else
						i.BorderColor3 = Throttle == 0 and Color3.new(0.3,0.3,0.3) or Color3.new(1,0,0)
					end
				else
					i.BorderColor3 = Color3.new(0.3,0.3,0.3)
				end
			else
				i.BorderColor3 =Color3.new(0.3,0.3,0.3)
			end
		end
	end
	sendpacket()
end


--GET GUI BUTTONS
for _,i in pairs(ImpButtons) do
	i.MouseButton1Down:Connect(function()
		if not ButtonLock then
			if string.sub(i.Name,1,3) == "Rev" and Throttle == 0 then
				Reverser = string.sub(i.Name,4,5) == "Up" and Reverser+1 or Reverser-1
				if math.abs(Reverser) > 1 then
					Reverser = Reverser > 0 and 1 or -1
				end
				if Reverser == 0 then
					Throttle = 0
				end
				watdo()
			elseif string.sub(i.Name,1,3) == "Thr" and Reverser ~= 0 then
				Throttle = string.sub(i.Name,4,5) == "Up" and Throttle+1 or Throttle-1
				if math.abs(Throttle-4) > 4 then
					Throttle = Throttle > 0 and 8 or 0
				end
				watdo()
			end
		end
	end)
end


--SEND THE NORMAL PACKET
function sendpacket()
	Seat.Controller:FireServer({["Th"] = Throttle/MAX_THROTTLE, ["Rev"] = Reverser, ["Br"]=Brakef})
end

BrakeBt:GetPropertyChangedSignal("Position"):Connect(function()
	local ypos = BrakeBt.Position.Y.Offset
	local tots = BrakeBt.Parent.Size.Y.Offset-BrakeBt.Size.Y.Offset
	if ypos < 0 or ypos > tots then
		ypos = ypos > 0 and tots or 0
	end
	BrakeBt.Position = UDim2.new(0,0,0,ypos)
	Brakef = if tots > 0 then math.clamp(1-ypos/tots,0,1) else 1
	sendpacket()
end)

function SwitchCamera(out)
	if out then
		Camera.CameraType = "Track"
		Camera.CameraSubject = CamBrick
	else
		Camera.CameraType = "Custom"
		Camera.CameraSubject = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	end
end
script.Parent.Destroying:Connect(function()
	if CamToggle then SwitchCamera(false) end
end)

if CamBtn then
	CamBtn.MouseButton1Down:Connect(function()
		CamToggle = not CamToggle
		SwitchCamera(CamToggle)
	end)
end
while script.Parent and Seat.Parent do
	task.wait(1/20)
	local angle = math.round(Seat.AssemblyLinearVelocity.Magnitude * 3.6) - 180
	if Needle.Rotation ~= angle then Needle.Rotation = angle end
end]====]
local whistleClient = [====[local gui = script.Parent
local ref = gui:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local seat = ref.Value
if not seat then gui:Destroy() return end
local remote = seat:WaitForChild("RemoteEvent")
local frame = gui:WaitForChild("Frame")
local button = frame:WaitForChild("Whistle")
local air = frame:WaitForChild("Air")
local key = gui:GetAttribute("WhistleKey")
local held

local function release()
	if not held then return end
	held = nil
	air.Visible = false
	remote:FireServer({[key] = false})
end

button.InputBegan:Connect(function(input)
	if held or (input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch) then return end
	held = input
	air.Visible = true
	remote:FireServer({[key] = true})
end)
game:GetService("UserInputService").InputEnded:Connect(function(input)
	if held == input then release() end
end)
game:GetService("UserInputService").WindowFocusReleased:Connect(release)
local speedometer = frame:FindFirstChild("Speedometer")
if speedometer then
	local needle = speedometer:WaitForChild("Needle")
	while gui.Parent and seat.Parent do
		local angle = math.round(math.abs(seat.CFrame:VectorToObjectSpace(seat.AssemblyLinearVelocity).Z) * 3.6) - 180
		if needle.Rotation ~= angle then needle.Rotation = angle end
		task.wait(1/20)
	end
end
]====]

local function convertScript(o, id, note)
	local p = o.Parent
	if not p or not o.Enabled then return end
	if id == 192 and p:IsA("BasePart") then
		p:AddTag("RailFestoon")
		note("bulbs")
	elseif id == 150 then
		local flag = p:FindFirstChild("Flag")
		local mesh = flag and flag:FindFirstChild("Mesh")
		if mesh and (mesh:IsA("SpecialMesh") or mesh:IsA("FileMesh")) then
			mesh:AddTag("RailPennant")
			note("pennants")
		else
			assert(#p:GetChildren()==1, "Unknown pennant")
			note("missingPennants")
		end
	elseif id == 209 or id == 210 or id == 214 then
		local model = p:FindFirstChild("Flag")
		if not model or not model:FindFirstChild("1") then return end
		for i = 1,16 do
			local frame = model:FindFirstChild(tostring(i))
			if frame then frame.Transparency = if i == 1 then 0 else 1 end
		end
		model:SetAttribute("FrameRate", if id == 214 then 25 else 30)
		model:AddTag("RouteFlag")
		note("flags")
	elseif curves[id] then
		local sound = p:FindFirstChild("Sound")
		assert(sound and sound:IsA("Sound") and p:IsA("BasePart"),o:GetFullName())
		local function curve(name)
			local divisor, offset = o.Source:match("seat%.Sound%."..name.."%s*=%s*speed%s*/%s*([%d%.]+)%s*%+?%s*([%-%d%.]*)")
			if divisor then
				assert(tonumber(divisor)>0)
				return Vector2.new(tonumber(divisor), tonumber(offset) or 0)
			end
		end
		local pitch, volume = curve("Pitch"), curve("Volume")
		assert(pitch and (volume or id==203), o:GetFullName())
		sound:SetAttribute("PitchCurve",pitch)
		sound:SetAttribute("VolumeCurve",volume)
		sound.Playing=false
		sound:AddTag("RailRolling")
		note("rolling")
	elseif id == 180 or id == 186 then
		p:SetAttribute("SpeedThreshold",p.maxspeed.Value)
		p:SetAttribute("AboveThreshold",id==180)
		p:AddTag("RailSteam")
		note("speedSteam")
	elseif id == 82 or id == 111 or id == 83 or id == 190 then
		if not p:FindFirstChild("RopeConstraint") then
			assert(p:FindFirstAncestor('SRC Vintage Set "Rutland 9194" Boxcar'),o:GetFullName())
			o.Enabled = false
			o:SetAttribute("MissingRope",true)
			note("missingRopeScript")
			return
		end
		assert(p:FindFirstChild("Attachment") and p:FindFirstChild("ClickDetector"),o:GetFullName())
		p:SetAttribute("StockCoupler",true)
		note("couplingScripts")
	elseif id == 106 or id == 229 then
		assert(p.Name=="Delete" and p:FindFirstChild("ClickDetector"))
		p:SetAttribute("DeleteLevels",if id==229 then 2 else 1)
		note("deleteButtons")
	elseif id == 161 and p:IsA("UnionOperation") and not p:FindFirstChild("CL")
		and p.Parent:FindFirstChild("CL") and p.Parent:FindFirstChild("Weld") then
		note("duplicateClanger")
	elseif id == 153 then
		assert(p:IsA("VehicleSeat") and p:FindFirstChild("Controller") and p.Parent:FindFirstChild("GOING",true))
		assert(not p:FindFirstChild("Car"))
		local gui = o.Car
		gui.Frame.LocalScript.Source = cabGuiSource
		gui.Parent = p
		p:SetAttribute("StockCab",true)
		note("cab")
	elseif id == 157 then
		assert(p:IsA("VehicleSeat") and p.Name=="GOING")
		note("brokenProxy")
	elseif id == 171 or id == 195 then
		assert(p.Name=="Drive" and p:IsA("VehicleSeat"))
		p:SetAttribute("StockBell",if id==171 then "Horns" else "Bell")
		note("bells")
	elseif horns[id] then
		local gui = o.TrainGui
		local range = horns[id]
		local key = if id==155 then "Whistle2" else "Whistle"
		gui.Name = "Stock"..key
		gui:SetAttribute("Ramp",Vector2.new(range[1],range[2]))
		gui:SetAttribute("WhistleKey",key)
		gui.LocalScript.Source = whistleClient
		gui.ParentManaging:Destroy()
		gui.Parent = p
		note("whistles")
	elseif (id == 204 or id == 206 or id == 207) and not o.Value.Value then
		-- Six orphaned inputs per 611 variant. The functional chuff sensors have their own targets.
		o.Enabled=false
		o:SetAttribute("MissingEmitter",true)
		note("orphanChuff")
		return
	elseif id == 225 then
		o.Source = [[local emitter = script.Parent
local function pulse()
	if not emitter.Enabled then return end
	local length = math.min(emitter.Lengthofpuff.Value, emitter.LengthBetweenChuffs.Value)
	task.delay(math.max(0, length), function()
		if emitter.Parent then emitter.Enabled = false end
	end)
end
emitter:GetPropertyChangedSignal("Enabled"):Connect(pulse)
pulse()]]
		note("pulses")
		return
	else
		return
	end
	o:Destroy()
	note("removedScripts")
end

local function removeIncomplete(model, note)
	local linked = {}
	for _,o in model:GetDescendants() do
		if o:IsA("ObjectValue") and o.Value then linked[o.Value]=true end
	end
	for _,o in model:GetDescendants() do
		if (o:IsA("WeldConstraint") or o:IsA("ManualWeld") or o:IsA("Weld"))
			and (not o.Part0 or not o.Part1) and not linked[o] and #o:GetChildren()==0
			and not next(o:GetAttributes()) and #o:GetTags()==0
			and (o.Name=="Weld" or o.Name=="Part-to-Part Strong Joint" or o.Name=="WeldConstraint" or o.Name=="BTWeld") then
			o:Destroy()
			note("incompleteRemoved")
		end
	end
end
-- Preserve the original NWSpacek assembly hierarchy. Legacy axles still use surface joints.
local function bakeHinges(o, note)
	local vehicle = o.Parent
	local config = vehicle:FindFirstChild("VehicleSeat2 Configuration")
	assert(config and config.DriverSeat)
	local variant = sourceId(o.VehicleSeat2Module.Source)
	assert(variant==100 or variant==149 or variant==182 or variant==215)
	local map
	if variant==215 then
		assert(sourceId(o.ConstraintFunctions.Source)==216)
		map = require(o.ConstraintFunctions)
	end
	local function hinge(anchor, handle)
		if not handle then return end
		if map then
			if map[anchor.Name] then map[anchor.Name](anchor,handle) note("specialConstraints") end
			return
		end
		if not anchor.Name:find("VS2Attachment",1,true) then return end
		local root = Instance.new("Attachment")
		root.Name = "VS2AttachmentRoot"
		root.Parent = handle
		root.WorldCFrame = anchor.WorldCFrame
		local h = Instance.new("HingeConstraint")
		h.Attachment0, h.Attachment1 = root, anchor
		if variant == 182 then h.MotorMaxAcceleration = 6 end
		if anchor.Name:find("Motor",1,true) and root.Axis.X^2 > 0.5 then
			h.ActuatorType = Enum.ActuatorType.Motor
			h.Name = "VS2Motor"
			note("powered")
		else
			h.Name = "VS2Hinge"
		end
		h.Parent = anchor.Parent
		note("hinges")
	end
	local function visit(group, previous)
		local handle = group:FindFirstChild("AHandle") or previous
		for _,child in group:GetChildren() do
			if child:IsA("BasePart") then
				for _,anchor in child:GetChildren() do
					if anchor:IsA("Attachment") then hinge(anchor, previous) end
				end
			elseif child:IsA("Model") then
				visit(child,handle)
			end
		end
	end
	assert(config.MakeJoints.Value)
	visit(vehicle)
	config.MakeJoints.Value = false
	config:SetAttribute("BakedHinges",true)
	if config.DriverSeat.Value then
		assert(config.DriverSeat.Value.Name=="GOING" and config.DriverSeat.Value:IsA("VehicleSeat"))
		assert(config.PerformServerSimulation.Value)
		config:SetAttribute("MotorVariant",variant)
	else
		note("unpowered")
	end
	o:Destroy()
	note("controllers")
end

local function getHandle(group)
	return group:FindFirstChild("AHandle") or group:FindFirstChildWhichIsA("BasePart")
end
local function ignore(id)
	if id==118 then return "Coupler" elseif id==187 then return " " end
end
local function weldRoots(model, scripts, note)
	local owners = {}
	for o,id in scripts do
		if id~=78 and id~=118 and id~=187 and id~=211 then continue end
		local skip=ignore(id)
		local function visit(group)
			owners[group] = getHandle(group) or false
			for _,sub in group:GetChildren() do
				if sub:IsA("Model") and sub.Name~=skip then visit(sub) end
			end
		end
		if o.Enabled then visit(o.Parent) end
	end
	return owners
end
local function describeWelds(o,id,note)
	local group = o.Parent
	assert(group:IsA("Model") and not group:GetAttribute("StockWeldRecipe"),group:GetFullName())
	group:SetAttribute("StockWeldRecipe",id)
	if id~=78 then group:SetAttribute("BakedSurfaceAxles",true) note("surfaceGroups") end
	local function anchor(model)
		for _,p in model:GetChildren() do
			if p:IsA("BasePart") then
				if not p.Anchored then p.Anchored=true note("anchorAtSpawn") end
			elseif p:IsA("Model") then
				anchor(p)
			end
		end
	end
	anchor(group)
	o:Destroy()
	note("weldScripts")
end
-- Create surface axles from the untouched contact geometry before adding rigid welds.
local function surfaceRig(model,scripts,note)
	local legacy={}
	for o,id in scripts do
		if (id==118 or id==187 or id==211) and o.Enabled then
			table.insert(legacy,o.Parent)
		end
	end
	if #legacy==0 then return end
	local temporary=Instance.new("WorldModel")
	temporary.Name="StockSurfaceBake"
	temporary.Parent=game.ServerStorage.FleetWork
	local ok,err=pcall(function()
		model.Parent=temporary
		for _,g in legacy do g:MakeJoints() end
		for _,o in model:GetDescendants() do if o:IsA("Rotate") then note("rotate") end end
	end)
	model.Parent=nil
	temporary:Destroy()
	assert(ok,err)
end

-- Only exclude contact between the tender's own hull and its eight wheel cylinders.
local function isolateTender(tender)
	local body
	for _,o in tender:GetChildren() do
		if o:IsA("UnionOperation") and o.CanCollide and o.Size.Magnitude>45 then
			assert(not body)
			body=o
		end
	end
	assert(body)
	local count=0
	for _,g in tender:GetChildren() do
		if g.Name~="6 Wheeled Passenger Tender Truck W/Connector" then continue end
		for _,p in g:GetChildren() do
			if p.Name=="Collider" and p:IsA("BasePart") and p.CanCollide then
				local link=Instance.new("NoCollisionConstraint")
				link.Part0,link.Part1=body,p
				link.Name="TruckClearance"
				link.Parent=p
				count+=1
			end
		end
	end
	assert(count==8,tostring(count))
end
local function placeTender(tender)
	-- Match the swivel centers and align the two guide pairs with the left berth.
	tender:PivotTo(tender:GetPivot()+Vector3.new(0,-0.134,0.306))
	for _,g in tender:GetChildren() do
		if g.Name=="6 Wheeled Passenger Tender Truck W/Connector" then
			g:PivotTo(g:GetPivot()+Vector3.new(0,-0.101,-0.077))
		end
	end
	isolateTender(tender)
end
-- The two J variants share the same left berth. The saved snow model starts 0.7 studs higher.
local function alignJ(model, note)
	if model.Name ~= "N&W Class J #611" and model.Name ~= "N&W Class J #611 Snow" then return end
	assert(model.Track.Value=="Left")
	local drive = model:FindFirstChild("Drive",true)
	local dy = if model.Name == "N&W Class J #611 Snow" then -0.265 else 0.435
	assert(math.abs((drive.Position.Y+dy)-12.98672)<0.001 and math.abs(drive.Position.Z+42.87358)<0.001)
	local delta=Vector3.new(0,dy,-0.11)
	model:PivotTo(model:GetPivot()+delta)
	model:SetAttribute("BerthCorrection",delta)
	placeTender(model.Model.Model)
	note("truckClearance",8)
	note("aligned")
end

-- Additional fixes that depend on the actual selected stock and its existing components.
local function isolatePRR(m)
	local chassis=m["7002"].Locomotive
	local body
	for _,p in chassis:GetChildren() do
		if p:IsA("UnionOperation") and p.CanCollide and (p.Size-Vector3.new(46.1,7.57,5.4)).Magnitude<0.02 then
			assert(not body)
			body=p
		end
	end
	assert(body,"Missing 1902 frame")
	local count=0
	for _,p in chassis:GetDescendants() do
		if p:IsA("Part") and p.Name=="Collider" and p.CanCollide and p.Position.X< -645
			and p.Position.X> -675 and (math.abs(p.Size.Y-9.1)<0.01 or math.abs(p.Size.Y-5.3)<0.01) then
			local pair=Instance.new("NoCollisionConstraint")
			pair.Name="WheelClearance"
			pair.Part0,pair.Part1=body,p
			pair.Parent=p
			count+=1
		end
	end
	assert(count==6,tostring(count))
end

-- Start each Half Hourly car over the actual two rail heads at Station 2.
-- Keep car length, joints, coupler geometry, wheel size and friction intact.
local function seatHalfHourly(model, note)
	assert(model.Name=="Half Hourly Coaches" and model:GetAttribute("StockId")=="stock-026")
	local offsets={}
	for _,car in model:GetChildren() do
		if not car:IsA("Model") then continue end
		assert(not car:GetAttribute("StationOffset"))
		local count,y,z,r=0,0,0,0
		for _,p in car:GetDescendants() do
			if p:IsA("BasePart") and p.Name=="Wheel Collide" then
				count+=1
				y+=p.Position.Y
				z+=p.Position.Z
				r+=p.Size.Y*0.5
			end
		end
		assert(count==8 or count==12)
		local delta=Vector3.new(0,1.3284+(r-y)/count,19.1548-z/count)
		assert(math.abs(delta.Y)<0.6 and math.abs(delta.Z)<0.2)
		table.insert(offsets,{car,delta})
	end
	assert(#offsets==7)
	for _,entry in offsets do
		local car,delta=entry[1],entry[2]
		car:PivotTo(car:GetPivot()+delta)
		car:SetAttribute("StationOffset",delta)
		note("stationCars")
	end
end

local function finishStock(m, note)
	assert(m:GetAttribute("StockBuild")==1 and not m:GetAttribute("SharedStockBindings"))
	local id=m:GetAttribute("StockId")
	if id=="stock-026" then seatHalfHourly(m,note) end
	if id=="stock-050" or id=="stock-051" or id=="stock-052" then
		assert(m.Track.Value=="Right" and (m.Name:match("^PRR 7002") or m.Name=="PRR 8063"))
		m.Track:SetAttribute("OriginalBerth",m.Track.Value)
		m.Track.Value="Left"
		note("berth")
		if id=="stock-050" then
			isolatePRR(m)
			local delta=Vector3.new(0,-0.175,-0.365)
			m:PivotTo(m:GetPivot()+delta)
			m:SetAttribute("BerthCorrection",delta)
			note("wheelClearance",6)
		end
	end
	for _,o in m:GetDescendants() do
		if o.ClassName~="Script" or not o.Enabled or not o.Parent then continue end
		local kind=sourceId(o.Source)
		local p=o.Parent
		if kind==151 then
			assert(p.Name=="Button" and p:FindFirstChildOfClass("ClickDetector") and p:IsA("BasePart"))
			p:SetAttribute("CylinderButton",true)
			o:Destroy()
			note("cylinderButtons")
		elseif kind==158 or kind==159 then
			assert(p.Name=="Clicker" and p.ClickDetector and p.Click:IsA("Sound"))
			p:SetAttribute("BellSwitch",true)
			o:Destroy()
			note("bellScripts")
		elseif kind==169 then
			assert(sourceId(o.ROBLOXInteraction.Source)==170)
			m:SetAttribute("UsesStockMouse",true)
			o:Destroy()
			note("mouseGivers")
		elseif kind==183 then
			local pass=o.GamePassId.Value
			assert((pass==12050469 or pass==12050582) and p.Name=="VIP Door" and p.CanTouch)
			p:SetAttribute("TicketPass",pass)
			p:AddTag("RailTicketDoor")
			o:Destroy()
			note("ticketDoors")
		elseif kind==60 then
			assert(o.Name=="(READ ME)")
			o.Enabled=false
			note("instructions")
		elseif kind==214 and not p:FindFirstChild("Flag") then
			o.Enabled=false
			o:SetAttribute("MissingFlag",true)
			note("absentFlags")
		elseif kind==114 and not p:FindFirstChild("Coupler") then
			assert(m.Name=="Powhatan Arrow")
			o.Enabled=false
			o:SetAttribute("MissingCoupler",true)
			note("absentCouplers")
		elseif kind==54 then
			local sound=p:FindFirstChild("Sound")
			assert(p:IsA("BasePart") and sound and sound:IsA("Sound"))
			sound:SetAttribute("PitchCurve",Vector2.new(80,0.2))
			sound:SetAttribute("VolumeCurve",Vector2.new(100,-0.01))
			sound.Playing=false
			sound:AddTag("RailRolling")
			o:Destroy()
			note("rolling")
		elseif kind==29 then
			-- Keep the original seat-weld listener, skip the runaway-wheel timer on wheel-less cars.
			local source,n=o.Source:gsub("while true do", "if #Wheels == 0 then return end\nwhile true do")
			assert(n==1)
			o.Source=source:gsub("wait%(2%)","task.wait(2)")
			note("wheelGuards")
		end
	end
	m:SetAttribute("SharedStockBindings",1)
end

-- Merge only plain rigid trim within a single welded parent. Keep all colliders, references and handles.
local Geometry = game:GetService("GeometryService")
local function protectedParts(model)
	local protected = {}
	if model.PrimaryPart then protected[model.PrimaryPart]=true end
	for _,o in model:GetDescendants() do
		if o:IsA("ObjectValue") and o.Value then protected[o.Value]=true
		elseif o:IsA("Model") and o.PrimaryPart then protected[o.PrimaryPart]=true
		elseif o:IsA("JointInstance") or o:IsA("WeldConstraint") then
			if o.Part0 then protected[o.Part0]=true end
			if o.Part1 then protected[o.Part1]=true end
		end
	end
	return protected
end

local function merge(batch, note)
	local first=batch[1]
	local total=0
	local largest=0
	local center=Vector3.zero
	for _,p in batch do
		local mass=p:GetMass()
		total+=mass
		center+=p.Position*mass
		largest=math.max(largest,p.Size.Magnitude)
	end
	local others=table.clone(batch)
	table.remove(others,1)
	local ok, result=pcall(Geometry.UnionAsync,Geometry,first,others,{
		SplitApart=false, RenderFidelity=Enum.RenderFidelity.Automatic, CollisionFidelity=Enum.CollisionFidelity.Box,
	})
	if not ok or #result~=1 then
		if ok then for _,piece in result do piece:Destroy() end end
		note("csgSkipped")
		return
	end
	local part=result[1]
	part.UsePartColor=true
	part.Color=first.Color
	part.Material=first.Material
	part.MaterialVariant=first.MaterialVariant
	part.Reflectance=first.Reflectance
	part.Name="Part"
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.Anchored=first.Anchored
	part.CastShadow=first.CastShadow and largest>1.6
	part.Massless=first.Massless
	part.CollisionGroup=first.CollisionGroup
	local props=part.CurrentPhysicalProperties
	local density=total * props.Density / part:GetMass()
	if not (density>=0.01 and density<=100) or part.TriangleCount>math.min(13500, #batch * 12) or part.TriangleCount<4
		or (part.Position-center/total).Magnitude > part.Size.Magnitude*0.62+0.1 then
		part:Destroy() note("csgSkipped") return
	end
	part.CustomPhysicalProperties=PhysicalProperties.new(density,props.Friction,props.Elasticity,props.FrictionWeight,props.ElasticityWeight)
	if math.abs(total-part:GetMass())>0.0001*total then part:Destroy() note("massGuard") return end
	if largest<4.5 then part:SetAttribute("DetailSize",largest) end
	part.Parent=first.Parent
	for _,p in batch do p:Destroy() end
	note("unions")
	note("unionTriangles",part.TriangleCount)
	note("mergedParts",#batch-1)
end

local function simplify(model,owners,protected,mode,note)
	if mode==0 then return end
	local function bucket(v)
		if v<0.7 then return 1 elseif v<1.6 then return 2 elseif v<2.8 then return 3 elseif v<4.5 then return 4 end
		return 5
	end
	for group,handle in owners do
		if not handle or group.Name=="Coupler" or group.Name=="Face" then continue end
		local bins={}
		for _,p in group:GetChildren() do
			if p==handle or protected[p] or p.ClassName~="Part" or p.Name~="Part" or not p.Anchored
				or p.CanCollide or p.Transparency~=0 or #p:GetChildren()>0 or #p:GetTags()>0
				or next(p:GetAttributes()) or p.Size.Magnitude>14 then continue end
			if p.TopSurface.Value>4 or p.BottomSurface.Value>4 or p.RightSurface.Value>4
				or p.LeftSurface.Value>4 or p.FrontSurface.Value>4 or p.BackSurface.Value>4 then continue end
			if p.Shape~=Enum.PartType.Block and (mode<2 or p.Shape~=Enum.PartType.Cylinder) then continue end
			local key=table.concat({p.Color:ToHex(),p.Material.Name,p.MaterialVariant,tostring(p.Reflectance),
				tostring(p.CastShadow),tostring(p.Massless),p.CollisionGroup,p.Shape.Name,tostring(bucket(p.Size.Magnitude))},"/")
			local list=bins[key] or {}
			table.insert(list,p) bins[key]=list
		end
		for _,list in bins do
			if #list<16 then continue end
			local function split(items)
				local low,high=items[1].Position,items[1].Position
				for _,p in items do low=low:Min(p.Position) high=high:Max(p.Position) end
				local delta=high-low
				local axis=if delta.X>=delta.Y and delta.X>=delta.Z then "X" elseif delta.Y>=delta.Z then "Y" else "Z"
				if #items<=48 and delta[axis]<=18 then
					if #items>=16 then merge(items,note) end
					return
				end
				if #items<16 then return end
				table.sort(items,function(a,b) return a.Position[axis]<b.Position[axis] end)
				local middle=math.floor(#items/2)
				split(table.move(items,1,middle,1,{}))
				split(table.move(items,middle+1,#items,1,{}))
			end
			split(list)
		end
	end
end


local function trimPhysics(owners,protected,note)
	for group,handle in owners do
		local allowed=group.Name=="Locomotive" or group.Name=="ex. GW 90" or group.Name=="ex. GTW E12"
		if not allowed or not handle or handle.Name~="AHandle" or not group:FindFirstChild("Advanced Weld 2") then continue end
		for _,p in group:GetChildren() do
			if p.ClassName=="Part" and p.Name=="Part" and p.Shape==Enum.PartType.Cylinder
				and p.Anchored and p.CanCollide and p.Size.Magnitude<1.15 and p.Position.Y>5.5
				and not protected[p] and p.Transparency==0 and #p:GetChildren()==0
				and #p:GetTags()==0 and not next(p:GetAttributes())
				and p.TopSurface.Value<=4 and p.BottomSurface.Value<=4 and p.LeftSurface.Value<=4
				and p.RightSurface.Value<=4 and p.FrontSurface.Value<=4 and p.BackSurface.Value<=4 then
				p.CanCollide=false
				note("trimCollision")
			end
		end
	end
end

local function visualPart(p,protected,note)
	local cf = p:IsA("MeshPart") or p:IsA("PartOperation")
	if cf and not p:IsA("NegateOperation") and p.RenderFidelity==Enum.RenderFidelity.Precise then
		p.RenderFidelity=Enum.RenderFidelity.Automatic
		note("automatic")
	end
	local size=p:GetAttribute("DetailSize") or p.Size.Magnitude
	if p.CastShadow and (p.Transparency>=0.98 or size < 1.6) then
		p.CastShadow=false note("shadowless")
	end
	if p.CanCollide or protected[p] or (p.Name~="Part" and p.Name~="Union" and p.Name~="MeshPart"
		and p.Name~="CastleNut" and p.Name~="Bolt" and p.Name~="Rivet") then return end
	if #p:GetChildren()>0 or #p:GetTags()>0 then return end
	if p.CanTouch then p.CanTouch=false note("noTouch") end
	if p.CanQuery and size<1.6 then p.CanQuery=false note("noQuery") end
	if p.Transparency<0.95 and size<4.5 then p:AddTag("RailFineDetail") note("trim") end
end

local function visuals(model,protected,note)
	for _,o in model:GetDescendants() do
		if o:IsA("BasePart") then visualPart(o,protected,note)
		elseif o:IsA("Light") then
			if o.Shadows then
				if o:IsA("SpotLight") and o.Range>=25 then o:SetAttribute("NearShadows",true) end
				o.Shadows=false note("lightShadows")
			end
			o:SetAttribute("NearBrightness",o.Brightness)
			o:AddTag("RailDownlight")
			note("lights")
		elseif o:IsA("ParticleEmitter") and not protected[o] then
			local cap=if o.Name=="Fire" then 42 else 145
			if o.Rate>cap then
				o:SetAttribute("OriginalRate",tostring(o.Rate))
				o.Rate=cap
				note("capped")
			end
			o:SetAttribute("BaseRate",o.Rate)
			o:AddTag("RailSteam")
			note("particles")
		elseif o:IsA("Sound") then
			mute(o,note)
		end
	end
end


local Build = {}
function Build.apply(model,mode)
	assert(not game:GetService("RunService"):IsRunning() and game.PlaceId==5690559708)
	assert(model.Parent==nil and model:GetAttribute("StockId") and not model:GetAttribute("StockBuild"))
	local counts={}
	local function note(k,n) counts[k]=(counts[k] or 0)+(n or 1) end
	local scripts = {}
	local before,after=0,0
	local seats=0
	for _,o in model:GetDescendants() do
		if o:IsA("Script") then scripts[o]=sourceId(o.Source) or 0
		elseif o:IsA("BasePart") then
			before+=o:GetMass()
			if o:IsA("Seat") or o:IsA("VehicleSeat") then seats+=1 end
		end
	end
	surfaceRig(model,scripts,note)
	removeIncomplete(model,note)
	local protected=protectedParts(model)
	local owners=weldRoots(model,scripts,note)
	trimPhysics(owners,protected,note)
	simplify(model,owners,protected,mode,note)
	for o,id in scripts do
		if id==99 then bakeHinges(o,note)
		elseif o.Parent then convertScript(o,id,note) end
	end
	visuals(model,protected,note)
	for o,id in scripts do
		if id==78 or id==118 or id==187 or id==211 then describeWelds(o,id,note) end
	end
	alignJ(model,note)
	for _,o in model:GetDescendants() do
		if o:IsA("BasePart") then
			after+=o:GetMass()
			if o:IsA("Seat") or o:IsA("VehicleSeat") then seats-=1 end
			note("parts")
		elseif o:IsA("Script") and o.Enabled then note("scripts") end
	end
	assert(seats==0,"Seats changed")
	assert(math.abs(after-before)<math.max(0.0001*before,0.001),"Mass changed: "..before.." => "..after)
	model:SetAttribute("StockBuild",1)
	finishStock(model,note)
	return counts
end

return Build
