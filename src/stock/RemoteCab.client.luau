-- The equipped tool picks a train. Its Cab GUI stays in PlayerGui until Deselect.
local tool=script.Parent
local pl=game.Players.LocalPlayer
local mouse=pl:GetMouse()
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local link=tool:WaitForChild("Link")
local panel,outline,heartbeat,title,toggle,drawer,search,rows,empty
local hover,engines,nextList=nil,{},0
local function selected()
	return tool:GetAttribute("SelectedId")
end
local function root(o)
	while o and o.Parent~=workspace do o=o.Parent end
	return o and o:IsA("Model") and o:GetAttribute("TrainId") and o or nil
end
local function draw()
	if not panel then return end
	local visible=hover~=nil and not selected() and not drawer.Visible
	title.Text=if visible then (hover:GetAttribute("TrainDisplayName") or hover.Name).."   ·   "..tostring(hover:GetAttribute("TrainId")) else ""
	title.Visible=visible
	outline.Adornee=if visible then hover else nil
	outline.Enabled=visible
	toggle.Visible=true
	toggle.Text=if selected() then "Deselect train" elseif drawer.Visible then "Close list" else "Locomotives"
end
local gold=Color3.fromRGB(243,203,128)
local cream=Color3.fromRGB(255,240,208)
local pine=Color3.fromRGB(21,35,33)
local rowColor=Color3.fromRGB(41,62,55)
local function widget(parent,kind,name,pos,size,bg,caption)
	local w=Instance.new(kind)
	w.Name,w.Position,w.Size=name,pos,size
	w.BorderSizePixel=0
	if bg then
		w.BackgroundColor3=bg
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(0,6)
		corner.Parent=w
	else w.BackgroundTransparency=1 end
	if caption then
		w.Font=Enum.Font.GothamMedium
		w.TextSize=14
		w.TextColor3=cream
		w.Text=caption
		w.TextTruncate=Enum.TextTruncate.AtEnd
	end
	w.Parent=parent
	return w
end
local function render()
	if not panel or not drawer.Visible then return end
	local q=search.Text:lower()
	local keep={}
	local count=0
	for i,train in engines do
		if (train.id.." "..train.name):lower():find(q,1,true) then
			count+=1
			keep[train.id]=true
			if rows:FindFirstChild(train.id) then continue end
			local row=widget(rows,"TextButton",train.id,UDim2.new(),UDim2.new(1,-6,0,38),rowColor,"")
			row.LayoutOrder=i
			local id=widget(row,"TextLabel","Number",UDim2.fromOffset(3,0),UDim2.new(0,64,1,0),nil,train.id)
			id.TextColor3=gold
			id.Font=Enum.Font.GothamBold
			local n=widget(row,"TextLabel","Engine",UDim2.fromOffset(70,0),UDim2.new(1,-78,1,0),nil,train.name)
			n.TextXAlignment=Enum.TextXAlignment.Left
			n.TextScaled=true
			Instance.new("UITextSizeConstraint",n).MaxTextSize=14
			row.Activated:Connect(function() link:FireServer("Select",train.id) end)
		end
	end
	for _,row in rows:GetChildren() do
		if row:IsA("TextButton") and not keep[row.Name] then row:Destroy() end
	end
	empty.Text=if #engines==0 then "No locomotives spawned" else "No matches"
	empty.Visible=count==0
end
local function clear()
	if heartbeat then heartbeat:Disconnect() heartbeat=nil end
	if panel then panel:Destroy() panel=nil end
	if outline then outline:Destroy() outline=nil end
	hover=nil
end
local function refresh()
	if not panel then return end
	hover=nil
	drawer.Visible=false
	toggle.Text="Locomotives"
	draw()
