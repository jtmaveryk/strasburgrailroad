-- Persistent owner so removing a tool, changing rank or respawning always
-- cleans up the preview, even when the tool's scripts disappear first.
local player=game.Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local mouse=player:GetMouse()
local Track=require(game.ReplicatedStorage:WaitForChild("RerailTrack"))
local run=game:GetService("RunService")
local gold=Color3.fromRGB(238,191,112)
local ivory=Color3.fromRGB(249,239,206)
local green=Color3.fromRGB(104,237,195)
local orange=Color3.fromRGB(255,141,92)
local current,watch
local function cleanup()
	if not current then return end
	for _,c in current.links do c:Disconnect() end
	current.gui:Destroy()
	current.preview:Destroy()
	current=nil
end
local function train(part)
	while part and part.Parent~=workspace do part=part.Parent end
	if part and part:GetAttribute("StockId") then return part end
end
local function equip(tool)
	if not tool:IsA("Tool") or tool.Name~="Rerail" or current and current.tool==tool then return end
	local link=tool:WaitForChild("Link",3)
	if not link or tool.Parent~=player.Character then return end
	cleanup()
	local gui=Instance.new("ScreenGui")
	gui.Name="RerailHUD"
	gui.ResetOnSpawn=false
	gui.DisplayOrder=12
	gui.Parent=pg
	local panel=Instance.new("Frame")
	panel.AnchorPoint=Vector2.new(.5,0)
	panel.Position=UDim2.new(.5,0,0,12)
	panel.Size=UDim2.new(1,-24,0,68)
	Instance.new("UISizeConstraint",panel).MaxSize=Vector2.new(484,68)
	panel.BackgroundColor3=Color3.fromRGB(22,38,37)
	panel.BackgroundTransparency=.06
	panel.BorderSizePixel=0
	Instance.new("UICorner",panel).CornerRadius=UDim.new(0,10)
	Instance.new("UIStroke",panel).Color=Color3.fromRGB(170,135,76)
	panel.Parent=gui
	local function label(name,x,y,w,h,size,button)
		local l=Instance.new(if button then "TextButton" else "TextLabel")
		l.Name=name
		l.Size=UDim2.new(if w<0 then 1 else 0,w,0,h)
		l.Position=UDim2.new(if x<0 then 1 else 0,x,0,y)
		l.BackgroundTransparency=if button then 0 else 1
		l.BackgroundColor3=Color3.fromRGB(48,74,66)
		l.Font=Enum.Font.GothamMedium
		l.TextColor3=ivory
		l.TextXAlignment=if button then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		l.TextScaled=true
		l.Text=name
		Instance.new("UITextSizeConstraint",l).MaxTextSize=size
		if button then Instance.new("UICorner",l).CornerRadius=UDim.new(0,6) end
		l.Parent=panel
		return l
	end
	local title=label("Rerail",16,8,-162,21,14)
	title.Font=Enum.Font.GothamBold
	title.TextColor3=gold
	local status=label("Status",16,33,-32,24,14)
	local flipBtn=label("Flip",-135,7,52,25,13,true)
	local cancel=label("Cancel",-76,7,65,25,13,true)
	local folder=Instance.new("Folder")
	folder.Name="RerailPreview"
	folder.Parent=workspace
	local glow=Instance.new("Highlight")
	glow.FillTransparency=.88
	glow.OutlineColor=gold
	glow.FillColor=gold
	glow.DepthMode=Enum.HighlightDepthMode.Occluded
	glow.Parent=folder
	local links={}
	current={links=links,tool=tool,gui=gui,preview=folder}
	local function bind(signal,fn) table.insert(links,signal:Connect(fn)) end
	local markers={}
	local function marker(i,cf,size,color,transparency)
		local p=markers[i]
		if not p then
			p=Instance.new("Part")
			p.Anchored=true
			p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=false,false,false,false
			p.Material=Enum.Material.Neon
			p.Name="Guide"
			p.Parent=folder
			markers[i]=p
		end
		p.Size,p.CFrame,p.Color,p.Transparency=size,cf,color,transparency
	end
	local selected,token,heading,layout,flip
	local untilTime,pending=0,0
	local function flash(s,color)
		untilTime=os.clock()+2.1
		status.Text,status.TextColor3=s,color
	end
	local function reset()
		selected,token,heading,layout,flip=nil,nil,nil,nil,false
		pending,untilTime=0,0
		title.Text="RERAIL    /    Select train"
		status.Text,status.TextColor3="Click a locomotive, tender or car",ivory
		flipBtn.Visible,cancel.Visible=false,false
		glow.Adornee=nil
		for _,m in markers do m:Destroy() end
		table.clear(markers)
	end
	reset()
	bind(cancel.Activated,function() link:FireServer("Clear") reset() end)
	bind(flipBtn.Activated,function() flip=not flip untilTime=0 end)
	bind(link.OnClientEvent,function(kind,data,id,look,rows)
		pending=0
		if kind=="Selected" and data then
			selected,token,heading,layout,flip=data,id,look,rows,false
			untilTime=0
			title.Text="RERAIL    /    "..selected.Name..(if #rows>1 then "  + "..(#rows-1) else "")
			flipBtn.Visible,cancel.Visible=true,true
		else
			if kind~="Error" then reset() end
			flash(data or "Select again",if kind=="Done" then green else orange)
		end
	end)
	local ray=RaycastParams.new()
	ray.FilterType=Enum.RaycastFilterType.Exclude
	local function point()
		local skip={player.Character}
		for _,row in layout do if row.unit then table.insert(skip,row.unit) end end
		ray.FilterDescendantsInstances=skip
		local aim=mouse.UnitRay
		local hit=workspace:Raycast(aim.Origin,aim.Direction*3500,ray)
		return hit and hit.Position
	end
	local nextFrame=0
	local lastPoint,lastToken,lastFlip,nextCheck
	bind(run.Heartbeat,function()
		if tool.Parent~=player.Character then cleanup() return end
		local now=os.clock()
		if now<nextFrame then return end
		nextFrame=now+.065
		glow.Adornee=selected or train(mouse.Target)
		if selected and not selected:IsDescendantOf(workspace) then
			link:FireServer("Clear") reset() flash("Train no longer in view",orange)
		end
		if not selected then
			if now>=untilTime then status.Text,status.TextColor3="Click a locomotive, tender or car",ivory end
			return
		end
		local pos=point()
		if pos and lastPoint and token==lastToken and flip==lastFlip and (pos-lastPoint).Magnitude<.08 and now<nextCheck and untilTime==0 then return end
		lastPoint,lastToken,lastFlip,nextCheck=pos,token,flip,now+.25
		local frames,why,cf
		if pos then frames,why,cf=Track.plan(pos,heading,layout,flip) end
		local blocked=frames and Track.obstruction(frames,layout)
		local color=if blocked then orange else green
		for _,m in markers do m.Transparency=1 end
		if frames then
			for i,f in frames do
				marker(i,f*CFrame.new(0,.42,0),Vector3.new(6.65,.12,layout[i].length),color,.69)
			end
			local head=frames[1]*CFrame.new(0,.66,-layout[1].length*.5+4)
			for i,side in {-1,1} do
				marker(#layout+i,head*CFrame.new(side*1.4,0,0)*CFrame.Angles(0,side*.55,0),Vector3.new(.8,.24,6),gold,.08)
			end
		elseif cf then
			marker(1,cf*CFrame.new(0,.4,0),Vector3.new(6.65,.1,12),orange,.45)
		end
		if now>=untilTime then
			untilTime=0
			status.Text=if blocked then blocked elseif frames then "Click track to place   •   Arrow shows front" else why or "Point at the rails or ties"
			status.TextColor3=if frames then color else ivory
		end
	end)
	bind(tool.Activated,function()
		if os.clock()<pending or game:GetService("GuiService").MenuIsOpen then return end
		for _,o in pg:GetGuiObjectsAtPosition(mouse.X,mouse.Y) do
			if o:IsDescendantOf(gui) or o:IsA("GuiButton") and o.Active then return end
		end
		if not selected then
			if not train(mouse.Target) then flash("Click a spawned train first",orange) return end
			link:FireServer("Select",mouse.Target)
		else
			local pos=point()
			if not pos then return end
			link:FireServer("Place",pos,token,flip)
		end
		pending=os.clock()+2
	end)
	bind(tool.Unequipped,cleanup)
	bind(tool.AncestryChanged,function() if tool.Parent~=player.Character then cleanup() end end)
end
local function character(char)
	cleanup()
	if watch then watch:Disconnect() end
	watch=char.ChildAdded:Connect(equip)
	for _,tool in char:GetChildren() do equip(tool) end
end
player.CharacterRemoving:Connect(cleanup)
player.CharacterAdded:Connect(character)
if player.Character then character(player.Character) end