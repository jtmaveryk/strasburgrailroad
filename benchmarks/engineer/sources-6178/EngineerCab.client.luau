-- Pilot cab for No. 90. The fleet's other cabs continue to use Cab.client.luau.
local MAX_THROTTLE = 8
local player = game.Players.LocalPlayer
script.Parent.Visible = true
local ref = script.Parent:WaitForChild("Seat")
local deadline = os.clock() + 5
while not ref.Value and os.clock() < deadline do task.wait(0.1) end
local Seat = ref.Value
if not Seat then script.Parent.Parent:Destroy() return end
local input = game:GetService("UserInputService")
local menu = game:GetService("GuiService")
local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local remote = script.Parent.Parent:GetAttribute("RemoteCab") == true
local function active()
	return human and human.Health > 0 and Seat:IsDescendantOf(workspace)
		and (human.SeatPart == Seat or (remote and script:IsDescendantOf(player.PlayerGui)))
end
local Reverser,Throttle,Brakef = 0,0,1
local CamToggle = false
local Camera = workspace.CurrentCamera
local cameraToggle = player.PlayerScripts:WaitForChild("EngineerView",5)
local function sendpacket(sand)
	if active() then Seat.Controller:FireServer({Th=Throttle/MAX_THROTTLE, Rev=Reverser, Br=Brakef, Sand=sand == true}) end
end

local warning, warnUntil = "", 0
local function hint(message)
	warning, warnUntil = message, os.clock()+1.65
end
local held, nextRepeat
local starts = {Fire=true,Blower=true,Pump=true,Drain=true}

local function guidance()
	local psi = Seat:GetAttribute("BoilerPSI") or 0
	if not Seat:GetAttribute("FireLit") then return "J   Light fire", "Fire" end
	if not Seat:GetAttribute("Blower") then
		if psi < 20 then return "Warming boiler  /  20 psi" end
		return "K   Open blower", "Blower"
	end
	if not Seat:GetAttribute("PumpOpen") then
		if psi < 70 then return "Raising steam  /  70 psi" end
		return "P   Start air pump", "Pump"
	end
	if psi < 160 then return "Raising steam  /  160 psi" end
	return "Charging brakes  /  90 psi"
end
local function action(name)
	if not active() then return end
	if name=="View" then
		if remote then hint("Sit in the cab to use C") return end
		CamToggle=not CamToggle
		if cameraToggle then cameraToggle:Fire(Seat,CamToggle) end
		if CamToggle then hint("Right-drag to look   •   C to exit") end
		return
	end
	if starts[name] then
		Seat.Controller:FireServer({Start=name})
		return
	end
	if not Seat:GetAttribute("Ready") then return end
	if name == "Emergency" then
		Throttle, Brakef, held = 0,1,nil
		Seat.Controller:FireServer({Th=0,Rev=Reverser,Br=1,Emergency=true})
		return
	end
	if name == "RevUp" or name == "RevDn" then
		if Throttle ~= 0 then hint("Close throttle first") return end
		if Seat.AssemblyLinearVelocity.Magnitude > 0.45 then hint("Stop to shift") return end
		Reverser = math.clamp(Reverser + (if name == "RevUp" then 1 else -1), -1, 1)
	elseif name == "ThrUp" then
		if Seat:GetAttribute("Emergency") then hint("R   Release emergency") return end
		if Reverser == 0 then hint("E forward   Q reverse") return end
		Brakef = 0
		Throttle = math.min(Throttle + 1, MAX_THROTTLE)
	elseif name == "ThrDn" then
		if Throttle == 0 then Brakef = math.min(1, Brakef + 0.25) end
		Throttle = math.max(Throttle - 1, 0)
	elseif name == "Apply" then
		held = nil
		Throttle = 0
		Brakef = math.min(1, Brakef + 0.25)
	elseif name == "Release" then
		Brakef = math.max(0, Brakef - 0.25)
	elseif name == "Sand" then
		sendpacket(true)
		return
	else return end
	warnUntil = 0
	sendpacket()
end

