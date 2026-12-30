-- Seated handles for Engineer V2. The stock cab supplies its existing V2
-- command handlers. These targets never write to the train or the motors.
local RunService = game:GetService("RunService")
local brass = Color3.fromRGB(244,198,119)
local ivory = Color3.fromRGB(255,241,207)
local dark = Color3.fromRGB(20,34,34)

local function label(parent, name, x, y, w, h, text, size, color, clickable)
	local item = Instance.new(if clickable then "TextButton" else "TextLabel")
	item.Name, item.Text = name, text
	item.AnchorPoint = Vector2.new(.5,.5)
	item.Position, item.Size = UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
	item.BorderSizePixel, item.BackgroundTransparency = 0, 1
	item.TextColor3, item.TextSize, item.Font = color, size, Enum.Font.GothamBold
	item.ZIndex = 10
	item.Parent = parent
	return item
end

local function plate(item, radius)
	item.BackgroundColor3, item.BackgroundTransparency = dark, .08
	Instance.new("UICorner",item).CornerRadius = UDim.new(0,radius)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode, edge.Color = Enum.ApplyStrokeMode.Border, brass
	edge.Parent = item
end

-- Each dial is drawn just behind its existing moving needle. Order and
-- ranges match the physical instruments animated by BerkshireMotion.
local dials = {
	{"STEAM",300,6}, {"AIR",160,4,true}, {"PIPE",160,4,true},
	{"MPH",100,5}, {"AIR",160,4,true}, {"PIPE",160,4,true}, {"STEAM",300,6},
}
local function scale(parent, part, spec)
	local face = Instance.new("SurfaceGui")
	face.Name, face.Adornee, face.Face = part.Name, part, Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(300,300)
	face.LightInfluence = .15
	local color = if spec[4] then ivory else dark
	local steps = spec[3]*5
	for i=0,steps do
		local angle = math.rad(270*(i/steps-.5))
		local x,y = math.sin(angle),-math.cos(angle)
		local major = i%5==0
		local r = if major then 130 else 138
		local tick = Instance.new("Frame")
		tick.Name = "Tick"
		tick.BackgroundColor3, tick.BorderSizePixel = color,0
		tick.Size = UDim2.fromOffset(if major then 5 else 3, if major then 25 else 12)
		tick.AnchorPoint = Vector2.new(.5,.5)
		tick.Position = UDim2.fromOffset(150+x*r,150+y*r)
		tick.Rotation = math.deg(angle)
		tick.Parent = face
		if major then
			label(face,"Value",150+x*88,150+y*88,60,28,tostring(i*spec[2]/steps),24,color)
		end
	end
	label(face,"Unit",150,230,90,28,spec[1],23,color)
	if spec[1]~="MPH" then label(face,"Pressure",150,253,72,20,"PSI",17,color) end
	face.Parent = parent
	return face
end

