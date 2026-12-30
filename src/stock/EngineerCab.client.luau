-- Shared Engineer V2 cab for seated and remote operators.
local player = game.Players.LocalPlayer
script.Parent.Visible = true
local ref = script.Parent:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local Seat = if script.Parent.Parent:GetAttribute("RemoteCab") then script.Parent.Parent:WaitForChild("RemoteState",5) else ref.Value
if not Seat then script.Parent.Parent:Destroy() return end
local nameplate = Seat:GetAttribute("CabNameplate") or "Nº 90"
local railroad = Seat:GetAttribute("CabRailroad") or "S T R A S B U R G    /    90"
local diesel=Seat:GetAttribute("Diesel")
local replica=Seat:GetAttribute("RequiresHelper")
local tank=Seat:GetAttribute("TankEngine")
local refill=if tank then "Refill supplies" else "Refill tender"
local workingPSI=Seat:GetAttribute("WorkingPSI") or 200
local fullScale = Seat:GetAttribute("LightEngineMPH") or 50
local input = game:GetService("UserInputService")
local menu = game:GetService("GuiService")
local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local remote = script.Parent.Parent:GetAttribute("RemoteCab") == true
local fireman=script.Parent.Parent:GetAttribute("FiremanCab")==true
local crewSeat=if fireman then script.Parent.Parent:WaitForChild("CrewSeat").Value else Seat
local function active()
	return human and human.Health > 0 and script:IsDescendantOf(player.PlayerGui)
		and (remote or (human.SeatPart==crewSeat and Seat:IsDescendantOf(workspace)))
end
local Brakef=1
local CamToggle = false
local cabControls
local Camera = workspace.CurrentCamera
local cameraToggle = player.PlayerScripts:WaitForChild("EngineerView",5)
local function intent(name,value)
	if active() then Seat.Controller:FireServer({Action=name,Value=value}) end
end

local warning, warnUntil = "", 0
local function hint(message)
	warning, warnUntil = message, os.clock()+1.65
end
local held, nextRepeat
local function motionKeys()
	return not replica and not fireman and (not remote or (human~=nil and human.Sit and human.SeatPart~=nil))
end
local starts = {Fire=true,Blower=true,Pump=true,Drain=true}

local function guidance()
	if replica then
		return if Seat:GetAttribute("HelperConnected") then "TOWED   •   Use helper cab" else "HELPER REQUIRED"
	end
	if diesel then
		if Seat:GetAttribute("FuelEmpty") then return "OUT OF FUEL   •   Stop, set brakes, J to refuel","Fire" end
		if not Seat:GetAttribute("EngineRunning") then return "J   Start engine","Fire" end
		return string.format("Charging air   %d / 90 psi",Seat:GetAttribute("RearPipePSI") or 0)
	end
	local psi = Seat:GetAttribute("BoilerPSI") or 0
	if not Seat:GetAttribute("FireLit") then return "J   Light fire", "Fire" end
	if not Seat:GetAttribute("Blower") then
		if psi < 20 then return string.format("Warming boiler   %d / 20 psi",psi) end
		return "K   Open blower", "Blower"
	end
	if not Seat:GetAttribute("PumpOpen") then
		if psi < 70 then return string.format("Raising steam   %d / 70 psi",psi) end
		return "P   Start air pump", "Pump"
	end
	local target=Seat:GetAttribute("ReadyPSI") or 160
	if psi < target then return string.format("Raising steam   %d / %d psi",psi,target) end
	local air=Seat:GetAttribute("AirPSI") or 0
	if air<90 then return string.format("Charging air   %d / 90 psi",air) end
	return string.format("Rear pipe   %d / 90 psi",Seat:GetAttribute("RearPipePSI") or 0)
end
local function blocked()
	if Seat:GetAttribute("Emergency") then hint(if not motionKeys() then "Stop, then release brake" else "Stop, then W to reset") return true end
	if (Seat:GetAttribute("Independent") or 0)>0 then hint("T   Release engine brake") return true end
	if (Seat:GetAttribute("Brake") or 0)>0 then hint(if not motionKeys() then "Release train brake" else "W   Release train brake") return true end
	if Seat:GetAttribute("PowerLocked") then hint("Brake pipe recharging") return true end
	return false
end
local function action(name)
	if not active() then return end
	if fireman and name~="View" and name~="Fire" and name~="Blower" and name~="Pump" then return end
	if name=="View" then
		if remote then hint("Sit in the cab to use C") return end
		if not CamToggle and (player:GetAttribute("RailFreecamActive") or not workspace.CurrentCamera
			or workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable) then return end
		CamToggle=not CamToggle
		if cameraToggle then cameraToggle:Fire(crewSeat,CamToggle) end
		if cabControls then cabControls(CamToggle) end
		if CamToggle then hint(if cabControls then "Drag a lever   •   Right-drag to look" else "Right-drag to look   •   C to exit") end
		return
	end
	if replica then return end
	if starts[name] then
		if diesel and name=="Fire" and Seat:GetAttribute("FuelEmpty") then name="Refill" end
		Seat.Controller:FireServer({Start=name})
		return
	end
	if not Seat:GetAttribute("Ready") then return end
	if Seat:GetAttribute("Parking") and name~="Emergency" then held=nil return end
	if name=="RevUp" or name=="RevDn" then
		if (Seat:GetAttribute("Regulator") or 0)~=0 then hint("Close throttle first") return end
		if (if remote then Seat:GetAttribute("Speed") or 0 else math.abs(Seat:GetAttribute("RailSpeed") or Seat.AssemblyLinearVelocity.Magnitude))>.65 then hint("Stop to shift") return end
	elseif name=="BlendUp" and Seat:GetAttribute("Emergency") then
		-- A fresh press after stopping is required. Never auto-power out of a dump.
		if not held then intent("Release") end
		held=nil
		return
	elseif name=="ThrUp" or (name=="BlendUp" and (Seat:GetAttribute("Brake") or 0)==0) then
		if blocked() then return end
		if (Seat:GetAttribute("Direction") or 0)==0 then hint("Choose E or Q to move") return end
	elseif name=="Apply" or name=="Emergency" then held=nil end
	warnUntil=0
	intent(name)
end

local map = {[Enum.KeyCode.Q]="RevDn", [Enum.KeyCode.E]="RevUp"}

map[Enum.KeyCode.X] = "Sand"
map[Enum.KeyCode.J],map[Enum.KeyCode.K],map[Enum.KeyCode.P],map[Enum.KeyCode.V] = "Fire","Blower","Pump","Drain"
map[Enum.KeyCode.C]="View"
map[Enum.KeyCode.Z] = "Emergency"
local function clear() held = nil end
local function motionStart(key)
	held=nil
	action(map[key])
	if not Seat:GetAttribute("Emergency") and Seat:GetAttribute("Ready") and not Seat:GetAttribute("Parking") then
		held,nextRepeat=key,os.clock()+.43
	end
end
local bindings = {
	input.InputBegan:Connect(function(key, processed)
		local name = map[key.KeyCode]
		local motion = name=="BlendUp" or name=="BlendDown"
		if not name or processed or menu.MenuIsOpen or input:GetFocusedTextBox() or not active() then return end
		if motion then motionStart(key.KeyCode) else action(name) end
	end),
	input.InputEnded:Connect(function(key) if key.KeyCode == held then clear() end end),
	input.WindowFocusReleased:Connect(clear),
	input.TextBoxFocused:Connect(clear),
	menu.MenuOpened:Connect(clear),
}
local function unbind()
	if cameraToggle and CamToggle then cameraToggle:Fire(crewSeat,false) end
	if cabControls then cabControls(false) end
	clear()
	for _,connection in bindings do connection:Disconnect() end
