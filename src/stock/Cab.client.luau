-- Common fleet cab. The server resolves each action against the current levers.
local player=game.Players.LocalPlayer
local input=game:GetService("UserInputService")
local menu=game:GetService("GuiService")
local root=script.Parent
local gui=root.Parent
local ref=root:WaitForChild("Seat")
local endTime=os.clock()+5
while not ref.Value and os.clock()<endTime do task.wait(.05) end
local seat=if gui:GetAttribute("RemoteCab") then gui:WaitForChild("RemoteState",5) else ref.Value
if not seat then gui:Destroy() return end
local human=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local remote=gui:GetAttribute("RemoteCab")==true
local camera=workspace.CurrentCamera
local cab=seat.Parent:FindFirstChild("Camera")
local function active()
	return gui.Parent and human and human.Health>0 and (remote or (human.SeatPart==seat and seat:IsDescendantOf(workspace)))
end
local function send(a)
	if active() then seat.Controller:FireServer({Action=a}) end
end
for _,o in root:GetChildren() do if o:IsA("GuiObject") then o.Visible=false end end
local ink,panel,brass,cream=Color3.fromRGB(13,24,23),Color3.fromRGB(43,66,59),Color3.fromRGB(238,191,112),Color3.fromRGB(249,239,206)
local function round(obj)
	local c=Instance.new("UICorner",obj)
	c.CornerRadius=UDim.new(0,7)
end
root.Style=Enum.FrameStyle.Custom
local function plate(o,w,h)
	o.BackgroundTransparency,o.BorderSizePixel,o.BackgroundColor3=.08,0,Color3.fromRGB(32,45,46)
	o.AnchorPoint,o.Size=Vector2.new(.5,1),UDim2.fromOffset(w,h)
	round(o)
	Instance.new("UIStroke",o).Color=Color3.fromRGB(180,142,80)
	local gradient=Instance.new("UIGradient",o)
	gradient.Rotation=90
	gradient.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(99,105,111))
	Instance.new("UIScale",o)
end
plate(root,346,86)
local desk=Instance.new("Frame",gui)
local signals=Instance.new("Frame",gui)
desk.Name,signals.Name="Driver","Signals"
plate(desk,256,96)
plate(signals,216,96)
local minimized=false
local function resize()
	local v=camera.ViewportSize
	local tall=v.X<690 and v.Y>v.X
	local fit=math.clamp(math.min(v.X/(if tall then 520 else 942),(v.Y-124)/130),.28,1.06)
	local margin=if v.Y<530 then 51 else 70
	local pad=math.max(9,math.floor(20*fit))
	local edge=margin+(if tall then 94 else 0)
	root.UIScale.Scale=math.min(1.06,(v.X-20)/346,if tall then 1 else fit)
	desk.UIScale.Scale,signals.UIScale.Scale=fit,fit
	root.Position=UDim2.new(.5,0,1,-margin)
	desk.Position=UDim2.new(0,pad+128*fit,1,-edge)
	signals.Position=UDim2.new(1,-pad-108*fit,1,-edge)
	desk.Visible=not minimized
end
resize()
local links={camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)}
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
local function item(parent,name,caption,x,y,w,h,callback)
	local b=Instance.new(if callback then "TextButton" else "TextLabel")
	b.Name=name
	b.Size,b.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
	b.BackgroundTransparency=if callback then 0 else 1
	b.BackgroundColor3,b.TextColor3,b.BorderSizePixel=panel,cream,0
	b.Text,b.TextSize,b.Font=caption,13,Enum.Font.GothamMedium
	b.TextTruncate=Enum.TextTruncate.AtEnd
	b.ZIndex=5
	b.Parent=parent
	if callback then keycap(b,caption) round(b) b.Activated:Connect(callback) end
	return b
end
local title=item(root,"Nameplate",root.TrainName.Text,10,8,275,22)
title.TextColor3,title.Font=brass,Enum.Font.GothamBold
title.TextXAlignment=Enum.TextXAlignment.Left
local speed=item(root,"Velocity","",10,33,132,37)
speed.TextSize,speed.Font=18,Enum.Font.GothamBold
local crew=item(root,"Crew","",141,53,198,24)
crew.TextSize=11
local scaleTrack=Instance.new("Frame",root)
scaleTrack.Position,scaleTrack.Size=UDim2.fromOffset(146,38),UDim2.fromOffset(184,6)
scaleTrack.BackgroundColor3,scaleTrack.BorderSizePixel=ink,0
local fill=Instance.new("Frame",scaleTrack)
fill.Size,fill.BackgroundColor3,fill.BorderSizePixel=UDim2.fromScale(0,1),brass,0
for i=0,10 do
	local tick=Instance.new("Frame",scaleTrack)
	tick.Position,tick.Size=UDim2.new(i/10,0,1,2),UDim2.fromOffset(1,if i%5==0 then 6 else 3)
	tick.BackgroundColor3,tick.BorderSizePixel=brass,0