return function(gui, seat, action, attr, aux, hint, active)
	local model = seat.Parent.Parent
	local controls, faces = {}, {}
	local input = game:GetService("UserInputService")
	local windowKeys
	local function onWindowKey(key, processed)
		if processed or not active() or input:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then return end
		local side = if key.KeyCode==Enum.KeyCode.LeftBracket then "Left"
			elseif key.KeyCode==Enum.KeyCode.RightBracket then "Right" else nil
		if side then seat.Controller:FireServer({Action=side.."Window"}) end
	end
	local selected,hover,drag,frame,outline,marker
	local links={}
	local menu=game:GetService("GuiService")
	local panel=label(gui,"GripValue",0,0,222,46,"",13,ivory,true)
	plate(panel,7)
	panel.BackgroundTransparency=.16
	panel.Visible=false
	panel.ZIndex=15
	panel.Text=""
	local title=label(panel,"Control",63,14,108,18,"",13,ivory)
	title.TextXAlignment=Enum.TextXAlignment.Left
	local status=label(panel,"Setting",167,14,92,18,"",12,brass)
	status.TextXAlignment=Enum.TextXAlignment.Right
	local help=label(panel,"Description",111,32,204,16,"",11,ivory)
	help.Font=Enum.Font.Gotham
	help.TextXAlignment=Enum.TextXAlignment.Left
	title.ZIndex,status.ZIndex,help.ZIndex=16,16,16

	local function step(delta)
		if not selected or not active() then return end
		if not attr("Ready",false) then hint("Complete the cold start first") return end
		local k = selected.key
		if k=="Regulator" then
			if delta<0 and attr(k,0)==0 then return end
			action(if delta>0 then "ThrUp" else "ThrDn")
		elseif k=="Direction" then
			action(if delta>0 then "RevUp" else "RevDn")
		elseif k=="Brake" then
			action(if delta>0 then "Apply" else "Release")
		else
			aux("Independent",math.clamp((attr(k,0)+delta)/8,0,1))
		end
	end
	for _,delta in {-1,1} do
		local key=label(panel,if delta<0 then "Less" else "More",111+delta*134,23,38,38,
			if delta<0 then "−" else "+",21,brass,true)
		plate(key,7)
		key.ZIndex=17
		key.Activated:Connect(function() step(delta) end)
	end
	panel.Activated:Connect(function() selected=nil end)
	local function value(item)
		return attr(item.key,0)+(if item.key=="Direction" then 1 else 0)
	end
	local function set(item,notch)
		if not active() or not attr("Ready",false) then hint("Complete the cold start first") return end
		local k=item.key
		local fraction=notch/item.levels
		if attr("Parking",false) then hint("Automatic stop in progress") return end
		if k=="Independent" then aux(k,fraction) return end
		if attr("Emergency",false) then hint("Stop, then W to reset") return end
		if k=="Direction" then
			if attr("Regulator",0)>0 or seat.AssemblyLinearVelocity.Magnitude>.65 then hint("Stop and close throttle first") return end
		elseif k=="Regulator" and notch>attr("Regulator",0) then
			if attr("Direction",0)==0 then hint("Choose forward or reverse") return end
			if attr("Brake",4)>0 or attr("PowerLocked",true) or attr("Independent",0)>0 then hint("Release brakes first") return end
		end
		local command=if k=="Direction" then "SetDirection" elseif k=="Regulator" then "Power" else "Brake"
		seat.Controller:FireServer({Action=command,Value=fraction})
	end
	local function pull(amount)
		local d=drag
		if not d or d.item.key~="WhistlePull" or not seat.Parent then return end
		if d.last==amount then return end
		d.last=amount
		seat.Controller:FireServer({Signal="H",Lever=true,Down=amount>0,Value=amount})
	end
	-- Project the actual grip arc once per grab, including the reversed
	-- rockshaft axis on 765's overhead whistle.
	local function whistlePath()
		local camera=workspace.CurrentCamera
		local handle=model:FindFirstChild("AHandle")
		local joint=handle and handle:FindFirstChild("WhistleLever")
		local offset=seat:GetAttribute("WhistleGripOffset")
		local path={}
		if camera and joint and joint.Part0 and offset then
			local pivot=joint.Part0.CFrame*joint.C0
			local travel=attr("WhistleThrow",.34)
			for n=0,20 do
				local pt=camera:WorldToViewportPoint(pivot*CFrame.Angles(0,0,-travel*n/20)*offset)
				if pt.Z<=0 then break end
				path[n]=Vector2.new(pt.X,pt.Y)
			end
		end
		if model:GetAttribute("NKP765Cab") then
			-- When looking up at the loop the lower end of its stroke can
			-- pass below the viewport. Keep full travel within reach.
			local height=camera and camera.ViewportSize.Y or 600
			local room=math.max(48,height-(path[0] and path[0].Y or 0)-32)
			if not path[20] or path[20].Y-path[0].Y<48 then
				local step=math.min(room,math.clamp(height*.24,88,170))/20
				for n=0,20 do path[n]=Vector2.new(0,step*n) end
			elseif path[20].Y-path[0].Y>room then
				local scale=room/(path[20].Y-path[0].Y)
				for n=1,20 do path[n]=path[0]+(path[n]-path[0])*scale end
			end
		elseif not path[20] or (path[20]-path[0]).Magnitude<48 then
			for n=0,20 do path[n]=Vector2.new(4,-3)*n end
		end
		return path
	end
	local function begin(entry,i)
		if drag or not frame or not active() or menu.MenuIsOpen then return end
		if i.UserInputType~=Enum.UserInputType.MouseButton1 and i.UserInputType~=Enum.UserInputType.Touch then return end
		if entry.key=="WhistlePull" then
			if attr("BoilerPSI",0)<40 then hint("Whistle needs 40 psi") return end
			selected=nil
			local d={item=entry,origin=i.Position,input=i,nextSend=0,path=whistlePath()}
			drag=d
			pull(.2)
			task.delay(.22,function()
				if drag==d and not d.axis and active() then
					pull(1)
				end
			end)
			return
		end
		local start=value(entry)
		drag={item=entry,origin=i.Position,input=i,start=start,last=start,nextSend=0}
	end
	local function control(name,caption,description,key,levels)
		local part=model:FindFirstChild("NKP_"..name,true)
		local grip=if part then part:FindFirstChild("CabGrip") else seat:FindFirstChild(name.."Grip")
		if not grip then return end
		local target=label(gui,name.."Grip",0,0,46,46,"",12,brass,true)
		target.Visible=false
		target.AutoButtonColor=false
		local dot=label(target,"Ring",23,23,10,10,"",10,brass)
		dot.ZIndex=11
		plate(dot,5)
		dot.BackgroundTransparency=.42
		local entry={part=part,grip=grip,target=target,dot=dot,title=caption,help=description,key=key,levels=levels}
		table.insert(controls,entry)
		target.MouseEnter:Connect(function() hover=entry end)
		target.MouseLeave:Connect(function() if hover==entry then hover=nil end end)
		target.InputBegan:Connect(function(i) begin(entry,i) end)
	end
	control("Throttle","Throttle","Admits steam to the cylinders","Regulator",8)
	control("Reverse","Reverser","Selects direction while stopped","Direction",2)
	control("AutoBrake","Train brake","Applies air brakes along the train","Brake",4)
	control("IndBrake","Engine brake","Brakes the locomotive alone","Independent",8)

	control("WhistleLever","Whistle","Hold for full, drag to feather","WhistlePull",20)
	local function updateDrag(position,finish)
		local d=drag
		if not d or not active() or menu.MenuIsOpen then return end
		local delta=position-d.origin
		if d.item.key=="WhistlePull" then
			if finish then return end
			if not d.axis then
				if delta.Magnitude<6 then return end
				-- Outward drags track the pointer even after a long hold.
				-- Dragging back directly from a hold feathers down from full.
				local outward=Vector2.new(delta.X,delta.Y):Dot(d.path[20]-d.path[0])>0
				d.start=if outward then 0 elseif d.last==1 then 20 else 4
				d.axis="pull"
			end
			if os.clock()>=d.nextSend then
				d.nextSend=os.clock()+.045
				local pointer=d.path[d.start]+Vector2.new(delta.X,delta.Y)
				local nearest,best=0,math.huge
				for n=0,20 do
					local distance=(pointer-d.path[n]).Magnitude
					if distance<best then nearest,best=n,distance end
				end
				pull(if nearest<2 then 0 else nearest/20)
				d.pending=nil
			else
				d.pending=position
			end
			return
		end
		if not d.axis then
			if math.max(math.abs(delta.X),math.abs(delta.Y))<6 then return end
			d.axis=if math.abs(delta.X)>math.abs(delta.Y) then "X" else "Y"
			selected=nil
		end
		local pixels=if d.axis=="X" then delta.X else -delta.Y
		local span=math.clamp(workspace.CurrentCamera.ViewportSize.Y*.24,88,158)
		local levels=d.item.levels
		local notch=math.clamp(math.round(d.start+levels*pixels/span),0,levels)
		if notch~=d.last and (finish or os.clock()>=d.nextSend) then
			d.last,d.nextSend=notch,os.clock()+.055
			set(d.item,notch)
		end
	end
	local function changed(i)
		if not drag then return end
		if drag.input==i or (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then
			drag.latest=i.Position
			updateDrag(i.Position,false)
		end
	end
	local function ended(i)
		if not drag or i~=drag.input then return end
		if drag.item.key=="WhistlePull" then
			pull(0)
		elseif i.UserInputState~=Enum.UserInputState.Cancel then
			updateDrag(drag.latest or i.Position,true)
			if not drag.axis then selected=if selected==drag.item then nil else drag.item end
		end
		drag=nil
	end
	local function clear()
		pull(0)
		drag,hover,selected=nil,nil,nil
		panel.Visible=false
		if outline then outline.Enabled=false end
		if marker then marker.Visible=false end
	end
	local function stop()
		clear()
		if frame then frame:Disconnect() frame=nil end
		if outline then outline:Destroy() outline=nil end
		if marker then marker:Destroy() marker=nil end
		for _,item in controls do if item.part then item.part.CanQuery=item.query end end
		if windowKeys then windowKeys:Disconnect() windowKeys=nil end
		for _,link in links do link:Disconnect() end
		table.clear(links)
		for _,item in controls do item.target.Visible=false end
	end
	-- Only the separate handle meshes participate in this local pick.
	-- Never highlight the whole cab on engines with baked-in handles.
	local pick=RaycastParams.new()
	pick.FilterType=Enum.RaycastFilterType.Include
	local handles={}
	local parts={}
	for _,item in controls do
		if item.part then
			item.query=item.part.CanQuery
			handles[item.part]=item
			table.insert(parts,item.part)
		end
	end
	pick.FilterDescendantsInstances=parts
	local function underMouse(camera)
		if #parts==0 or not input.MouseEnabled then return end
		local pt=input:GetMouseLocation()
		local ray=camera:ViewportPointToRay(pt.X,pt.Y)
		local hit=workspace:Raycast(ray.Origin,ray.Direction*9,pick)
		return hit and handles[hit.Instance]
	end
	local function draw()
		if not gui.Parent or not seat.Parent or not active() then stop() return end
		if drag and drag.pending and os.clock()>=drag.nextSend then updateDrag(drag.pending,false) end
		local camera=workspace.CurrentCamera
		if not camera then return end
		for _,item in controls do
			local p,visible=camera:WorldToScreenPoint(item.grip.WorldPosition)
			local target=item.target
			target.Visible=visible and p.Z>0
			if target.Visible then
				target.Position=UDim2.fromOffset(p.X,p.Y)
				item.dot.BackgroundColor3=if item==selected or item==hover or (drag and drag.item==item) then brass else dark
			elseif hover==item then hover=nil end
		end
		local item=if drag then drag.item else hover or underMouse(camera) or selected
		panel.Visible=item~=nil
		outline.Enabled=item~=nil and item.part~=nil
		marker.Visible=item~=nil and item.part==nil
		if not item then return end
		if item.part then outline.Adornee=item.part else
			marker.CFrame=item.grip.CFrame
			marker.Size=item.grip:GetAttribute("Size")
		end
		local pinned=item==selected and not drag
		panel.Less.Visible,panel.More.Visible=pinned,pinned
		local size=gui.AbsoluteSize
		local margin=if pinned then 158 else 115
		local pos=item.target.Position
		local x=if item.target.Visible then pos.X.Offset else size.X*.5
		local y=if item.target.Visible then pos.Y.Offset-55 else 29
		if y<26 then y=pos.Y.Offset+55 end
		panel.Position=UDim2.fromOffset(math.clamp(x,margin,math.max(margin,size.X-margin)),math.clamp(y,26,math.max(26,size.Y-26)))
		title.Text=item.title
		if item.key=="WhistlePull" then
			status.Text=if attr("WhistleActive",false) then string.format("%d%%",math.round(attr("WhistlePull",1)*100)) else "Closed"
			help.Text=item.help
			return
		end
		local n=value(item)
		help.Text=if drag and drag.axis then "Drag up or right to increase" else item.help
		status.Text=if item.key=="Direction" then ({"Reverse","Neutral","Forward"})[n+1]
			else string.format("%d/%d   %d%%",n,item.levels,math.round(n*100/item.levels))
	end
	gui.Destroying:Connect(stop)
	return function(enabled)
		stop()
		if enabled and #faces==0 then
			for i,spec in dials do
				local part=model:FindFirstChild("DialFace"..(i-1))
				if part then table.insert(faces,scale(gui,part,spec)) end
			end
		end
		for _,face in faces do face.Enabled=enabled end
		if enabled then
			outline=Instance.new("Highlight")
			outline.Name="CabHover"
			outline.DepthMode=Enum.HighlightDepthMode.Occluded
			outline.FillColor,outline.OutlineColor=brass,ivory
			outline.FillTransparency,outline.OutlineTransparency=.78,.18
			outline.Enabled=false
			outline.Parent=model
			marker=Instance.new("BoxHandleAdornment")
			marker.Adornee,marker.Color3,marker.Transparency=seat,brass,.55
			marker.Visible=false
			marker.Parent=gui
			for _,item in controls do if item.part then item.part.CanQuery=true end end
			links={input.InputBegan:Connect(function(i,processed)
				if processed or not workspace.CurrentCamera or i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
				local item=underMouse(workspace.CurrentCamera)
				if item then begin(item,i) end
			end),input.InputChanged:Connect(changed),input.InputEnded:Connect(ended),
				input.WindowFocusReleased:Connect(clear),menu.MenuOpened:Connect(clear),input.TextBoxFocused:Connect(clear)}
			frame=RunService.PreRender:Connect(draw)
			if seat:GetAttribute("SlidingCabWindows") then windowKeys=input.InputBegan:Connect(onWindowKey) end
		end
	end
end
