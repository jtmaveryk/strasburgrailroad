local tool=script.Parent
local pl=game.Players.LocalPlayer
local mouse=pl:GetMouse()
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local selected=tool:WaitForChild("Selected")
local link=tool:WaitForChild("Link")
local panel,outline,heartbeat,title,detail
local hover,horn
local function root(o)
	while o and o.Parent~=workspace do o=o.Parent end
	return o and o:IsA("Model") and o:GetAttribute("StockId") and o or nil
end
local function message(packet)
	local s=selected.Value
	if s and s.Parent then s.Controller:FireServer(packet) end
end
local function signal(down)
	if down==horn then return end
	horn=down
	message({Signal="H",Down=down})
end
local function clear()
	if heartbeat then heartbeat:Disconnect() heartbeat=nil end
	if panel then panel:Destroy() panel=nil end
	if outline then outline:Destroy() outline=nil end
	hover,horn=nil,nil
end
local function refresh()
	if not panel then return end
	panel.Body.Visible=selected.Value==nil
	title.Text="Select a locomotive"
	detail.Text="Point to highlight  •  Click to select"
	outline.Adornee=nil
	outline.Enabled=false
	hover,horn=nil,nil
end
local function ui(at,kind,name,txt,x,y,w,h,fn)
	local b=Instance.new(kind)
	b.Name=name
	b.Size=UDim2.fromOffset(w,h)
	b.Position=UDim2.fromOffset(x,y)
	b.BackgroundColor3=Color3.fromRGB(39,63,55)
	b.BorderSizePixel=0
	b.Font=Enum.Font.GothamMedium
	b.TextColor3=Color3.fromRGB(253,235,189)
	b.TextSize=13
	b.Text=txt
	b.TextTruncate=Enum.TextTruncate.AtEnd
	if kind=="TextLabel" then b.BackgroundTransparency=1 end
	if fn then b.Activated:Connect(fn) end
	Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
	b.Parent=at
	return b
end
local function equip()
	clear()
	panel=Instance.new("ScreenGui")
	panel.Name="RailroadRemote"
	panel.ResetOnSpawn=true
	panel.DisplayOrder=12
	local body=Instance.new("Frame")
	body.Name="Body"
	body.AnchorPoint=Vector2.new(.5,1)
	body.Position=UDim2.new(.5,0,1,-72)
	body.Size=UDim2.fromOffset(260,64)
	body.BackgroundColor3=Color3.fromRGB(14,30,27)
	body.BorderSizePixel=0
	Instance.new("UICorner",body)
	body.Parent=panel
	local scale=Instance.new("UIScale",body)
	scale.Scale=math.min(1,workspace.CurrentCamera.ViewportSize.X/300)
	title=ui(body,"TextLabel","Title","",6,5,248,23)
	title.Font=Enum.Font.GothamBold
	detail=ui(body,"TextLabel","Detail","",5,29,250,24)
	detail.TextSize=12
	panel.Parent=pl.PlayerGui
	outline=Instance.new("Highlight")
	outline.Name="TrainRemoteTarget"
	outline.FillColor=Color3.fromRGB(255,189,87)
	outline.FillTransparency=.81
	outline.OutlineColor=Color3.fromRGB(255,222,139)
	outline.DepthMode=Enum.HighlightDepthMode.Occluded
	outline.Enabled=false
	outline.Parent=workspace
	refresh()
	local elapsed=0
	heartbeat=run.Heartbeat:Connect(function(dt)
		if tool.Parent~=pl.Character then clear() return end
		if selected.Value then return end
		elapsed+=dt
		if elapsed<.065 then return end
		elapsed=0
		local localPt=Vector2.new(mouse.X,mouse.Y)-body.AbsolutePosition
		local over=localPt.X>=0 and localPt.Y>=0 and localPt.X<=body.AbsoluteSize.X and localPt.Y<=body.AbsoluteSize.Y
		local model=if over then nil else root(mouse.Target)
		if model~=hover then
			hover=if model and model:FindFirstChild("Controller",true) then model else nil
			outline.Adornee=hover
			outline.Enabled=hover~=nil
			title.Text=if hover then hover.Name else "Select a locomotive"
		end
	end)
end
tool.Activated:Connect(function()
	if panel and not selected.Value then
		local model=root(mouse.Target)
		if model and (model==hover or input.TouchEnabled) then link:FireServer("Select",model) end
	end
end)
link.OnClientEvent:Connect(function(msg) if panel then detail.Text=msg end end)
selected.Changed:Connect(refresh)
tool.Equipped:Connect(equip)
tool.Unequipped:Connect(clear)
tool.Destroying:Connect(clear)
local connections={}
connections[1]=input.InputBegan:Connect(function(i,processed)
	if not panel or not selected.Value or processed or input:GetFocusedTextBox() then return end
	if i.KeyCode==Enum.KeyCode.H then signal(true)
	elseif i.KeyCode==Enum.KeyCode.B then message({Signal="B"}) end
end)
connections[2]=input.InputEnded:Connect(function(i)
	if horn and i.KeyCode==Enum.KeyCode.H then signal(false) end
end)
connections[3]=input.WindowFocusReleased:Connect(function() if horn then signal(false) end end)
tool.Destroying:Connect(function() for _,c in connections do c:Disconnect() end end)
if tool.Parent==pl.Character then equip() end
