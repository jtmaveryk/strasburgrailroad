-- One button per spoken paragraph. Only create this view for a Lead on board.
local Panel={}
local rgb=Color3.fromRGB
local pine,green,active=rgb(19,37,34),rgb(31,54,49),rgb(39,84,67)
local ink,soft,gold,mint=rgb(250,244,225),rgb(176,196,181),rgb(242,200,124),rgb(138,239,193)
local bold,normal=Enum.Font.GothamBold,Enum.Font.Gotham
local px=UDim2.fromOffset
local function make(kind,parent,props)
	local o=Instance.new(kind)
	if o:IsA("GuiObject") then o.BorderSizePixel=0 o.BackgroundTransparency=1 end
	for k,v in props do o[k]=v end
	o.Parent=parent
	return o
end
local function label(parent,name,caption,x,y,w,h,size,color,font)
	return make("TextLabel",parent,{Name=name,Text=caption,TextSize=size,TextColor3=color,Font=font or normal,
		Position=px(x,y),Size=UDim2.new(1,w,0,h),TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local function clock(seconds)
	return string.format("%d:%02d",math.floor(seconds/60),math.floor(seconds%60))
end

function Panel.new(parent,lines,selectLine,setVolume)
	local gui=make("ScreenGui",parent,{Name="CoachPA",DisplayOrder=9,ResetOnSpawn=false,Enabled=false,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
	local box=make("Frame",gui,{Name="Console",BackgroundTransparency=.025,BackgroundColor3=pine,ClipsDescendants=true})
	make("UICorner",box,{CornerRadius=UDim.new(0,10)})
	make("UIStroke",box,{Color=gold,Transparency=.55})
	local head=make("TextButton",box,{Name="Collapse",Size=UDim2.new(1,0,0,43),Text=""})
	local icon=make("Frame",head,{Name="Waveform",Position=px(14,21),Size=px(20,1)})
	for j,h in {6,13,20,10,5} do
		make("Frame",icon,{Name="Bar",BackgroundColor3=gold,BackgroundTransparency=0,Size=px(2,h),Position=px(4*j-4,-h/2)})
	end
	label(head,"Title","Coach PA",44,0,-112,43,17,ink,bold)
	local toggle=label(head,"Toggle","–",0,0,-14,43,21,gold,bold)
	toggle.TextXAlignment=Enum.TextXAlignment.Right
	local info=label(box,"Status","",14,41,-28,22,13,soft)
	local timer=label(box,"Time","",0,41,-14,22,12,mint,bold)
	timer.TextXAlignment=Enum.TextXAlignment.Right
	local track=make("Frame",box,{Name="Progress",Size=UDim2.new(1,-28,0,3),Position=px(14,70),BackgroundTransparency=0,BackgroundColor3=green})
	local fill=make("Frame",track,{Name="Elapsed",Size=px(0,3),BackgroundTransparency=0,BackgroundColor3=mint})
	local volume=make("Frame",box,{Name="Volume",Position=px(13,78),Size=UDim2.new(1,-26,0,32)})
	local percent=label(volume,"Value","",0,0,0,32,13,ink,bold)
	percent.Size=px(99,32)
	local slider=make("TextButton",volume,{Name="Slider",Text="",Position=px(137,0),Size=UDim2.new(1,-178,1,0)})
	local rail=make("Frame",slider,{Name="Track",Position=px(0,14),Size=UDim2.new(1,0,0,4),BackgroundColor3=green,BackgroundTransparency=0})
	local bar=make("Frame",rail,{Name="Fill",BackgroundColor3=gold,BackgroundTransparency=0})
	local knob=make("Frame",bar,{Name="Knob",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(1,.5),Size=px(12,12),BackgroundColor3=ink,BackgroundTransparency=0})
	make("UICorner",knob,{CornerRadius=UDim.new(1,0)})
	local value,edited,drag=100,-1,nil
	local function display(n)
		value=n
		percent.Text="PA vol.  "..(n/100).."×"
		bar.Size=UDim2.fromScale(if n<=200 then n/400 else .5+.5*math.log(n/200)/math.log(100),1)
	end
	local function change(n,final)
		display(math.clamp(math.round(n),0,20000))
		if final or os.clock()-edited>.1 then
			edited=os.clock()
			setVolume(value)
		end
	end
	for _,step in {-10,10} do
		local b=make("TextButton",volume,{Name=if step<0 then "Down" else "Up",Text=if step<0 then "−" else "+",
			Position=if step<0 then px(96,0) else UDim2.new(1,-32,0,0),Size=px(32,32),
			BackgroundTransparency=0,BackgroundColor3=green,TextColor3=gold,Font=bold,TextSize=19})
		make("UICorner",b,{CornerRadius=UDim.new(0,6)})
		b.Activated:Connect(function()
			local base=if step<0 then value-1 else value
			change(value+step*(if base>=2000 then 100 elseif base>=200 then 10 else 1),true)
		end)
	end
	local input=game:GetService("UserInputService")
	local function adjust(x,final)
		-- Reserve half the travel for ordinary 0–2x adjustments.
		local t=math.clamp((x-slider.AbsolutePosition.X)/math.max(1,slider.AbsoluteSize.X),0,1)
		local n=if t<=.5 then 400*t else 200*100^(2*t-1)
		local step=if n>=2000 then 100 elseif n>=200 then 10 else 5
		change(math.round(n/step)*step,final)
	end
	slider.InputBegan:Connect(function(key)
		if key.UserInputType==Enum.UserInputType.MouseButton1 or key.UserInputType==Enum.UserInputType.Touch then
			drag=key
			adjust(key.Position.X,false)
		end
	end)
	local move=input.InputChanged:Connect(function(key)
		if drag and (key==drag or (drag.UserInputType==Enum.UserInputType.MouseButton1 and key.UserInputType==Enum.UserInputType.MouseMovement)) then
			adjust(key.Position.X,false)
		end
	end)
	local release=input.InputEnded:Connect(function(key)
		if drag==key then drag=nil adjust(key.Position.X,true) end
	end)
	gui.Destroying:Connect(function() move:Disconnect() release:Disconnect() end)
	display(100)
	local list=make("ScrollingFrame",box,{Name="Script",Size=UDim2.new(1,-14,1,-130),Position=px(9,118),
		ScrollBarThickness=3,ScrollBarImageColor3=gold,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
		ScrollingDirection=Enum.ScrollingDirection.Y,ElasticBehavior=Enum.ElasticBehavior.Never})
	make("UIListLayout",list,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,5)})
	local rows={}
	local previous
	local order=0
	local function section(caption,color,size)
		order+=1
		local title=label(list,"Heading","  "..caption,0,0,-6,24,size,color,bold)
		title.LayoutOrder=order
	end
	local route={["01"]="TO PARADISE",["11"]="PARADISE",["12"]="TO EAST STRASBURG"}
	for i,line in lines do
		local number=line.key:sub(1,2)
		if previous~=number then
			local heading=route[number]
			if heading then section(heading,gold,12) end
			section(number.."   "..line.title,ink,13)
			previous=number
		end
		order+=1
		local ready=line.id>0
		local button=make("TextButton",list,{Name=line.key,Text="",AutoButtonColor=false,LayoutOrder=order,
			Size=UDim2.new(1,-6,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=green,BackgroundTransparency=if ready then 0 else .58})
		make("UICorner",button,{CornerRadius=UDim.new(0,6)})
		make("UIPadding",button,{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,11),PaddingRight=UDim.new(0,11)})
		local mark=label(button,"Action",if ready then "▶" else "·",0,0,0,18,if ready then 14 else 19,if ready then gold else soft,bold)
		mark.Size=px(34,18)
		mark.TextXAlignment=Enum.TextXAlignment.Center
		local scriptText=label(button,"Paragraph",line.text,34,0,-34,0,15,if ready then ink else soft)
		scriptText.TextTruncate=Enum.TextTruncate.None
		scriptText.TextWrapped=true
		scriptText.AutomaticSize=Enum.AutomaticSize.Y
		scriptText.LineHeight=1.12
		rows[i]={button=button,mark=mark}
		if ready then
			button.Activated:Connect(function() selectLine(i) end)
			button.MouseEnter:Connect(function()
				if button.BackgroundColor3~=active then button.BackgroundColor3=rgb(47,77,66) end
			end)
			button.MouseLeave:Connect(function()
				if button.BackgroundColor3~=active then button.BackgroundColor3=green end
			end)
		else
			button.Selectable=false
		end
	end
	local current,folded=nil,false
	local stop=make("TextButton",box,{Name="Stop",Size=px(76,31),Position=UDim2.new(1,-115,0,6),
		BackgroundColor3=active,BackgroundTransparency=0,Text="■  Stop",TextColor3=mint,Font=bold,TextSize=13,Visible=false})
	make("UICorner",stop,{CornerRadius=UDim.new(0,6)})
	stop.Activated:Connect(function()
		if current then selectLine(current) end
	end)
	local function layout()
		local sz=gui.AbsoluteSize
		local small=sz.X<670 or sz.Y<500
		local h=math.min(407,math.floor(sz.Y*(if small then .68 else .56)))
		local bottom=if small then 0 else 1
		box.AnchorPoint=Vector2.new(1,bottom)
		box.Position=UDim2.new(1,-12,bottom,if small then 10 else -53)
		box.Size=px(math.min(sz.X-24,if folded then (if current then 276 else 164) else 345),
			if folded then (if current then 84 else 43) else h)
		list.Visible=not folded
		volume.Visible=not folded
		info.Visible=not folded or current~=nil
		track.Visible=info.Visible
		timer.Visible=current~=nil
		stop.Visible=current~=nil
		toggle.Text=if folded then "+" else "–"
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	head.Activated:Connect(function() folded=not folded layout() end)
	layout()
	local api={gui=gui}
	function api.update(index,elapsed,level)
		if not drag and os.clock()-edited>.25 and level~=value then display(level) end
		if current~=index then
			if current then
				local prev=rows[current]
				prev.button.BackgroundColor3=green
				prev.mark.Text,prev.mark.TextColor3="▶",gold
			end
			current=index
			if current then
				local row=rows[current]
				row.button.BackgroundColor3=active
				row.mark.Text,row.mark.TextColor3="■",mint
				local top=row.button.AbsolutePosition.Y-list.AbsolutePosition.Y
				if not folded and (top<0 or top+row.button.AbsoluteSize.Y>list.AbsoluteSize.Y) then
					list.CanvasPosition=Vector2.new(0,math.max(0,list.CanvasPosition.Y+top-26))
				end
			end
			layout()
		end
		if index then
			local line=lines[index]
			local t=math.clamp(elapsed,0,line.seconds)
			info.Text,info.TextColor3=line.key.."   "..line.title,mint
			info.Size=UDim2.new(1,-118,0,22)
			timer.Text=clock(t).." / "..clock(math.round(line.seconds))
			fill.Size=UDim2.fromScale(t/line.seconds,1)
		else
			info.Text,info.TextColor3="Select a paragraph to play. Select again to stop.",soft
			info.Size=UDim2.new(1,-28,0,22)
			fill.Size=UDim2.fromScale(0,1)
			timer.Text=""
		end
	end
	return api
end
return Panel