end
script.Destroying:Connect(unbind)
-- The cab can be operated with mouse, touch or the existing driving keys.
local root = script.Parent
for _,o in root:GetChildren() do if o:IsA("GuiObject") then o.Visible = false end end
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local ink,iron,panel = rgb(13,24,23),rgb(28,48,44),rgb(43,66,59)
local brass,ivory,quiet = rgb(238,191,112),rgb(249,239,206),rgb(173,198,181)
local red,water = rgb(172,55,36),rgb(98,204,205)
local function shape(o,radius,stroke)
	if radius then
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(0,radius)
		corner.Parent=o
	end
	if stroke then
		local rim=Instance.new("UIStroke")
		rim.Color=stroke
		rim.Parent=o
	end
	return o
end
local function place(o,x,y,w,h)
	o.Position,o.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
end
local function box(at,name,x,y,w,h,color,radius,stroke)
	local o=Instance.new("Frame")
	o.Name,o.BackgroundColor3,o.BorderSizePixel=name,color or ink,0
	place(o,x,y,w,h)
	o.ZIndex=at.ZIndex+1
	o.Parent=at
	return shape(o,radius,stroke)
end
local function text(at,name,caption,x,y,w,h,size,color,button)
	local o=Instance.new(if button then "TextButton" else "TextLabel")
	place(o,x,y,w,h)
	o.Name,o.Text,o.TextColor3=name,caption,color or ivory
	o.TextSize,o.Font=size,Enum.Font.GothamMedium
	o.BorderSizePixel,o.BackgroundTransparency,o.BackgroundColor3=0,if button then 0 else 1,panel
	o.ZIndex=at.ZIndex+1
	o.Parent=at
	if button then shape(o,5) end
	return o
end
-- Split a shortcut from its caption without shrinking the button's hit area.
local function keycap(btn,caption)
	local key,label=caption:match("^([A-Z])%s+(.+)$")
	if not key then return end
	-- Use the same three-pixel reveal on all three exposed edges.
	local height=btn.Size.Y.Offset
	local inset=3
	local size=height-inset*2
	local chip=Instance.new("TextLabel")
	chip.Name="Key"
	chip.Position=UDim2.fromOffset(inset,inset)
	chip.Size=UDim2.new(0,size,1,-2*inset)
	chip.Text,chip.Font,chip.TextSize=key,Enum.Font.GothamBold,math.clamp(math.round(size*.54),10,14)
	chip.TextColor3=Color3.fromRGB(255,235,191)
	chip.BackgroundColor3=Color3.fromRGB(14,23,24)
	chip.BorderSizePixel,chip.ZIndex=0,btn.ZIndex+1
	Instance.new("UICorner",chip).CornerRadius=UDim.new(0,3)
	chip.Parent=btn
	local name=Instance.new("TextLabel")
	name.Name="Caption"
	name.BackgroundTransparency,name.ZIndex=1,chip.ZIndex
	name.Position=UDim2.fromOffset(height-1,0)
	name.Size=UDim2.new(1,-height-1,1,0)
	name.Text,name.Font,name.TextColor3=label,btn.Font,btn.TextColor3
	name.TextScaled=true
	Instance.new("UITextSizeConstraint",name).MaxTextSize=if height<26 then 14 elseif height<30 then 11 else 12
	name.Parent=btn
	btn.Text=""
end
local function button(at,name,caption,x,y,w,h,callback)
	local o=text(at,name,caption,x,y,w,h,12,ivory,true)
	keycap(o,caption)
	if callback then o.Activated:Connect(callback) end
	return o
end
local function attr(k,fallback)
	local v=Seat:GetAttribute(k)
	return if v==nil then fallback else v
end
local function aux(k,v)
	if active() then Seat.Controller:FireServer({Start=k,Value=v}) end
end
root.Style=Enum.FrameStyle.Custom
local gui=root.Parent
local rim,shadow,copper=rgb(180,142,80),rgb(10,16,18),rgb(232,123,86)
local function shade(obj,top,base)
	local g=Instance.new("UIGradient")
	g.Rotation=90
	g.Color=ColorSequence.new(top,base)
	g.Parent=obj
end
local function plate(o)
	o.BackgroundTransparency,o.BackgroundColor3,o.BorderSizePixel=.08,rgb(32,45,46),0
	shape(o,11,rim)
	shade(o,Color3.new(1,1,1),rgb(99,105,111))
	o.AnchorPoint=Vector2.new(.5,1)
	Instance.new("UIScale",o)
	for _,x in {0,1} do
		for _,y in {0,1} do
			local bolt=box(o,"Stud",0,0,5,5,rim,4)
			bolt.Position=UDim2.new(x,if x==1 then -11 else 6,y,if y==1 then -11 else 6)
			shade(bolt,Color3.new(1,1,1),rgb(113,101,78))
			box(bolt,"Slot",1,2,3,1,ink).Rotation=if x==y then 35 else -35
		end
	end
end
local function unit(name,w,h)
	local item=Instance.new("Frame")
	item.Name=name
	item.Size=UDim2.fromOffset(w,h)
	item.Parent=gui
	plate(item)
	return item
end
local function line(at,x,y,w)
	box(at,"Rule",x,y,w,1,rim).BackgroundTransparency=.62
end
local function light(at,name,x,y)
	local glow=box(at,name.."Glow",x-3,y-3,14,14,brass,8)
	glow.BackgroundTransparency=1
	local bulb=box(glow,name,3,3,8,8,quiet,5,shadow)
	return function(on,color,alpha)
		bulb.BackgroundColor3=if on then color else rgb(66,77,75)
		glow.BackgroundColor3=color
		glow.BackgroundTransparency=if on then alpha or .82 else 1
	end
end
plate(root)
root.Size=UDim2.fromOffset(386,86)
local lighting765=attr("Lighting765",false)
local eng=unit("Driver",234,if lighting765 then 252 else 220)
local instruments=unit("Steam",234,250)
local fire=unit("Fireman",338,229)
local running=unit("RunningGear",234,250)
running.Visible=false
local tray=unit("Quick",if remote then 234 else 206,46)
local minimal=false
fire.Visible=fireman
local function resize()
	local v=Camera.ViewportSize
	local tall=v.X<690 and v.Y>v.X
	local margin=if v.Y<530 then 51 else 70
	local f=math.clamp(math.min(v.X/(if tall then 516 else 942),(v.Y-margin-52)/306),.25,1.06)
	local center=math.min(1.06,(v.X-20)/386,if tall then 1 else f)
	local pad=math.max(9,math.floor(20*f))
	local base=margin+(if tall then math.ceil(96*center) else 0)
	for _,o in {eng,instruments,fire,tray,running} do o.UIScale.Scale=f end
	root.UIScale.Scale=center
	root.Position=UDim2.new(.5,0,1,-margin)
	eng.Position=UDim2.new(0,pad+117*f,1,-base)
	instruments.Position=UDim2.new(1,-pad-117*f,1,-base)
	running.Position=instruments.Position
	tray.Position=UDim2.new(1,-pad-tray.Size.X.Offset*.5*f,1,-base)
	local fireScale=if tall then f else math.min(f,(v.X/2-pad-193*center-8)/338)
	fire.UIScale.Scale=math.max(.2,fireScale)
	fire.Position=UDim2.new(1,-pad-169*fire.UIScale.Scale,1,-base)
	eng.Visible=not replica and not minimal and not (tall and fire.Visible)
	instruments.Visible=not minimal and not fire.Visible and not running.Visible
	tray.Visible=minimal
	if fireman then
		eng.Visible,tray.Visible,running.Visible=false,false,false
		fire.Visible,instruments.Visible=not minimal,not minimal
		instruments.Position=UDim2.new(0,pad+117*f,1,-base)
		if v.X<830 then
			local scale=math.clamp(math.min((v.X-20)/338,(v.Y-margin-110)/495),.25,1)
			fire.UIScale.Scale,instruments.UIScale.Scale=scale,scale
			local bottom=margin+90*center
			fire.Position=UDim2.new(.5,0,1,-bottom)
			instruments.Position=UDim2.new(.5,0,1,-bottom-237*scale)
		end
	end
