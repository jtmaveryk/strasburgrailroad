-- Common fleet cab. The server resolves each action against the current levers.
local player=game.Players.LocalPlayer
local input=game:GetService("UserInputService")
local menu=game:GetService("GuiService")
local root=script.Parent
local gui=root.Parent
local ref=root:WaitForChild("Seat")
local endTime=os.clock()+5
while not ref.Value and os.clock()<endTime do task.wait(.05) end
local seat=ref.Value
if not seat then gui:Destroy() return end
local human=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
local remote=gui:GetAttribute("RemoteCab")==true
local camera=workspace.CurrentCamera
local cab=seat.Parent:FindFirstChild("Camera")
local function active()
	return gui.Parent and human and human.Health>0 and (remote or human.SeatPart==seat) and seat:IsDescendantOf(workspace)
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
	local label=({"Q   Rev","E   Fwd",if remote then "Power −" else "S   −",if remote then "Power +" else "W   +"})[i]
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
		local tool=player.Character and player.Character:FindFirstChild("Train Remote")
		if tool then tool.Link:FireServer("Release") end
	elseif cab then
		inside=not inside
		camera.CameraType=if inside then Enum.CameraType.Track else Enum.CameraType.Custom
		camera.CameraSubject=if inside then cab else human
	end
end
local viewBtn=item(signals,"Camera",if remote then "Deselect" else "C   Cab view",9,52,96,34,view)
viewBtn.Visible=remote or cab~=nil
local stop=item(signals,"Stop","Stop",111,52,96,34,function() send("Stop") end)
stop.BackgroundColor3=Color3.fromRGB(156,53,34)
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
	viewBtn.Position=UDim2.fromOffset(9,if minimized then 10 else 52)
	stop.Position=UDim2.fromOffset(111,if minimized then 10 else 52)
	resize()
end
fold=item(root,"Fold","U  −",296,7,40,23,toggle)
local shown=0
local map={[Enum.KeyCode.W]="ThrUp",[Enum.KeyCode.S]="ThrDn",[Enum.KeyCode.E]="RevUp",[Enum.KeyCode.Q]="RevDn"}
local held,repeatAt
local function clear() held=nil release() releaseSecond() end
table.insert(links,input.InputBegan:Connect(function(i,processed)
	if processed or not active() or menu.MenuIsOpen or input:GetFocusedTextBox() then return end
	if i.KeyCode==Enum.KeyCode.U then toggle() return end
	if i.KeyCode==Enum.KeyCode.C and not remote then view() return end
	local a=map[i.KeyCode]
	if not a or (remote and a:sub(1,3)=="Thr") then return end
	send(a)
	if a:sub(1,3)=="Thr" then held,repeatAt=i.KeyCode,os.clock()+.43 end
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
	local velocity=seat.AssemblyLinearVelocity.Magnitude
	shown+=(math.min(1,velocity/math.max(1,seat.MaxSpeed))-shown)*.45
	fill.Size=UDim2.fromScale(shown,1)
	speed.Text=string.format("%.1f  studs/s",velocity)
	crew.Text=(if remote then "Remote" else "In cab").."    /    "..n..(if n==1 then " operator" else " operators")
	direction.Text=if rev==1 then "FORWARD" elseif rev==-1 then "REVERSE" else "NEUTRAL"
	meter.Text="Power  "..power.."/8"
	for i,bar in bars do bar.BackgroundColor3=if i<=power then brass else panel end
	bell.BackgroundColor3=if seat:GetAttribute("BellActive") then Color3.fromRGB(98,71,28) else panel
	horn.BackgroundColor3=if seat:GetAttribute("WhistleActive") then Color3.fromRGB(98,71,28) else panel
	task.wait(.075)
end
finish()