local map = {[Enum.KeyCode.Q]="RevDn", [Enum.KeyCode.E]="RevUp", [Enum.KeyCode.W]="ThrUp", [Enum.KeyCode.S]="ThrDn"}
map[Enum.KeyCode.F], map[Enum.KeyCode.R], map[Enum.KeyCode.X] = "Apply", "Release", "Sand"
map[Enum.KeyCode.J],map[Enum.KeyCode.K],map[Enum.KeyCode.P],map[Enum.KeyCode.V] = "Fire","Blower","Pump","Drain"
map[Enum.KeyCode.C]="View"
map[Enum.KeyCode.Z] = "Emergency"
local function clear() held = nil end
local bindings = {
	input.InputBegan:Connect(function(key, processed)
		local name = map[key.KeyCode]
		if remote and (name=="ThrUp" or name=="ThrDn") then return end
		if not name or processed or menu.MenuIsOpen or input:GetFocusedTextBox() or not active() then return end
		action(name)
		if name:sub(1,3) == "Thr" then held, nextRepeat = key.KeyCode, os.clock()+0.43 end
	end),
	input.InputEnded:Connect(function(key) if key.KeyCode == held then clear() end end),
	input.WindowFocusReleased:Connect(clear),
	input.TextBoxFocused:Connect(clear),
	menu.MenuOpened:Connect(clear),
}
local function unbind()
	if cameraToggle and CamToggle then cameraToggle:Fire(Seat,false) end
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
local function button(at,name,caption,x,y,w,h,callback)
	local o=text(at,name,caption,x,y,w,h,12,ivory,true)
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
root.BackgroundTransparency,root.BackgroundColor3,root.BorderSizePixel=0,ink,0
root.AnchorPoint=Vector2.new(1,.5)
root.Position,root.Size=UDim2.new(1,-14,.5,0),UDim2.fromOffset(350,552)
shape(root,12,rgb(139,111,67))
local scale=Instance.new("UIScale",root)
local function resize()
	local v=Camera.ViewportSize
	scale.Scale=math.max(.35,math.min(1,(v.Y-52)/552,(v.X-36)/450))
end
resize()
table.insert(bindings,Camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
local title=text(root,"Title","STRASBURG    •    No. 90",12,6,220,23,15,brass)
title.TextXAlignment=Enum.TextXAlignment.Left
title.Font=Enum.Font.GothamBold
local view=button(root,"View","C   Cab view",252,5,86,25,function() action("View") end)
local function dial(name,x,y,d,maximum,step,unit)
	local ring=box(root,name,x,y,d,d,brass,d)
	local face=box(ring,"Face",3,3,d-6,d-6,ivory,d)
	local middle=(d-6)/2
	local function polar(value,length)
		local angle=math.rad(-128+256*value/maximum)
		return middle+length*math.sin(angle),middle-length*math.cos(angle)
	end
	for i=0,20 do
		local major=i%4==0
		local px,py=polar(i*maximum/20,middle-6)
		local tick=box(face,"Tick",px,py,if major then 2 else 1,if major then 8 else 4,if i>=19 then red else ink)
		tick.AnchorPoint=Vector2.new(.5,.5)
		tick.Rotation=-128+12.8*i
		if major then
			local nx,ny=polar(i*maximum/20,middle-18)
			text(face,"Scale",tostring(i/4*step),nx-11,ny-6,22,12,9,ink)
		end
	end
	local needle=box(face,"Needle",0,0,d-6,d-6,ink)
	needle.BackgroundTransparency=1
	box(needle,"Pointer",middle-1,11,2,middle-11,red,1)
	box(face,"Pivot",middle-4,middle-4,8,8,ink,5)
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
local steamDial=dial("Steam",12,45,94,250,50,"PSI")
local speedDial=dial("Speed",117,34,116,50,10,"MPH")
local airDial=dial("Air",244,45,94,150,30,"PSI")
text(root,"BoilerLabel","BOILER",9,141,100,17,10,quiet)
text(root,"AirLabel","BRAKE AIR",241,141,100,17,10,quiet)
local status=text(root,"Status","COLD & DARK",10,162,330,23,14,brass)
local loadText=text(root,"Load","",10,185,330,19,11,quiet)
local eng=box(root,"Engineer",10,244,330,194,iron,7)
local fire=box(root,"Fireman",10,244,330,194,iron,7)
local engineerTab,fireTab
local function page(manual)
	eng.Visible,fire.Visible=not manual,manual
	engineerTab.BackgroundColor3,fireTab.BackgroundColor3=if manual then iron else brass,if manual then brass else iron
	engineerTab.TextColor3,fireTab.TextColor3=if manual then quiet else ink,if manual then ink else quiet
end
engineerTab=button(root,"EngineerTab","ENGINEER",10,209,162,30,function() page(false) end)
fireTab=button(root,"FiremanTab","FIREMAN",178,209,162,30,function() page(true) end)
page(false)
local dragging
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
	local value=text(at,name.."Value","0",x+w+10,y,46,28,12,brass)
	local function move(px)
		local u=math.clamp((px-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
		callback(math.round(u*steps)/steps)
	end
	touch.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
			dragging={key=i,move=move}
			move(i.Position.X)
		end
	end)
	return function(u,s)
		local pos=math.clamp(u,0,1)
		handle.Position=UDim2.new(pos,0,.5,0)
		fill.Size=UDim2.fromScale(pos,1)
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
table.insert(bindings,input.WindowFocusReleased:Connect(function() dragging=nil end))
local gear=text(eng,"Gear","NEUTRAL",116,9,98,30,12,brass)
button(eng,"RevDn","Q   Reverse",8,9,106,32,function() action("RevDn") end)
button(eng,"RevUp","E   Forward",216,9,106,32,function() action("RevUp") end)
local powerSlider=slider(eng,"Throttle",if remote then "Power" else "W / S    Power",52,101,168,8,function(v)
	if not attr("Ready",false) then return end
	if attr("Emergency",false) then hint("R   Release emergency") return end
	if Reverser==0 then hint("Select a direction") return end
	if Throttle==v*8 then return end
	Throttle=v*8
	if Throttle>0 then Brakef=0 end
	sendpacket()
end)
local brakeSlider=slider(eng,"Brake","F / R    Brake",91,101,168,4,function(v)
	if not attr("Ready",false) or Brakef==v then return end
	Throttle,Brakef=0,v
	sendpacket()
end)
local applied=box(eng,"Application",101,125,168,3,ink)
local bar=box(applied,"Level",0,0,0,3,brass)
button(eng,"Sand","X   Sand",8,146,84,37,function() action("Sand") end)
button(eng,"Drain","V   Drains",98,146,93,37,function() action("Drain") end)
local lamp=text(eng,"Adhesion","",197,146,126,37,11,quiet)
local autoBtn=button(fire,"Auto","AUTO",8,7,96,25,function() aux("Auto",not attr("AutoFireman",true)) end)
local firebox=box(fire,"Grate",8,38,96,59,ink,7,brass)
local coals={}
for i=1,11 do
	local column=box(firebox,"Flame",4+(i-1)*8,54,8,3,red,4)
	column.AnchorPoint=Vector2.new(0,1)
	local g=Instance.new("UIGradient")
	g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,rgb(194,42,15)),ColorSequenceKeypoint.new(.65,rgb(255,169,40)),ColorSequenceKeypoint.new(1,rgb(255,233,118))})
	g.Rotation=90
	g.Parent=column
	coals[i]=column