end
resize()
table.insert(bindings,Camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
local function viewAction()
	if remote then
		Seat.Controller:FireServer("Deselect")
	else action("View") end
end
local view=button(instruments,"View",if remote then "Deselect" else "C   Cab view",122,206,99,32,viewAction)
local quickView=button(tray,"View",if remote then "Deselect" else "C   Cab view",107,8,87,30,viewAction)
button(tray,"Emergency","Z   E-brake",12,8,90,30,function() action("Emergency") end).BackgroundColor3=red
local title=text(root,"Nameplate",nameplate,10,6,84,20,16,brass)
title.Font=Enum.Font.Garamond
title.TextScaled=true
Instance.new("UITextSizeConstraint",title).MaxTextSize=16
local speedNow=text(root,"MPH","0.0",6,23,94,36,30,ivory)
speedNow.Font=Enum.Font.GothamBold
text(root,"Unit","M P H",10,60,84,16,10,quiet)
box(root,"Divider",101,12,1,62,rim).BackgroundTransparency=.55
local status=text(root,"Status","",114,7,218,23,13,brass)
status.TextXAlignment=Enum.TextXAlignment.Left
status.TextScaled=true
Instance.new("UITextSizeConstraint",status).MaxTextSize=13
status.Font=Enum.Font.GothamBold
local fold=button(root,"Fold","U  −",335,7,37,23)
fold.TextSize=11
local scaleBar=box(root,"SpeedScale",118,37,246,7,shadow,3)
local speedFill=box(scaleBar,"Speed",0,0,0,7,brass,3)
shade(speedFill,Color3.new(1,1,1),rgb(224,159,90))
local marker=box(scaleBar,"Pointer",0,-3,3,13,ivory,1)
local stopLine=box(scaleBar,"Limit",245,-2,2,11,copper,1)
do
	local divisions=if fullScale==80 then 20 else 25
	local labels={}
	for i=0,divisions do
		local x=math.round(i*246/divisions)
		box(scaleBar,"Tick",x,9,1,if i%5==0 then 7 else 3,if i%5==0 then brass else quiet)
		if i%5==0 then labels[i]=text(scaleBar,"Graduation","",x-13,16,26,12,10,quiet) end
	end
	local function rescale()
		fullScale=attr("LightEngineMPH",50)
		for i,label in labels do label.Text=tostring(math.round(i*fullScale/divisions*10)/10) end
	end
	rescale()
	table.insert(bindings,Seat:GetAttributeChangedSignal("LightEngineMPH"):Connect(rescale))
end
local loadText=text(root,"Consist","",108,65,266,16,10,quiet)
local dragging
local function showFire(v)
	dragging=nil
	fire.Visible=v
	resize()
end
local count=text(instruments,"Crew","",28,7,178,19,11,brass)
count.TextScaled=true
Instance.new("UITextSizeConstraint",count).MaxTextSize=11
count.Font=Enum.Font.GothamBold
local steamLamp=light(instruments,"Steam",17,12)
local airLamp=light(instruments,"Air",209,12)
local function dial(name,x,y,d,maximum,step,unit,limit)
	local ring=box(instruments,name,x,y,d,d,brass,d)
	shade(ring,rgb(255,251,231),rgb(151,111,68))
	local face=box(ring,"Face",3,3,d-6,d-6,ivory,d)
	shade(face,Color3.new(1,1,1),rgb(229,222,204))
	local middle=(d-6)/2
	local function polar(value,length)
		local angle=math.rad(-128+256*value/maximum)
		return middle+length*math.sin(angle),middle-length*math.cos(angle)
	end
	local ticks=if name=="Power" and attr("Calibrated",false) then 16 else 20
	for i=0,ticks do
		local major=i%4==0
		local px,py=polar(i*maximum/ticks,middle-6)
		local tick=box(face,"Tick",px,py,if major then 2 else 1,if major then 8 else 4,if i*maximum/ticks>=limit then red else ink)
		tick.AnchorPoint=Vector2.new(.5,.5)
		tick.Rotation=-128+256*i/ticks
		if major then
			local nx,ny=polar(i*maximum/ticks,middle-18)
			text(face,"Scale",tostring(i/4*step),nx-11,ny-6,22,12,9,ink)
		end
	end
	local needle=box(face,"Needle",0,0,d-6,d-6,ink)
	needle.BackgroundTransparency=1
	box(needle,"Pointer",middle-1,11,2,middle-11,red,1)
	box(face,"Pivot",middle-4,middle-4,8,8,ink,5,brass)
	local reading=text(face,"Value","0",0,middle+5,d-6,19,if d>100 then 16 else 13,ink)
	reading.Font=Enum.Font.GothamBold
	text(face,"Unit",unit,0,middle+23,d-6,14,9,ink)
	local angle=-128
	return function(value)
		angle += (-128+256*math.clamp(value/maximum,0,1)-angle)*.45
		if math.abs(needle.Rotation-angle)>.06 then needle.Rotation=angle end
		reading.Text=if d>100 then string.format("%.1f",value) else tostring(math.round(value))
	end
end
local steamDial
if replica then
	steamDial=dial("Cylinder",14,30,96,100,20,"PSI",77)
elseif diesel then
	steamDial=dial("Power",14,30,96,8,2,if Seat:GetAttribute("BrakeSchedule")=="6-BL" then "STEP" else "NOTCH",8)
else
	local function rescaleSteam()
		if steamDial then instruments.Steam:Destroy() end
		workingPSI=attr("WorkingPSI",200)
		local maximum=if workingPSI>200 then 300 else 250
		steamDial=dial("Steam",14,30,96,maximum,maximum/5,"PSI",workingPSI)
	end
	rescaleSteam()
	table.insert(bindings,Seat:GetAttributeChangedSignal("WorkingPSI"):Connect(rescaleSteam))
end
local airMax=attr("AirCutOut",115)
local airDial=if replica then dial("Air",124,30,96,100,20,"PSI",95) else dial("Air",124,30,96,150,30,"PSI",airMax)
text(instruments,"BoilerTitle","B O I L E R",14,127,96,17,10,ivory)
text(instruments,"AirTitle","M A I N   A I R",124,127,96,17,10,ivory)
local waterFill=box(box(instruments,"Glass",18,149,91,4,shadow,2),"Level",0,0,0,4,water,2)
local heatFill=box(box(instruments,"Heat",125,149,91,4,shadow,2),"Level",0,0,0,4,copper,2)
local waterLabel=text(instruments,"Water","",11,154,104,17,10,water)
local fireLabelSmall=text(instruments,"Temperature","",120,154,104,17,10,copper)
local fireButton=button(instruments,"Fireman","Fireman",13,206,102,32,function() showFire(true) end)
fireButton.TextColor3=brass
local function bindDelete(btn,controller)
	local armedUntil=0
	local idle=Color3.fromRGB(87,45,38)
	btn.BackgroundColor3=idle
	btn.TextColor3=Color3.fromRGB(255,211,184)
	btn.TextSize=12
	btn.Activated:Connect(function()
		if not active() then return end
		local now=os.clock()
		if now<armedUntil then
			armedUntil=0
			btn.Text,btn.BackgroundColor3="Delete",idle
			controller:FireServer("Delete")
			return
		end
		armedUntil=now+.55
		btn.Text,btn.BackgroundColor3="Sure?",Color3.fromRGB(166,51,31)
		controller:FireServer("ArmDelete")
		local expiry=armedUntil
		task.delay(.55,function()
			if btn.Parent and armedUntil==expiry then btn.Text,btn.BackgroundColor3="Delete",idle end
		end)
	end)
end
if remote then
	place(fireButton,13,206,66,32)
	place(view,84,206,72,32)
	place(quickView,107,8,63,30)
	quickView.TextSize=11
	bindDelete(button(instruments,"Delete","Delete",161,206,60,32),Seat.Controller)
	bindDelete(button(tray,"Delete","Delete",175,8,47,30),Seat.Controller)
end
local startsMini={}
for i,k in {"Fire","Blower","Pump"} do
	startsMini[k]=button(instruments,k,({"J  Fire","K  Blower","P  Air"})[i],({13,81,158})[i],174,if i==2 then 72 else 63,27,function() action(k) end)
	startsMini[k].TextSize=11
end
local function toggleRunning()
	dragging=nil
	if not running.Visible and not attr("Ready",false) then return end
	minimal=false
	fold.Caption.Text="−"
	fire.Visible=false
	running.Visible=not running.Visible
	resize()
end
local system=button(instruments,"System","T  Running gear",13,174,208,27,toggleRunning)
system.Visible=false
local gear=text(eng,"Gear","NEUTRAL",77,11,80,31,12,brass)
gear.Font=Enum.Font.GothamBold
button(eng,"RevDn","Q   Rev",13,11,62,31,function() action("RevDn") end)
button(eng,"RevUp","E   Fwd",159,11,62,31,function() action("RevUp") end)
line(eng,14,49,206)
local descriptions={
	Throttle={"Throttle",if diesel then "Sets diesel power" else "Admits steam to the cylinders"},
	Brake={"Train brake","Brakes the entire train"},
	EngineBrake={"Engine brake","Brakes the locomotive alone"},
	Cutoff={"Steam cutoff","Sets how long steam enters each stroke"},
	Stoker={"Coal feed","Adds fuel to the firebed"},
	Draft={"Damper","Controls airflow through the fire"},
	Injector={"Water injector",if tank then "Feeds tank water into the boiler" else "Feeds tender water into the boiler"},
}
local function slider(at,name,label,y,x,w,steps,callback)
	local cap=text(at,name.."Label",label,8,y,90,28,11,ivory)
	cap.TextXAlignment=Enum.TextXAlignment.Left
	local track=box(at,name,x,y+11,w,6,ink,3)
	local fill=box(track,"Travel",0,0,0,6,brass,3)
	local handle=box(track,"Handle",0,3,14,22,ivory,4,brass)
	handle.AnchorPoint=Vector2.new(.5,.5)
	box(handle,"Mark",6,4,2,14,panel)
	local touch=button(at,name.."Input","",x-8,y,w+16,28)
	touch.BackgroundTransparency=1
	touch.ZIndex=handle.ZIndex+2
	local driver=at==eng or at==running
	local value=text(at,name.."Value","0",x+w+10,y,46,28,12,brass)
	local display=0
	if driver then
		place(cap,15,y-12,138,17)
		place(value,139,y-12,82,17)
		value.TextXAlignment=Enum.TextXAlignment.Right
		fill.BackgroundColor3=if name=="Brake" then copper else brass
		track.BackgroundColor3=shadow
		handle.Size=UDim2.fromOffset(14,16)
		handle.Mark.Size=UDim2.fromOffset(2,8)
		shade(handle,Color3.new(1,1,1),rgb(187,162,122))
		for i=0,steps do
			local t=box(track,"Notch",0,-2,1,10,quiet)
			t.Position=UDim2.new(i/steps,0,0,-2)
			t.BackgroundTransparency=.4
			t.ZIndex=fill.ZIndex
		end
		handle.ZIndex=fill.ZIndex+2
		touch.ZIndex=handle.ZIndex+1
	end
	local hovered=false
	local tip=box(at,name.."Hint",6,y-46,math.max(158,w+24),42,iron,6,brass)
	tip.ZIndex,tip.Visible,tip.Active=24,false,false
	local head=text(tip,"Setting","",6,2,math.max(146,w+12),18,12,brass)
	local detail=text(tip,"Purpose",descriptions[name][2],5,20,math.max(148,w+14),17,10,ivory)
	head.ZIndex,detail.ZIndex=25,25
	head.Font=Enum.Font.GothamBold
	detail.TextScaled=true
	local constraint=Instance.new("UITextSizeConstraint",detail)
	constraint.MaxTextSize=11
	touch.MouseEnter:Connect(function() hovered=true end)
	touch.MouseLeave:Connect(function() hovered=false end)
	local lastValue
	local function move(px)
		local u=math.clamp((px-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
		local value=math.round(u*steps)/steps
		if value~=lastValue then lastValue=value callback(value) end
	end
	touch.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
			if dragging or menu.MenuIsOpen or not active() then return end
			if driver then clear() end
			lastValue=nil
			dragging={key=i,move=move}
			move(i.Position.X)
		end
	end)
	return function(u,s)
		local pos=math.clamp(u,0,1)
		local show=if dragging then dragging.move==move else hovered and CamToggle
		tip.Visible=show
		handle.BackgroundColor3=if show then brass else ivory
		if show then
			local amount=if name=="Cutoff" then s else math.round(100*pos).."%"
			head.Text=descriptions[name][1].."    "..amount
		end
		display+=(pos-display)*.52
		if math.abs(display-pos)<.002 then display=pos end
		handle.Position=UDim2.new(display,0,.5,0)
		fill.Size=UDim2.fromScale(display,1)
		value.Text=s
	end
end
table.insert(bindings,input.InputChanged:Connect(function(i)
	if dragging and (dragging.key==i or (dragging.key.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then
		dragging.move(i.Position.X)
	end
end))
table.insert(bindings,input.InputEnded:Connect(function(i)
	if dragging and (i==dragging.key or i.UserInputType==Enum.UserInputType.MouseButton1) then dragging=nil end
end))
local function stopDrag() dragging=nil end
table.insert(bindings,input.WindowFocusReleased:Connect(stopDrag))
table.insert(bindings,menu.MenuOpened:Connect(stopDrag))
table.insert(bindings,input.TextBoxFocused:Connect(stopDrag))
local powerSlider=slider(eng,"Throttle","Power",66,20,194,8,function(v)
	if not attr("Ready",false) then return end
	if v<=attr("Regulator",0)/8 then intent("Power",v) return end
	if blocked() then return end
	if attr("Direction",0)==0 then hint("Select a direction") return end
	intent("Power",v)
end)
local brakeSlider=slider(eng,"Brake","Train brake",106,20,194,4,function(v)
	if attr("Emergency",false) then
		if v==0 then intent("Release") else hint("Stop, then release fully") end
	elseif attr("Ready",false) then intent("Brake",v) end
end)
local function refreshMotionKeys()
	clear()
	local enabled=motionKeys()
	map[Enum.KeyCode.W]=if enabled then "BlendUp" else nil
	map[Enum.KeyCode.S]=if enabled then "BlendDown" else nil
	eng.ThrottleLabel.Text=if enabled then "W / S    Power" else "Power"
	eng.BrakeLabel.Text=if enabled then "S / W    Train brake" else "Train brake"
end
if remote and human then
	table.insert(bindings,human:GetPropertyChangedSignal("SeatPart"):Connect(refreshMotionKeys))
	table.insert(bindings,human:GetPropertyChangedSignal("Sit"):Connect(refreshMotionKeys))
end
refreshMotionKeys()
local bar=box(box(eng,"AirLine",20,131,194,2,shadow),"Applied",0,0,0,2,copper)
local whistle=button(eng,"Whistle","H  Whistle",13,142,80,30)
local bellBtn=button(eng,"Bell","B  Bell",98,142,55,30,function() if active() then Seat.Controller:FireServer({Signal="B"}) end end)
local sandBtn=button(eng,"Sand","X  Sand",158,142,63,30,function() action("Sand") end)
local drainButton=button(eng,"Drain","V  Drains",13,178,80,30,function() action("Drain") end)
local dump=button(eng,"Emergency","Z   E-BRAKE",98,178,123,30,function() action("Emergency") end)
dump.Caption.Font=Enum.Font.GothamBold
dump.BackgroundColor3=red
shade(dump,Color3.new(1,1,1),rgb(187,177,171))
-- Secondary controls occupy the gauge footprint so the sight line stays clear.
local gearTitle=text(running,"Title","RUNNING GEAR",14,10,130,24,12,brass)
gearTitle.Font=Enum.Font.GothamBold
gearTitle.TextXAlignment=Enum.TextXAlignment.Left
local gearMode=button(running,"GearMode","Auto",147,8,74,26,function()
	if attr("AutoGear",true) then aux("Cutoff",(attr("CutoffPct",75)-15)/60) else aux("GearAuto",true) end
end)
local cutoffSlide=slider(running,"Cutoff","Steam cutoff",52,20,194,12,function(v) aux("Cutoff",v) end)
local locoSlide=slider(running,"EngineBrake","Engine brake",94,20,194,8,function(v) aux("Independent",v) end)
line(running,14,125,206)
local readouts={}
for i,name in {"Pipe","Rear","Cylinder"} do
	local x=13+(i-1)*70
	text(running,name.."Label",name,x,130,68,15,10,quiet)
	local value=text(running,name.."PSI","",x,145,68,20,13,ivory)
	value.Font=Enum.Font.GothamBold
	readouts[i]=value
end
local gradeText=text(running,"Grade","",12,168,210,27,12,water)
local function cross()
	if not active() then return end
	if attr(if diesel or replica then "AirPSI" else "BoilerPSI",0)<40 then hint(if diesel then "Horn needs 40 psi of air" else "Whistle needs 40 psi") return end
	Seat.Controller:FireServer({Signal="Crossing"})
end
local crossingButton=button(running,"Crossing","G   Crossing",13,206,105,32,cross)
button(running,"Return","T  Gauges",124,206,97,32,toggleRunning)
local bedPanel=box(fire,"Tending",4,34,330,188,iron,7)
local firingTitle=text(fire,"Title","Fireman",10,6,200,25,12,brass)
button(fire,"Return","Instruments",222,6,101,25,function() showFire(false) end)
local autoBtn=button(bedPanel,"Auto","AUTO",8,7,96,25,function() aux("Auto",not attr("AutoFireman",true)) end)
local firebox=box(bedPanel,"Grate",8,38,96,59,ink,7,brass)
local coals={}
for i=1,11 do
	local column=box(firebox,"Flame",4+(i-1)*8,54,8,3,red,4)
	column.AnchorPoint=Vector2.new(0,1)
	local g=Instance.new("UIGradient")
	g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,rgb(235,81,22)),ColorSequenceKeypoint.new(.65,rgb(255,169,40)),ColorSequenceKeypoint.new(1,rgb(255,243,158))})
	g.Rotation=90
	column.BackgroundColor3=Color3.new(1,1,1)
	g.Parent=column
	coals[i]=column
end
local fireLabel=text(bedPanel,"Firebed","",7,99,98,18,11,brass)
local glassCase=box(bedPanel,"SightGlass",116,9,27,88,ink,6,brass)
local glass=box(glassCase,"Water",4,84,19,1,water,3)
glass.AnchorPoint=Vector2.new(0,1)
for i=1,9 do box(glassCase,"Tick",0,i*8,if i==5 then 16 else 10,1,ivory).ZIndex=glass.ZIndex+1 end
local glassLabel=text(bedPanel,"GlassLevel","",106,99,48,18,11,water)
local stocks=text(bedPanel,"Tender","",6,118,150,37,11,quiet)
button(bedPanel,"Refill",refill,8,157,141,30,function()
	local speed=if remote then attr("Speed",0) else math.abs(Seat:GetAttribute("RailSpeed") or Seat.AssemblyLinearVelocity.Magnitude)
	if speed>=(if attr("Calibrated",false) then .01 else .4) or Brakef<=.5 then
		hint("Stop and set brakes to refill")
	else
		aux("Refill",true)
	end
end)
local feedPanel=box(bedPanel,"Firing",154,4,172,186,iron)
local manual={}
for i,k in {"Stoker","Draft","Injector"} do
	local label=if i==1 then "Coal feed" elseif i==2 then "Damper" else "Water injector"
	local y=4+(i-1)*60
	local cap=text(feedPanel,k.."Title",label,10,y,152,20,12,ivory)
	cap.TextXAlignment=Enum.TextXAlignment.Left
	manual[k]=slider(feedPanel,k,"",y+22,13,101,20,function(v)
		if attr("AutoFireman",true) then hint("Select MANUAL to adjust") return end
		aux(k,v)
	end)
end
local heldSignal
local function stopSignal()
	if not heldSignal then return end
	heldSignal = nil
	if active() then Seat.Controller:FireServer({Signal="H",Button=true,Down=false}) end
end
whistle.Caption.TextColor3 = brass
local function toggle()
	dragging=nil
	stopSignal()
	minimal=not minimal
	fire.Visible=false
	running.Visible=false
	fold.Caption.Text=if minimal then "+" else "−"
	resize()
end
fold.Activated:Connect(toggle)
table.insert(bindings,input.InputBegan:Connect(function(i,processed)
	if processed or not active() or input:GetFocusedTextBox() or menu.MenuIsOpen then return end
	if i.KeyCode==Enum.KeyCode.U then toggle()
	elseif fireman then return
	elseif i.KeyCode==Enum.KeyCode.T then toggleRunning()
	elseif i.KeyCode==Enum.KeyCode.G then cross() end
end))
local function pressSignal(key)
	if not active() or heldSignal then return end
		if attr(if diesel or replica then "AirPSI" else "BoilerPSI",0)<40 then hint(if diesel then "Horn needs 40 psi of air" else "Whistle needs 40 psi") return end
	if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
		heldSignal = key
		Seat.Controller:FireServer({Signal="H",Button=true,Down=true})
	end
end
whistle.InputBegan:Connect(pressSignal)
table.insert(bindings,input.InputEnded:Connect(function(key) if key == heldSignal then stopSignal() end end))
table.insert(bindings,input.WindowFocusReleased:Connect(stopSignal))
table.insert(bindings,menu.MenuOpened:Connect(stopSignal))
-- Optional per-engine cab details use the same validated commands as the HUD.
local cabModule = root:FindFirstChild("CabControls") or script:FindFirstChild("CabControls")
if not remote and not fireman and cabModule and not Seat:GetAttribute("FleetRig") then
	cabControls = require(cabModule)(gui,Seat,action,attr,aux,hint,active)
end
if replica then
	instruments.BoilerTitle.Text="C Y L I N D E R"
	instruments.AirTitle.Text="T R A I N   P I P E"
	fireButton.Visible=false
	whistle.Parent,bellBtn.Parent=instruments,instruments
	place(whistle,13,174,102,27)
	place(bellBtn,122,174,99,27)
	place(view,13,206,if remote then 143 else 208,32)
	tray.Emergency.Visible=false
	place(quickView,12,8,if remote then 156 else 182,30)
elseif diesel then
	instruments.BoilerTitle.Text="P O W E R"
	fireButton.Visible=false
	drainButton.Visible=false
	whistle.Caption.Text="Horn"
	startsMini.Fire.Caption.Text="Start engine"
	place(startsMini.Fire,13,174,208,27)
	local schedule=Seat:GetAttribute("BrakeSchedule")
	gearTitle.Text=if schedule then schedule.." BRAKES" else "AIR BRAKES"
	gearMode.Visible=false
	for _,o in running:GetChildren() do
		if o.Name:match("^Cutoff") then o.Visible=false end
	end
	local rating=text(running,"Rating","",12,42,210,24,13,brass)
	if Seat:GetAttribute("ContinuousPull") then
		place(rating,12,35,210,22)
		if Seat:GetAttribute("FuelCapacityGal") then
			rating.TextSize=12
			button(running,"Refuel","Refuel",147,8,74,26,function()
				local speed=if remote then attr("Speed",0) else math.abs(attr("RailSpeed",0))
				if speed>=.01 or attr("Brake",0)<=2 then
					hint("Stop and set brakes to refuel")
				else
					aux("Refill",true)
				end
			end)
		end
		text(running,"MotorLoad","",12,58,210,18,11,quiet)
	end
	local function updateRating()
		if Seat:GetAttribute("FuelCapacityGal") then
			rating.Text=string.format("%d hp  /  %.1f gal  /  %.1f gph",attr("Horsepower",0),attr("FuelGallons",0),attr("FuelGPH",0))
			rating.TextColor3=if attr("FuelGallons",0)<.1*attr("FuelCapacityGal",1) then copper else brass
		else
			rating.Text=tostring(attr("Horsepower",0)).." hp   /   Diesel-electric"
		end
	end
	updateRating()
	for _,key in {"Horsepower","FuelGallons","FuelGPH"} do
		table.insert(bindings,Seat:GetAttributeChangedSignal(key):Connect(updateRating))
	end
end
if fireman then
	fireButton.Visible,fire.Return.Visible=false,false
	if lighting765 and Seat.Parent.Parent:GetAttribute("NKP765HandFiring") then
		local request=crewSeat:WaitForChild("HandFire")
		local shovel=button(instruments,"Shovel","Shovel coal",13,206,102,32,function()
			if active() and not Seat:FindFirstChild("FiringStroke") then request:FireServer() end
		end)
		shovel.TextColor3=brass
		table.insert(bindings,request.OnClientEvent:Connect(hint))
		local restore=false
		local function stroke()
			local job=Seat:FindFirstChild("FiringStroke")
			if job then
				restore=CamToggle
				if restore then action("View") end
				shovel.Text="Firing…"
				shovel.Active=false
			else
				shovel.Text="Shovel coal"
				shovel.Active=true
				if restore then
					task.defer(function()
						game:GetService("RunService").Heartbeat:Wait()
						if active() and not CamToggle and not Seat:FindFirstChild("FiringStroke") then action("View") end
					end)
				end
				restore=false
			end
		end
		for _,event in {Seat.ChildAdded,Seat.ChildRemoved} do
			table.insert(bindings,event:Connect(function(item) if item.Name=="FiringStroke" then stroke() end end))
		end
		table.insert(bindings,Seat:GetAttributeChangedSignal("ShovelCount"):Connect(function()
			hint(string.format("Added %.1f lb of coal",attr("HandLoadLb",0)))
		end))
		stroke()
	else
		local role=text(instruments,"Role","FIREMAN",13,206,102,32,12,brass)
		role.Font=Enum.Font.GothamBold
	end
	-- Enter in the normal passenger camera. C opts into the free-cursor cab.
	view.Modal=true
end
local switches={}
if lighting765 then
	local function bindSwitch(name,key,caption,parent,x,y,w)
		local function send()
			if active() then Seat.Controller:FireServer({Switch=name}) end
		end
		local btn=button(parent,name,key.."  "..caption,x,y,w,27,send)
		switches[Enum.KeyCode[key]]={name=name,button=btn,send=send}
	end
	if not fireman then
		bindSwitch("Headlight","L","Headlight",eng,13,214,105)
		bindSwitch("MarsLight","M","Mars light",eng,123,214,98)
	end
	-- Keep the switch on the lamp above the occupied seat. No keyboard or
	-- remote binding. The button is projected like the other cab handles.
	if not remote then
		local globe=Seat.Parent.Parent:FindFirstChild(if fireman then "CabGlobe1" else "CabGlobe2")
		local function inView()
			local cam=workspace.CurrentCamera
			return globe and globe.Parent and CamToggle and active() and cam
				and cam.CameraType==Enum.CameraType.Scriptable and not player:GetAttribute("RailFreecamActive")
				and (cam.CFrame.Position-crewSeat.Position).Magnitude<5
		end
		local switch=button(root,"CabLight","",0,0,46,46,function()
			if inView() and not menu.MenuIsOpen and not input:GetFocusedTextBox() then
				Seat.Controller:FireServer({Switch="CabLight"})
			end
		end)
		switch.Visible=false
		switch.Parent=gui
		switch.AnchorPoint=Vector2.new(.5,.5)
		switch.ZIndex=10
		switch.AutoButtonColor=false
		switch.BackgroundTransparency=1
		local gold=rgb(244,198,119)
		local dark=rgb(20,34,34)
		local dot=box(switch,"Ring",18,18,10,10,dark,5,gold)
		dot.BackgroundTransparency=.42
		local tip=box(switch,"GripValue",23,-32,174,44,dark,7,gold)
		tip.AnchorPoint=Vector2.new(.5,.5)
		tip.BackgroundTransparency=.16
		tip.ZIndex=15
		tip.Visible=false
		local caption=text(tip,"Control","Cab light",8,3,158,19,13,ivory)
		caption.Font=Enum.Font.GothamBold
		text(tip,"Description","Click to switch",8,22,158,17,11,ivory)
		local hover=false
		switch.MouseEnter:Connect(function() hover=true end)
		switch.MouseLeave:Connect(function() hover=false end)
		table.insert(bindings,game:GetService("RunService").PreRender:Connect(function()
			if not inView() or menu.MenuIsOpen then switch.Visible=false hover=false return end
			local pt,visible=workspace.CurrentCamera:WorldToScreenPoint(globe.Position)
			switch.Visible=visible and pt.Z>0
			if not switch.Visible then hover=false return end
			switch.Position=UDim2.fromOffset(pt.X,pt.Y)
			dot.BackgroundColor3=if hover then gold else dark
			tip.Visible=hover
			if hover then
				local x=math.clamp(pt.X,90,math.max(90,gui.AbsoluteSize.X-90))
				tip.Position=UDim2.fromOffset(23+x-pt.X,if pt.Y<80 then 78 else -32)
				caption.Text=if attr("CabLight",false) then "Cab light   ON" else "Cab light   OFF"
			end
		end))
	end
	firingTitle.Size=UDim2.fromOffset(95,25)
	if Seat.Parent.Parent:GetAttribute("NKP765Service") then
		firingTitle.Visible=false
		button(fire,"Blowdown","Blowdown",9,5,95,27,function()
			if attr("BlowingDown",false) then return end
			if workspace:GetServerTimeNow()<attr("BlowdownReadyAt",0) then hint("Blowdown valve resetting") return end
			if attr("BoilerPSI",0)<40 then hint("Blowdown needs 40 psi") return end
			if attr("WaterGlass",0)<35 then hint("Fill boiler to 35% first") return end
			aux("BoilerBlowdown",true)
		end)
	end
	bindSwitch("FiredoorOpen","F","Firedoor",fire,111,5,103)
	table.insert(bindings,input.InputBegan:Connect(function(i,processed)
		local control=switches[i.KeyCode]
		if not control or processed or menu.MenuIsOpen or input:GetFocusedTextBox() then return end
		control.send()
	end))
end
local nextVisual,shownSpeed = 0,0
while script.Parent and Seat.Parent and human and human.Parent do
	task.wait(.05)
	local now = os.clock()
	if held and now >= nextRepeat then
		if not active() or not input:IsKeyDown(held) or input:GetFocusedTextBox() or menu.MenuIsOpen then clear()
		else action(map[held]) nextRepeat = now+.22 end
	end
	local speed=if remote then Seat:GetAttribute("Speed") or 0 else math.abs(Seat:GetAttribute("RailSpeed") or Seat.AssemblyLinearVelocity:Dot(Seat.CFrame.LookVector))
	local psi,air=attr("BoilerPSI",0),attr("AirPSI",0)
	if instruments.Visible then
		steamDial(if replica then attr("CylinderPSI",0) elseif diesel then attr("Regulator",0) else psi)
		airDial(if replica then attr("BrakePipePSI",0) else air)
	end
	local ready=attr("Ready",false)
	local auto=attr("AutoFireman",true)
	local rev=attr("Direction",0)
	local instruction,nextStep=guidance()
	local slip,slide=attr("Slipping",false),attr("Sliding",false)
	local emergency=attr("Emergency",false)
	local lowWater,lowFire=attr("LowWater",false),attr("LowFire",false)
	local pump=attr("Compressor",false)
	local vent=attr("SafetyValves",0)
	local power=attr("Regulator",0)
	local br=attr("Brake",4)
	local cars=attr("Cars",0)
	Brakef=br/4
	if emergency or attr("Parking",false) or (attr("YardHold",nil) and rev<0) or attr("Independent",0)>0 then
		if held==Enum.KeyCode.W then held=nil end
		if emergency then held=nil end
	end
	if not ready then
		held=nil
		if running.Visible then dragging=nil running.Visible=false resize() end
	end
	local users=attr("OperatorCount",1)
	count.Text=if fireman and users==1 then "NO ENGINEER"
		elseif users>1 and attr("FiremanAboard",false) then (users-1).." ENG  /  1 FIREMAN"
		elseif users>1 then users.." ENGINEERS" elseif remote then nameplate.."    /    "..(Seat:GetAttribute("TrainId") or "REMOTE") else railroad
	count.TextColor3=if users>1 then water else quiet
	for _,control in switches do
		local on=attr(control.name,false)
		control.button.BackgroundColor3=if on then rgb(121,91,41) else panel
		control.button.Caption.TextColor3=if on then brass else ivory
	end
	bellBtn.BackgroundColor3=if attr("BellActive",false) then rgb(121,91,41) else panel
	whistle.BackgroundColor3=if attr("WhistleActive",false) then rgb(121,91,41) else panel
	local line=attr("BrakeLine",20)*5
	gear.Text=if rev==0 then "NEUTRAL" elseif rev>0 then "FORWARD" else "REVERSE"
	local independent=attr("Independent",0)
	local cut=attr("CutoffPct",75)
	local bp=attr("BrakePipePSI",0)
	local crossing=attr("CrossingCall",false)
	status.Text=if emergency and speed>.65 then (if attr("TrainParted",false) then "TRAIN PARTED  •  EMERGENCY" else "EMERGENCY   •   STOPPING")
		elseif attr("Parking",false) then "AUTO STOP   •   BRAKING"
		elseif attr("YardHold",nil) and rev<0 then string.upper(attr("YardHold","")).."   •   ROUTE BLOCKED"
		elseif lowWater and attr("TenderWater",100)==0 then "LOW WATER   •   "..refill
		elseif lowWater then (if attr("Injecting",false) then "LOW WATER   •   Filling boiler" else "LOW WATER   •   Open injector")
		elseif not ready and emergency then instruction
		elseif emergency then (if not motionKeys() then "STOPPED   •   Release brake" else "STOPPED   •   W to reset") elseif now<warnUntil then warning
		elseif lowFire and attr("TenderCoal",100)==0 then "LOW FIRE   •   "..refill
		elseif lowFire then (if attr("Stoker",0)>0 then "LOW FIRE   •   Feeding coal" else "LOW FIRE   •   Open stoker")
		elseif not ready then instruction
		elseif slide then "WHEEL SLIDE   •   X to sand" elseif slip then "WHEEL SLIP   •   Ease power"
		elseif diesel and attr("MotorLimited",false) then "MOTOR LIMIT   •   Ease power"
		elseif diesel and attr("FuelGallons",1)<=.1*attr("FuelCapacityGal",0) then "LOW FUEL   •   T to refuel"
		elseif vent>0 then "SAFETY VALVE   •   VENTING"
		elseif independent>0 then "ENGINE BRAKE   •   T to adjust"
		elseif attr("Drain",false) then "CYLINDER DRAINS OPEN"
		elseif br==0 and line>0 then "RECHARGING   •   "..bp.." psi"
		elseif line>0 then (if speed<.5 then (if not motionKeys() then "BRAKES SET" else "BRAKES SET   •   W to release") else "BRAKING   •   "..bp.." psi")
		elseif crossing then "CROSSING   •   G to cancel"
		elseif power>0 then "UNDER POWER   •   "..power.."/8" elseif speed>.5 then "COASTING" else "READY" 
	status.TextColor3=if emergency or slide or lowWater then rgb(255,126,86) else brass
	loadText.Text=string.format("%s    /    %.1f mph limit    /    %s",if cars==0 then "Light engine" elseif cars==1 then "1 car" else cars.." cars",attr("LimitMPH",fullScale),if diesel then "Diesel-electric" elseif auto then "Auto fireman" else "Manual firing")
	powerSlider(power/8,power.."/8")
	brakeSlider(br/4,string.format("%d/4   %d psi",br,bp))
	if running.Visible then
		gearMode.Text=if attr("AutoGear",true) then "Auto" else "Manual"
		gearMode.TextColor3=if attr("AutoGear",true) then water else brass
		cutoffSlide((cut-15)/60,cut.."%")
		locoSlide(independent/8,math.round(independent*12.5).."%")
		readouts[1].Text=bp.." psi"
		readouts[2].Text=attr("RearPipePSI",0).." psi"
		readouts[3].Text=attr("CylinderPSI",0).." psi"
		if diesel and running:FindFirstChild("MotorLoad") then
			local load=attr("MotorLoadPct",0)
			local parallel=Seat:GetAttribute("SeriesParallel")
			local mode=if parallel==nil then (if attr("ReducedField",false) then "Reduced field" else "Full field")
				elseif parallel then "Series-parallel" else "Series"
			running.MotorLoad.Text=mode.."    /    "..load.."% load"
			running.MotorLoad.TextColor3=if load>100 then brass else water
			if running:FindFirstChild("Refuel") then
				running.Refuel.Text=if workspace:GetServerTimeNow()-attr("RefilledAt",0)<2 then "Filled" else "Refuel"
			end
		end
		gradeText.Text=if diesel and attr("Calibrated",false) then string.format("Grade  %+.1f%%    /    %d rpm",attr("GradeTenths",0)/10,attr("EngineRPM",0))
			elseif diesel then string.format("Grade  %+.1f%%",attr("GradeTenths",0)/10) else string.format("Grade  %+.1f%%    /    Boiler  %d psi",attr("GradeTenths",0)/10,psi)
		crossingButton.Caption.Text=if crossing then "Cancel" else "Crossing"
	end
	drainButton.BackgroundColor3=if attr("Drain",false) then rgb(121,91,41) else panel
	bar.Size=UDim2.fromScale(line/100,1)
	local mph=speed*(56/12)/6.4*3600/5280
	shownSpeed+=(mph-shownSpeed)*.5
	speedNow.Text=string.format("%.1f",mph)
	local x=math.clamp(shownSpeed/fullScale,0,1)
	speedFill.Size=UDim2.fromScale(x,1)
	marker.Position=UDim2.new(x,-1,0,-3)
	stopLine.Position=UDim2.new(math.clamp(attr("LimitMPH",fullScale)/fullScale,0,1),-1,0,-2)
	local alert=emergency or slide or slip or lowWater or (rev<0 and attr("YardHold",nil))
	local pulse=.5+.5*math.sin(now*7)
	if alert then status.TextColor3=copper:Lerp(ivory,.5*pulse) end
	if fireman then
		title.Text="Fireman"
		if ready and not emergency and not lowWater and not lowFire and now>=warnUntil and not attr("Parking",false) and not attr("YardHold",nil) then
			status.Text=if vent>0 then "SAFETY VALVE   •   VENTING" else (if auto then "Automatic firing" else "Manual firing")
		elseif emergency then status.Text="Emergency brake" end
	elseif users>1 then title.Text=users.." crew" else title.Text=nameplate end
	if attr("RailEnd",false) and ready and not emergency and not attr("Parking",false) then
		status.Text=if rev>0 then "Track blocked ahead  •  Reverse" else "Track blocked behind  •  Forward"
	end
	if fire.Visible or fireman then
		loadText.Text=string.format("Boiler %d / %d psi    •    Glass %d%%    •    Grate %d%%",psi,workingPSI,attr("WaterGlass",66),attr("Firebed",62))
	end
	if minimal and not fireman then loadText.Text=string.format("%s    /    Power %d    /    Brake %d    /    %.1f mph limit",gear.Text,power,br,attr("LimitMPH",fullScale)) end
	local engines=attr("Engines",1)
	if engines>1 and not fireman and not fire.Visible then
		loadText.Text=string.format("%d/%d engines ready   /   %d %s   /   %.1f mph limit",
			attr("EnginesReady",0),engines,cars,if cars==1 then "car" else "cars",attr("LimitMPH",fullScale))
	end
	steamLamp(attr("FireLit",false) or psi>=40,if psi>=attr("ReadyPSI",160) then water else brass,.86-.14*pulse)
	airLamp(pump or air>=90,if air>=90 then water else brass,if pump then .84-.14*pulse else .86)
	autoBtn.Text=if auto then "Set manual" else "Set auto"
	autoBtn.TextColor3=if auto then ivory else water
	autoBtn.TextSize=12
	for name,b in startsMini do
		b.Visible=not replica and not ready and (not diesel or (name=="Fire" and not attr("EngineRunning",false)))
		b.BackgroundColor3=if nextStep==name then brass:Lerp(ivory,pulse*.24) else panel
		b.Caption.TextColor3=if nextStep==name then ink else ivory
	end
	system.Visible=ready and not fireman
	system.Caption.Text=if independent>0 then "Engine brake  "..math.round(independent*12.5).."%" elseif diesel then "Air brakes" else "Running gear    /    "..cut.."% cutoff"
	sandBtn.Caption.Text=if attr("SandWait",0)>0 then attr("SandWait",0).." s" else "Sand"
	sandBtn.BackgroundColor3=if attr("Sanding",false) then rgb(121,91,41) else panel
	if not remote then
		view.Caption.Text=if CamToggle then "Outside" else "Cab view"
		quickView.Caption.Text=view.Caption.Text
	end
	local lit=attr("FireLit",false)
	local level=attr("WaterGlass",66)
	local hot=attr("Heat",0)
	waterFill.Size=UDim2.fromScale(level/100,1)
	heatFill.Size=UDim2.fromScale(hot/100,1)
	waterLabel.Text="Water   "..level.."%"
	fireLabelSmall.Text="Heat   "..hot.."%"
	if replica then
		local helper=attr("HelperConnected",false)
		local cylinder=attr("CylinderPSI",0)
		waterLabel.Text=if cylinder>1 then "Braking" else "Released"
		fireLabelSmall.Text=if helper then "Coupled" else "No helper"
		waterFill.Size=UDim2.fromScale(math.min(1,cylinder/77),1)
		heatFill.Size=UDim2.fromScale(math.min(1,bp/90),1)
		steamLamp(cylinder>1,brass,.9)
		airLamp(bp>=89,water,.9)
		status.Text=if now<warnUntil then warning else instruction
		loadText.Text=if helper then "Unpowered    /    Drive from the helper cab" else "Couple a powered locomotive to move"
	elseif diesel then
		startsMini.Fire.Caption.Text=if attr("FuelEmpty",false) then "Refuel tank" else "Start engine"
		waterLabel.Text=if attr("EngineRunning",false) then "Running" else "Stopped"
		fireLabelSmall.Text=tostring(attr("Horsepower",0)).." hp"
		waterFill.Size=UDim2.fromScale(power/8,1)
		heatFill.Size=UDim2.fromScale(math.min(1,air/airMax),1)
		steamLamp(attr("EngineRunning",false),water,.9)
	end
	if fire.Visible and now>=nextVisual then
		bedPanel.Refill.Text=if workspace:GetServerTimeNow()-attr("RefilledAt",0)<2 then (if tank then "Supplies refilled" else "Tender refilled") else refill
		feedPanel.InjectorTitle.Text=if attr("Injecting",false) then "Injector   •   Feeding" else "Water injector"
		feedPanel.InjectorTitle.TextColor3=if attr("Injecting",false) then water else ivory
		nextVisual=now+.10
		if fire:FindFirstChild("Blowdown") then
			local left=math.ceil(attr("BlowdownReadyAt",0)-workspace:GetServerTimeNow())
			local venting=attr("BlowingDown",false)
			fire.Blowdown.Text=if venting then "Venting" elseif left>0 then "Reset  "..left.."s" else "Blowdown"
			fire.Blowdown.TextColor3=if venting then water elseif left>0 then quiet else ivory
		end
		firingTitle.Text=if lighting765 then "Fireman" elseif auto then "Fireman    /    Automatic" else "Fireman    /    Manual"
		local bed=attr("Firebed",62)
		glass.Size=UDim2.fromOffset(19,80*level/100)
		glassLabel.Text=level.."%"
		glassLabel.TextColor3=if level<30 then brass else water
		fireLabel.Text="Grate  "..bed.."%"
		for i,col in coals do
			col.Visible=lit and bed>0
			col.Size=UDim2.fromOffset(8,math.min(50,5*bed/100+hot*.43*(.77+.24*math.sin(i+now*9)+.12*math.sin(3*i+now*19))))
		end
		local coal,water=attr("TenderCoal",100),attr("TenderWater",100)
		if Seat:GetAttribute("WaterCapacityGal") then
			stocks.Text=string.format("Coal  %d lb  •  %d%%\nWater  %d gal  •  %d%%",
				attr("CoalPounds",attr("CoalCapacityLb",0)),coal,attr("WaterGallons",attr("WaterCapacityGal",0)),water)
		else
			stocks.Text=string.format("Tender coal  %d%%\nTender water  %d%%",coal,water)
		end
		for name,display in manual do
			local value=attr(name,0)
			display(value/100,value.."%")
		end
	end
end
unbind()