end
local function equip()
	clear()
	panel=Instance.new("ScreenGui")
	panel.Name="RailroadRemote"
	panel.ResetOnSpawn=true
	panel.DisplayOrder=12
	title=widget(panel,"TextLabel","EngineName",UDim2.new(.5,0,1,-78),UDim2.new(1,-32,0,32),nil,"")
	title.AnchorPoint=Vector2.new(.5,1)
	title.Font=Enum.Font.GothamBold
	title.TextColor3=Color3.fromRGB(255,227,163)
	title.TextScaled=true
	Instance.new("UITextSizeConstraint",title).MaxTextSize=18
	local stroke=Instance.new("UIStroke",title)
	stroke.Color=Color3.fromRGB(23,19,13)
	stroke.Thickness=1.65
	toggle=widget(panel,"TextButton","Locomotives",UDim2.new(1,-16,0,12),UDim2.fromOffset(146,36),pine,"Locomotives")
	toggle.AnchorPoint=Vector2.new(1,0)
	toggle.TextColor3=gold
	Instance.new("UIStroke",toggle).ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	toggle.UIStroke.Color=Color3.fromRGB(152,115,59)
	drawer=widget(panel,"Frame","Directory",UDim2.new(1,-16,0,55),UDim2.new(1,-32,1,-78),pine)
	drawer.AnchorPoint=Vector2.new(1,0)
	drawer.Active=true
	Instance.new("UISizeConstraint",drawer).MaxSize=Vector2.new(321,386)
	search=widget(drawer,"TextBox","Search",UDim2.fromOffset(10,10),UDim2.new(1,-20,0,36),rowColor,"")
	search.ClearTextOnFocus=false
	search.PlaceholderText="Find by name or ID"
	search.PlaceholderColor3=Color3.fromRGB(201,208,198)
	rows=widget(drawer,"ScrollingFrame","Engines",UDim2.fromOffset(10,56),UDim2.new(1,-16,1,-66))
	rows.ScrollBarThickness=3
	rows.ScrollBarImageColor3=gold
	rows.AutomaticCanvasSize=Enum.AutomaticSize.Y
	rows.CanvasSize=UDim2.new()
	local layout=Instance.new("UIListLayout",rows)
	layout.Padding=UDim.new(0,5)
	layout.SortOrder=Enum.SortOrder.LayoutOrder
	empty=widget(drawer,"TextLabel","Status",UDim2.fromOffset(10,56),UDim2.new(1,-20,0,34),nil,"")
	search:GetPropertyChangedSignal("Text"):Connect(function()
		rows.CanvasPosition=Vector2.zero
		render()
	end)
	toggle.Activated:Connect(function()
		if selected() then link:FireServer("Release") return end
		drawer.Visible=not drawer.Visible
		toggle.Text=if drawer.Visible then "Close list" else "Locomotives"
		nextList=0
		hover=nil
		draw()
		render()
	end)
	panel.Parent=pl.PlayerGui
	outline=Instance.new("Highlight")
	outline.Name="TrainRemoteTarget"
	outline.FillTransparency=1
	outline.OutlineColor=Color3.fromRGB(249,197,92)
	outline.DepthMode=Enum.HighlightDepthMode.Occluded
	outline.Enabled=false
	outline.Parent=workspace
	refresh()
	local elapsed=0
	heartbeat=run.Heartbeat:Connect(function(dt)
		if tool.Parent~=pl.Character then clear() return end
		if selected() then return end
		if drawer.Visible then
			if os.clock()>=nextList then
				nextList=os.clock()+2
				link:FireServer("List")
			end
			return
		end
		elapsed+=dt
		if elapsed<.065 then return end
		elapsed=0
		local model=root(mouse.Target)
		if hover~=model then hover=model draw() end
	end)
end
link.OnClientEvent:Connect(function(kind,data)
	if kind=="List" then engines=data render()
	elseif kind=="Gone" then nextList=0 end
end)
tool.Activated:Connect(function()
	if not panel or selected() or drawer.Visible then return end
	for _,obj in pl.PlayerGui:GetGuiObjectsAtPosition(mouse.X,mouse.Y) do
		if obj:IsDescendantOf(panel) and obj.Active then return end
	end
	local model=root(mouse.Target)
	if model and (model==hover or input.TouchEnabled) then link:FireServer("Select",model:GetAttribute("TrainId")) end
end)
tool:GetAttributeChangedSignal("SelectedId"):Connect(refresh)
tool.Equipped:Connect(equip)
tool.Unequipped:Connect(clear)
tool.Destroying:Connect(clear)
if tool.Parent==pl.Character then equip() end