end
local fireLabel=text(fire,"Firebed","",7,99,98,18,11,brass)
local glassCase=box(fire,"SightGlass",116,9,27,88,ink,6,brass)
local glass=box(glassCase,"Water",4,84,19,1,water,3)
glass.AnchorPoint=Vector2.new(0,1)
for i=1,9 do box(glassCase,"Tick",0,i*8,if i==5 then 16 else 10,1,ivory).ZIndex=glass.ZIndex+1 end
local glassLabel=text(fire,"GlassLevel","",106,99,48,18,11,water)
local stocks=text(fire,"Tender","",6,118,150,37,11,quiet)
button(fire,"Refill","Refill tender",8,157,141,30,function()
	if Seat.AssemblyLinearVelocity.Magnitude>=.4 or Brakef<=.5 then hint("Stop and set brakes to refill") else aux("Refill",true) end
end)
local feedPanel=box(fire,"Firing",154,4,172,186,iron)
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
local startBtns={}
for i,row in {{"Fire","J   Fire"},{"Blower","K   Blower"},{"Pump","P   Pump"}} do
	startBtns[row[1]]=button(root,row[1],row[2],10+(i-1)*112,447,106,32,function() action(row[1]) end)
end
local whistle=button(root,"Whistle","H   Whistle",10,487,99,35)
button(root,"Bell","B   Bell",115,487,79,35,function() if active() then Seat.Controller:FireServer({Signal="B"}) end end)
local dump=button(root,"Emergency","Z   Emergency",200,487,140,35,function() action("Emergency") end)
dump.BackgroundColor3=red
local footer=text(root,"Footer","",7,526,336,20,11,quiet)
local heldSignal
local function stopSignal()
	if not heldSignal then return end
	heldSignal = nil
	if active() then Seat.Controller:FireServer({Signal="H",Down=false}) end
