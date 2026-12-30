-- Pilot cab for No. 90. The fleet's other cabs continue to use Cab.client.luau.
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
local Brakef=1
local CamToggle = false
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
	if name=="RevUp" or name=="RevDn" then
		if (Seat:GetAttribute("Regulator") or 0)~=0 then hint("Close throttle first") return end
		if Seat.AssemblyLinearVelocity.Magnitude>.65 then hint("Stop to shift") return end
	elseif name=="ThrUp" then
		if Seat:GetAttribute("Emergency") then hint("R   Release emergency") return end
		if (Seat:GetAttribute("Direction") or 0)==0 then hint("Choose E or Q to move") return end
	elseif name=="Apply" or name=="Emergency" then held=nil end
	warnUntil=0
	intent(name)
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
-- Split a shortcut from its caption without shrinking the button's hit area.
local function keycap(btn,caption)
	local key,label=caption:match("^([A-Z])%s+(.+)$")
	if not key then return end
	local width=btn.Size.X.Offset
	local compact=width<48
	local size=if compact then 16 elseif width<75 then 17 else 19
	local inset=if compact then 3 elseif width<75 then 4 else 6
	local chip=Instance.new("TextLabel")
	chip.Name="Key"
	chip.AnchorPoint=Vector2.new(0,.5)
	chip.Position=UDim2.new(0,inset,.5,0)
	chip.Size=UDim2.fromOffset(size,size)
	chip.Text,chip.Font,chip.TextSize=key,Enum.Font.GothamBold,if compact then 10 else 11
	chip.TextColor3=Color3.fromRGB(255,232,181)
	chip.BackgroundColor3=Color3.fromRGB(17,25,26)
	chip.BorderSizePixel,chip.ZIndex=0,btn.ZIndex+1
	Instance.new("UICorner",chip).CornerRadius=UDim.new(0,4)
	local edge=Instance.new("UIStroke",chip)
	edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	edge.Color,edge.Transparency=Color3.fromRGB(218,184,122),.55
	chip.Parent=btn
	local name=Instance.new("TextLabel")
	name.Name="Caption"
	name.BackgroundTransparency,name.ZIndex=1,chip.ZIndex
	name.Position=UDim2.fromOffset(inset+size+1,0)
	name.Size=UDim2.new(1,-inset-size-3,1,0)
	name.Text,name.Font,name.TextColor3=label,btn.Font,btn.TextColor3
	name.TextScaled=true
	Instance.new("UITextSizeConstraint",name).MaxTextSize=if compact then 14 elseif width<75 then 11 else 12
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
local eng=unit("Driver",234,220)
local instruments=unit("Steam",234,250)
local fire=unit("Fireman",338,229)
local tray=unit("Quick",206,46)
local minimal=false
fire.Visible=false
local function resize()
	local v=Camera.ViewportSize
	local tall=v.X<690 and v.Y>v.X
	local margin=if v.Y<530 then 51 else 70
	local f=math.clamp(math.min(v.X/(if tall then 516 else 942),(v.Y-margin-52)/306),.25,1.06)
	local center=math.min(1.06,(v.X-20)/386,if tall then 1 else f)
	local pad=math.max(9,math.floor(20*f))
	local base=margin+(if tall then math.ceil(96*center) else 0)
	for _,o in {eng,instruments,fire,tray} do o.UIScale.Scale=f end
	root.UIScale.Scale=center
	root.Position=UDim2.new(.5,0,1,-margin)
	eng.Position=UDim2.new(0,pad+117*f,1,-base)
	instruments.Position=UDim2.new(1,-pad-117*f,1,-base)
	tray.Position=UDim2.new(1,-pad-103*f,1,-base)
	local fireScale=if tall then f else math.min(f,(v.X/2-pad-193*center-8)/338)
	fire.UIScale.Scale=math.max(.2,fireScale)
	fire.Position=UDim2.new(1,-pad-169*fire.UIScale.Scale,1,-base)
	eng.Visible=not minimal and not (tall and fire.Visible)
	instruments.Visible=not minimal and not fire.Visible
	tray.Visible=minimal