end
local direction=item(desk,"Direction","",84,9,88,31)
local meter=item(desk,"Regulator","",84,56,88,31)
direction.TextColor3,meter.TextColor3=brass,brass
for i,a in {"RevDn","RevUp","ThrDn","ThrUp"} do
	local label=({"Q   Rev","E   Fwd","S   −","W   +"})[i]
	item(desk,a,label,if i%2==1 then 9 else 173,if i<=2 then 9 else 56,74,31,function() send(a) end)
end
local bars={}
for i=1,8 do
	local bar=Instance.new("Frame")
	bar.Size,bar.Position=UDim2.fromOffset(26,5),UDim2.fromOffset(9+(i-1)*30,46)
	bar.BackgroundColor3,bar.BorderSizePixel,bar.ZIndex=panel,0,5
	bar.Parent=desk
	bars[i]=bar
end
local heldSignal,secondHeld
local secondary=not remote and seat:GetAttribute("SecondaryWhistle")==true
local horn=item(signals,"Horn",if seat:GetAttribute("StockKeyH")=="Horn" then "H   Horn" else "H   Whistle",9,10,96,34,function() end)
local bell=item(signals,"Bell","B   Bell",111,10,96,34,function() seat.Controller:FireServer({Signal="B"}) end)
horn.Visible=seat:GetAttribute("StockKeyH")~=nil
bell.Visible=seat:GetAttribute("StockKeyB")~=nil
local second=item(signals,"AuxWhistle","Second whistle",9,94,198,32,function() end)
second.Visible=secondary
if secondary then signals.Size=UDim2.fromOffset(216,136) end
local function releaseSecond()
	if not secondHeld then return end
	secondHeld=nil
	second.BackgroundColor3=panel
	if seat.Parent then seat.RemoteEvent:FireServer({Whistle2=false}) end
end
second.InputBegan:Connect(function(i)
	if secondary and active() and not secondHeld and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then
		secondHeld=i
		second.BackgroundColor3=Color3.fromRGB(102,76,35)
		seat.RemoteEvent:FireServer({Whistle2=true})
	end
end)
local function release()
	if heldSignal then
		heldSignal=nil
		if seat.Parent then seat.Controller:FireServer({Signal="H",Button=true,Down=false}) end
	end
end
horn.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
		heldSignal=i
		seat.Controller:FireServer({Signal="H",Button=true,Down=true})
	end
end)
local inside=false
local function view()
	if remote then
		seat.Controller:FireServer("Deselect")
	elseif cab then
		inside=not inside
		camera.CameraType=if inside then Enum.CameraType.Track else Enum.CameraType.Custom
		camera.CameraSubject=if inside then cab else human
	end
end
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
local viewBtn=item(signals,"Camera",if remote then "Deselect" else "C   Cab view",9,52,96,34,view)
viewBtn.Visible=remote or cab~=nil
local stop=item(signals,"Stop","Stop",111,52,96,34,function() send("Stop") end)
stop.BackgroundColor3=Color3.fromRGB(156,53,34)
local deleteBtn
if remote then
	deleteBtn=viewBtn:Clone()
	deleteBtn.Name,deleteBtn.Text="Delete","Delete"
	deleteBtn.Size=UDim2.fromOffset(60,34)
	deleteBtn.Parent=signals
	bindDelete(deleteBtn,seat.Controller)
	viewBtn.Position,viewBtn.Size=UDim2.fromOffset(74,52),UDim2.fromOffset(73,34)
	stop.Position,stop.Size=UDim2.fromOffset(152,52),UDim2.fromOffset(55,34)