end
whistle.TextColor3 = brass
whistle.InputBegan:Connect(function(key)
	if not active() or heldSignal then return end
	if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
		heldSignal = key
		Seat.Controller:FireServer({Signal="H",Down=true})
	end
end)
table.insert(bindings,input.InputEnded:Connect(function(key) if key == heldSignal then stopSignal() end end))
table.insert(bindings,input.WindowFocusReleased:Connect(stopSignal))
table.insert(bindings,menu.MenuOpened:Connect(stopSignal))
local nextVisual = 0
while script.Parent and Seat.Parent and human and human.Parent do
	task.wait(.05)
	local now = os.clock()
	if held and now >= nextRepeat then
		if not input:IsKeyDown(held) or input:GetFocusedTextBox() or menu.MenuIsOpen then clear()
		else action(map[held]) nextRepeat = now+.22 end
	end
	local speed=math.abs(Seat.AssemblyLinearVelocity:Dot(Seat.CFrame.LookVector))
	local psi,air=attr("BoilerPSI",0),attr("AirPSI",0)
	steamDial(psi)
	speedDial(speed*(56/12)/6.4*3600/5280)
	airDial(air)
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
	if not ready then Throttle,Brakef,held=0,1,nil Reverser=rev end
	local line=attr("BrakeLine",20)*5
	gear.Text=if rev==0 then "NEUTRAL" elseif rev>0 then "FORWARD" else "REVERSE"
	status.Text=if now<warnUntil then warning elseif lowWater then "LOW WATER   •   Injector needed"
		elseif lowFire then "LOW FIRE   •   Feed coal" elseif not ready then instruction
		elseif slide then "WHEEL SLIDE   •   X to sand" elseif slip then "WHEEL SLIP   •   Ease power"
		elseif emergency then "EMERGENCY   •   R to release" elseif vent>0 then "SAFETY VALVE   •   VENTING"
		elseif attr("Drain",false) then "CYLINDER DRAINS OPEN"
		elseif line>0 then (if speed<.5 then "BRAKES SET" else "BRAKING")
		elseif power>0 then "UNDER POWER" elseif speed>.5 then "COASTING" else "READY" 
	status.TextColor3=if emergency or slide or lowWater then rgb(255,126,86) else brass
	loadText.Text=string.format("%s    /    %.1f mph limit    /    %s",if cars==0 then "Light engine" elseif cars==1 then "1 car" else cars.." cars",attr("LimitMPH",50),if auto then "Auto fireman" else "Manual firing")
	powerSlider(power/8,power.."/8")
	brakeSlider(br/4,br.."/4")
	bar.Size=UDim2.fromScale(line/100,1)
	lamp.Text=if attr("Sanding",false) then "SANDING" elseif slip then "SLIP" elseif slide then "SLIDE" else "Brake  "..line.." %"
	autoBtn.Text=if auto then "Auto  →  Manual" else "Manual  →  Auto"
	autoBtn.TextSize=10
	local lit=attr("FireLit",false)
	startBtns.Fire.Text=if lit then "J   Fire lit" else "J   Light fire"
	startBtns.Blower.Text=if attr("Blower",false) then "K   Blower on" else "K   Blower"
	startBtns.Pump.Text=if pump then "P   Pumping" elseif attr("PumpOpen",false) then "P   Pump auto" else "P   Air pump"
	for name,b in startBtns do
		b.BackgroundColor3=if nextStep==name then brass else panel
		b.TextColor3=if nextStep==name then ink else ivory
	end
	view.Text=if remote then "REMOTE" elseif CamToggle then "C   Outside" else "C   Cab view"
	local level=attr("WaterGlass",66)
	local hot=attr("Heat",0)
	footer.Text=string.format("Water %d%%    •    Heat %d%%    •    %s",level,hot,if pump then "Compressor on" elseif attr("Injecting",false) then "Injector on" elseif vent>0 then "Venting" elseif not lit then "Cold & dark" else "No. 90")
	if fire.Visible and now>=nextVisual then
		nextVisual=now+.10
		local bed=attr("Firebed",62)
		glass.Size=UDim2.fromOffset(19,80*level/100)
		glassLabel.Text=level.."%"
		glassLabel.TextColor3=if level<30 then brass else water
		fireLabel.Text="Grate  "..bed.."%"
		for i,col in coals do
			col.Visible=lit and bed>0
			col.Size=UDim2.fromOffset(8,math.min(50,5*bed/100+hot*.43*(.77+.24*math.sin(i+now*9)+.12*math.sin(3*i+now*19))))
		end
		stocks.Text=string.format("Tender coal  %d%%\nTender water  %d%%",attr("TenderCoal",100),attr("TenderWater",100))
		for name,display in manual do
			local value=attr(name,0)
			display(value/100,value.."%")
		end
	end
end
unbind()