end
resize()
table.insert(bindings,Camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
local function viewAction()
	if remote then
		local t=player.Character and player.Character:FindFirstChild("Train Remote")
		if t then t.Link:FireServer("Release") end
	else action("View") end
end
local view=button(instruments,"View",if remote then "Deselect" else "C   Cab view",122,206,99,32,viewAction)
local quickView=button(tray,"View",if remote then "Deselect" else "C   Cab view",107,8,87,30,viewAction)
button(tray,"Emergency","Z   E-brake",12,8,90,30,function() action("Emergency") end).BackgroundColor3=red
local title=text(root,"Nameplate","Nº 90",10,6,84,20,16,brass)
title.Font=Enum.Font.Garamond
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
for i=0,25 do
	local x=math.round(i*246/25)
	box(scaleBar,"Tick",x,9,1,if i%5==0 then 7 else 3,if i%5==0 then brass else quiet)
	if i%5==0 then text(scaleBar,"Graduation",tostring(i*2),x-10,16,20,12,10,quiet) end
end
local loadText=text(root,"Consist","",108,65,266,16,10,quiet)
local function showFire(v)
	fire.Visible=v
	resize()
end
local count=text(instruments,"Crew","",14,7,206,19,11,brass)
count.Font=Enum.Font.GothamBold
local steamLamp=light(instruments,"Steam",17,12)
local airLamp=light(instruments,"Air",209,12)
local function dial(name,x,y,d,maximum,step,unit)
	local ring=box(instruments,name,x,y,d,d,brass,d)
	shade(ring,rgb(255,251,231),rgb(151,111,68))
	local face=box(ring,"Face",3,3,d-6,d-6,ivory,d)
	shade(face,Color3.new(1,1,1),rgb(229,222,204))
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
local steamDial=dial("Steam",14,30,96,250,50,"PSI")
local airDial=dial("Air",124,30,96,150,30,"PSI")
text(instruments,"BoilerTitle","B O I L E R",14,127,96,17,10,ivory)
text(instruments,"AirTitle","B R A K E   A I R",124,127,96,17,10,ivory)
local waterFill=box(box(instruments,"Glass",18,149,91,4,shadow,2),"Level",0,0,0,4,water,2)
local heatFill=box(box(instruments,"Heat",125,149,91,4,shadow,2),"Level",0,0,0,4,copper,2)
local waterLabel=text(instruments,"Water","",11,154,104,17,10,water)
local fireLabelSmall=text(instruments,"Temperature","",120,154,104,17,10,copper)
local fireButton=button(instruments,"Fireman","Fireman",13,206,102,32,function() showFire(true) end)
fireButton.TextColor3=brass
local startsMini={}
for i,k in {"Fire","Blower","Pump"} do
	startsMini[k]=button(instruments,k,({"J  Fire","K  Blower","P  Air"})[i],13+(i-1)*71,174,66,27,function() action(k) end)
	startsMini[k].TextSize=11
end
local system=text(instruments,"System","",12,174,210,27,12,quiet)
local gear=text(eng,"Gear","NEUTRAL",77,11,80,31,12,brass)
gear.Font=Enum.Font.GothamBold
button(eng,"RevDn","Q   Rev",13,11,62,31,function() action("RevDn") end)
button(eng,"RevUp","E   Fwd",159,11,62,31,function() action("RevUp") end)
line(eng,14,49,206)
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
	local driver=at==eng
	local value=text(at,name.."Value","0",x+w+10,y,46,28,12,brass)
	local display=0
	if driver then
		place(cap,15,y-12,138,17)
		place(value,159,y-12,62,17)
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
	local lastValue
	local function move(px)
		local u=math.clamp((px-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
		local value=math.round(u*steps)/steps
		if value~=lastValue then lastValue=value callback(value) end
	end
	touch.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
			lastValue=nil
			dragging={key=i,move=move}
			move(i.Position.X)
		end
	end)
	return function(u,s)
		local pos=math.clamp(u,0,1)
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
table.insert(bindings,input.WindowFocusReleased:Connect(function() dragging=nil end))
local powerSlider=slider(eng,"Throttle",if remote then "Power" else "W / S    Power",66,20,194,8,function(v)
	if not attr("Ready",false) then return end
	if attr("Emergency",false) then hint("R   Release emergency") return end
	if attr("Direction",0)==0 then hint("Select a direction") return end
	intent("Power",v)
end)
local brakeSlider=slider(eng,"Brake","F / R    Brake",106,20,194,4,function(v)
	if attr("Emergency",false) and v<1 then intent("Release")
	elseif attr("Ready",false) then intent("Brake",v) end
end)
local bar=box(box(eng,"AirLine",20,131,194,2,shadow),"Applied",0,0,0,2,copper)
local whistle=button(eng,"Whistle","H  Whistle",13,142,80,30)
local bellBtn=button(eng,"Bell","B  Bell",98,142,59,30,function() if active() then Seat.Controller:FireServer({Signal="B"}) end end)
local sandBtn=button(eng,"Sand","X  Sand",162,142,59,30,function() action("Sand") end)
button(eng,"Drain","V  Drains",13,178,80,30,function() action("Drain") end)
local dump=button(eng,"Emergency","Z   E-BRAKE",98,178,123,30,function() action("Emergency") end)
dump.Caption.Font=Enum.Font.GothamBold
dump.BackgroundColor3=red
shade(dump,Color3.new(1,1,1),rgb(187,177,171))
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
button(bedPanel,"Refill","Refill tender",8,157,141,30,function()
	if Seat.AssemblyLinearVelocity.Magnitude>=.4 or Brakef<=.5 then hint("Stop and set brakes to refill") else aux("Refill",true) end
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
	fold.Caption.Text=if minimal then "+" else "−"
	resize()
end
fold.Activated:Connect(toggle)
table.insert(bindings,input.InputBegan:Connect(function(i,processed)
	if not processed and i.KeyCode==Enum.KeyCode.U and active() and not input:GetFocusedTextBox() then toggle() end
end))
local function pressSignal(key)
	if not active() or heldSignal then return end
		if attr("BoilerPSI",0)<40 then hint("Whistle needs 40 psi") return end
	if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
		heldSignal = key
		Seat.Controller:FireServer({Signal="H",Button=true,Down=true})
	end
end
whistle.InputBegan:Connect(pressSignal)
table.insert(bindings,input.InputEnded:Connect(function(key) if key == heldSignal then stopSignal() end end))
table.insert(bindings,input.WindowFocusReleased:Connect(stopSignal))
table.insert(bindings,menu.MenuOpened:Connect(stopSignal))
local nextVisual,shownSpeed = 0,0
while script.Parent and Seat.Parent and human and human.Parent do
	task.wait(.05)
	local now = os.clock()
	if held and now >= nextRepeat then
		if not input:IsKeyDown(held) or input:GetFocusedTextBox() or menu.MenuIsOpen then clear()
		else action(map[held]) nextRepeat = now+.22 end
	end
	local speed=math.abs(Seat.AssemblyLinearVelocity:Dot(Seat.CFrame.LookVector))
	local psi,air=attr("BoilerPSI",0),attr("AirPSI",0)
	if instruments.Visible then
		steamDial(psi)
		airDial(air)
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
	if not ready then held=nil end
	local users=attr("OperatorCount",1)
	count.Text=if users>1 then "Nº 90    /    "..users.." OPERATORS" elseif remote then "Nº 90    /    REMOTE" else "S T R A S B U R G    /    90"
	count.TextColor3=if users>1 then water else quiet
	bellBtn.BackgroundColor3=if attr("BellActive",false) then rgb(121,91,41) else panel
	whistle.BackgroundColor3=if attr("WhistleActive",false) then rgb(121,91,41) else panel
	local line=attr("BrakeLine",20)*5
	gear.Text=if rev==0 then "NEUTRAL" elseif rev>0 then "FORWARD" else "REVERSE"
	status.Text=if emergency then "EMERGENCY   •   R to release" elseif now<warnUntil then warning elseif lowWater then "LOW WATER   •   Injector needed"
		elseif lowFire then "LOW FIRE   •   Feed coal" elseif not ready then instruction
		elseif slide then "WHEEL SLIDE   •   X to sand" elseif slip then "WHEEL SLIP   •   Ease power"
		elseif vent>0 then "SAFETY VALVE   •   VENTING"
		elseif attr("Drain",false) then "CYLINDER DRAINS OPEN"
		elseif line>0 then (if speed<.5 then "BRAKES SET" else "BRAKING")
		elseif power>0 then "UNDER POWER" elseif speed>.5 then "COASTING" else "READY" 
	status.TextColor3=if emergency or slide or lowWater then rgb(255,126,86) else brass
	loadText.Text=string.format("%s    /    %.1f mph limit    /    %s",if cars==0 then "Light engine" elseif cars==1 then "1 car" else cars.." cars",attr("LimitMPH",50),if auto then "Auto fireman" else "Manual firing")
	powerSlider(power/8,power.."/8")
	brakeSlider(br/4,br.."/4")
	bar.Size=UDim2.fromScale(line/100,1)
	local mph=speed*(56/12)/6.4*3600/5280
	shownSpeed+=(mph-shownSpeed)*.5
	speedNow.Text=string.format("%.1f",mph)
	local x=math.clamp(shownSpeed/50,0,1)
	speedFill.Size=UDim2.fromScale(x,1)
	marker.Position=UDim2.new(x,-1,0,-3)
	stopLine.Position=UDim2.new(math.clamp(attr("LimitMPH",50)/50,0,1),-1,0,-2)
	local alert=emergency or slide or slip or lowWater
	local pulse=.5+.5*math.sin(now*7)
	if alert then status.TextColor3=copper:Lerp(ivory,.5*pulse) end
	if users>1 then title.Text=users.." crew" else title.Text="Nº 90" end
	if fire.Visible then loadText.Text=string.format("Boiler %d psi    /    Air %d psi    /    %.1f mph limit",psi,air,attr("LimitMPH",50)) end
	if minimal then loadText.Text=string.format("%s    /    Power %d    /    Brake %d    /    %.1f mph limit",gear.Text,power,br,attr("LimitMPH",50)) end
	steamLamp(attr("FireLit",false) or psi>=40,if psi>=160 then water else brass,.86-.14*pulse)
	airLamp(pump or air>=90,if air>=90 then water else brass,if pump then .84-.14*pulse else .86)
	autoBtn.Text=if auto then "Set manual" else "Set auto"
	autoBtn.TextSize=12
	for name,b in startsMini do
		b.Visible=not ready
		b.BackgroundColor3=if nextStep==name then brass:Lerp(ivory,pulse*.24) else panel
		b.Caption.TextColor3=if nextStep==name then ink else ivory
	end
	system.Visible=ready
	system.Text=if vent>0 then "Safety valve venting" elseif pump then "Air compressor running" elseif attr("Injecting",false) then "Injector running" else (if auto then "Automatic firing" else "Manual firing")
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
	if fire.Visible and now>=nextVisual then
		nextVisual=now+.10
		firingTitle.Text=if auto then "Fireman    /    Automatic" else "Fireman    /    Manual"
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