end
local fold
local function toggle()
	minimized=not minimized
	release()
	releaseSecond()
	second.Visible=secondary and not minimized
	fold.Text=if minimized then "U  +" else "U  −"
	horn.Visible=not minimized and seat:GetAttribute("StockKeyH")~=nil
	bell.Visible=not minimized and seat:GetAttribute("StockKeyB")~=nil
	signals.Size=UDim2.fromOffset(216,if minimized then 54 elseif secondary then 136 else 96)
	local y=if minimized then 10 else 52
	viewBtn.Position=UDim2.fromOffset(if remote then 74 else 9,y)
	stop.Position=UDim2.fromOffset(if remote then 152 else 111,y)
	if deleteBtn then deleteBtn.Position=UDim2.fromOffset(9,y) end
	resize()
end
fold=item(root,"Fold","U  −",296,7,40,23,toggle)
local shown=0
local map={[Enum.KeyCode.E]="RevUp",[Enum.KeyCode.Q]="RevDn"}
local held,repeatAt
local function refreshMotionKeys()
	held=nil
	local enabled=not remote or (human~=nil and human.Sit and human.SeatPart~=nil)
	map[Enum.KeyCode.W]=if enabled then (if remote then "BlendUp" else "ThrUp") else nil
	map[Enum.KeyCode.S]=if enabled then (if remote then "BlendDown" else "ThrDn") else nil
	for _,button in {desk.ThrDn,desk.ThrUp} do
		button.Key.Visible=enabled
		button.Caption.Visible=enabled
		button.Text=if enabled then "" else "Power "..button.Caption.Text
	end
end
if remote and human then
	table.insert(links,human:GetPropertyChangedSignal("SeatPart"):Connect(refreshMotionKeys))
	table.insert(links,human:GetPropertyChangedSignal("Sit"):Connect(refreshMotionKeys))
end
refreshMotionKeys()
local function clear() held=nil release() releaseSecond() end
table.insert(links,input.InputBegan:Connect(function(i,processed)
	if processed or not active() or menu.MenuIsOpen or input:GetFocusedTextBox() then return end
	if i.KeyCode==Enum.KeyCode.U then toggle() return end
	if i.KeyCode==Enum.KeyCode.C and not remote then view() return end
	local a=map[i.KeyCode]
	if not a then return end
	send(a)
	if i.KeyCode==Enum.KeyCode.W or i.KeyCode==Enum.KeyCode.S then held,repeatAt=i.KeyCode,os.clock()+.43 end
end))
table.insert(links,input.InputEnded:Connect(function(i)
	if i==heldSignal then release() end
	if i==secondHeld then releaseSecond() end
	if i.KeyCode==held then held=nil end
end))
table.insert(links,input.WindowFocusReleased:Connect(clear))
table.insert(links,menu.MenuOpened:Connect(clear))
table.insert(links,input.TextBoxFocused:Connect(clear))
local function finish()
	clear()
	if inside then view() end
	for _,link in links do link:Disconnect() end
end
script.Destroying:Connect(finish)
root.Visible=true
while gui.Parent and seat.Parent and human and human.Health>0 do
	if held and os.clock()>repeatAt then
		if input:IsKeyDown(held) and active() then send(map[held]) repeatAt=os.clock()+.22 else held=nil end
	end
	local power=seat:GetAttribute("Regulator") or 0
	local rev=seat:GetAttribute("Direction") or 0
	local n=seat:GetAttribute("OperatorCount") or 1
	if not remote then viewBtn.Caption.Text=if inside then "Outside" else "Cab view" end
	local velocity=if remote then seat:GetAttribute("Speed") or 0 else seat.AssemblyLinearVelocity.Magnitude
	local limit=if remote then seat:GetAttribute("SpeedMax") or 1 else seat.MaxSpeed
	shown+=(math.min(1,velocity/math.max(1,limit))-shown)*.45
	fill.Size=UDim2.fromScale(shown,1)
	speed.Text=string.format("%.1f  studs/s",velocity)
	crew.Text=(if remote then seat:GetAttribute("TrainId") or "Remote" else "In cab").."    /    "..n..(if n==1 then " operator" else " operators")
	direction.Text=if rev==1 then "FORWARD" elseif rev==-1 then "REVERSE" else "NEUTRAL"
	meter.Text="Power  "..power.."/8"
	for i,bar in bars do bar.BackgroundColor3=if i<=power then brass else panel end
	bell.BackgroundColor3=if seat:GetAttribute("BellActive") then Color3.fromRGB(98,71,28) else panel
	horn.BackgroundColor3=if seat:GetAttribute("WhistleActive") then Color3.fromRGB(98,71,28) else panel
	task.wait(.075)
end
finish()
