local gui = script.Parent
local viewport = gui:WaitForChild("ViewportFrame")
local spawnButton = viewport:WaitForChild("Spawn")
local remote = gui:WaitForChild("Spawn")
local dark = viewport.BackgroundColor3
local paper = Color3.fromRGB(183,166,135)
local selected, display
local revision = 0
local busy = false
local guided = gui:GetAttribute("PhysicsSelector")==true and gui:GetAttribute("RailDrive")==true
local function useRailDrive()
	return selected=="stock-765" or guided
end
local refreshPhysics
if gui:GetAttribute("PhysicsSelector") then
	local bar=Instance.new("Frame")
	bar.Name="Physics"
	bar.AnchorPoint=Vector2.new(0,1)
	bar.Position=UDim2.fromScale(.018,.966)
	bar.Size=UDim2.fromScale(.586,.19)
	bar.BackgroundColor3=Color3.fromRGB(43,32,24)
	bar.BorderSizePixel=0
	bar.ZIndex=spawnButton.ZIndex+2
	bar.Parent=viewport
	Instance.new("UICorner",bar).CornerRadius=UDim.new(0,6)
	local buttons={}
	refreshPhysics=function()
		local fixed=selected=="stock-765"
		for i,b in buttons do
			local active=(i==1)==useRailDrive()
			b.Visible=not fixed or i==1
			b.Interactable=not fixed
			if i==1 then
				b.Size=UDim2.new(if fixed then 1 else .43,-6,1,-6)
				b.Text=if fixed then "Rail Drive only" else "Rail Drive"
			end
			b.BackgroundTransparency=if active then 0 else 1
			b.TextColor3=if active then bar.BackgroundColor3 else Color3.fromRGB(255,239,207)
			b:SetAttribute("Selected",active)
		end
	end
	for i,title in {"Rail Drive","Legacy Physics"} do
		local b=Instance.new("TextButton")
		b.Name=title:gsub(" ","")
		b.Text=title
		b.Font=Enum.Font.GothamBold
		b.TextScaled=true
		b.BackgroundColor3=Color3.fromRGB(245,187,101)
		b.ZIndex=bar.ZIndex+1
		b.Size=UDim2.new(if i==1 then .43 else .57,-6,1,-6)
		b.Position=UDim2.new(if i==1 then 0 else .43,3,0,3)
		Instance.new("UITextSizeConstraint",b).MaxTextSize=18
		Instance.new("UICorner",b).CornerRadius=UDim.new(0,4)
		local pad=Instance.new("UIPadding",b)
		pad.PaddingLeft,pad.PaddingRight=UDim.new(.05,0),UDim.new(.05,0)
		b.Parent=bar
		buttons[i]=b
		b.Activated:Connect(function()
			if busy or selected=="stock-765" or guided==(i==1) then return end
			guided=i==1
			refreshPhysics()
			remote:FireServer("physics",guided)
		end)
	end
	refreshPhysics()
end
local hint=Instance.new("TextLabel")
hint.Name="PreviewHint"
hint.AnchorPoint=Vector2.new(.5,.5)
hint.Position=UDim2.fromScale(.5,.48)
hint.Size=UDim2.fromScale(.86,.28)
hint.BackgroundTransparency=1
hint.TextColor3=Color3.fromRGB(244,217,170)
hint.Font=Enum.Font.Garamond
hint.TextScaled=true
hint.TextWrapped=true
hint.ZIndex=spawnButton.ZIndex
Instance.new("UITextSizeConstraint",hint).MaxTextSize=32
hint.Parent=viewport
local function pending(value)
	spawnButton.Interactable=not value
	spawnButton.TextTransparency=if value then .42 else 0
end
local camera = Instance.new("Camera")
camera.FieldOfView = gui:GetAttribute("PreviewFov") or 30
camera.Parent = viewport
viewport.CurrentCamera = camera
viewport.LightColor = Color3.fromRGB(255, 240, 218)
viewport.LightDirection = Vector3.new(-0.3, -0.7, -1)

local function framePreview()
	if not display then return end
	local size = display:GetAttribute("Bounds")
	if not size then return end
	local aspect = viewport.AbsoluteSize.X / math.max(1, viewport.AbsoluteSize.Y)
	local selector=gui:GetAttribute("PhysicsSelector")
	local height = math.max(if selector then size.Y/.74 else size.Y, size.X / math.max(0.1, aspect))
	local z = height * 0.54 / math.tan(math.rad(camera.FieldOfView / 2)) + size.Z / 2
	camera.CFrame = CFrame.new(0, if selector then -height*.121 else 0, z)
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(framePreview)

local function clear()
	revision += 1
	if display then display:Destroy() end
	display, selected = nil, nil
	if refreshPhysics then refreshPhysics() end
	viewport.BackgroundColor3 = dark
	spawnButton.Text = "Spawn"
	hint.Text="Choose a train above to preview it"
	hint.Visible=true
	pending(true)
end

-- Server-delivered models arrive under a non-rendering folder. Ignore late responses.
local function previewReady(model)
	if model:GetAttribute("StockId") ~= selected or model:GetAttribute("Request") ~= revision then
		model:Destroy()
		return
	end
	if display then display:Destroy() end
	viewport.BackgroundColor3 = paper
	display = model
	hint.Visible=false
	model.Parent = viewport
	framePreview()
end
local previews = gui:WaitForChild("PreviewDelivery")
previews.ChildAdded:Connect(function(model)
	-- Replication holds the parent lock while ChildAdded is firing.
	task.defer(function()
		if model.Parent == previews then previewReady(model) end
	end)
end)

local function selectModel(ref)
	if busy then return end
	clear()
	selected = ref:GetAttribute("StockId")
	if refreshPhysics then refreshPhysics() end
	if not selected then
		spawnButton.Text = "Unavailable"
		return
	end
	local id = revision
	pending(false)
	hint.Text="Loading preview…"
	task.delay(4,function()
		if id==revision and gui.Parent and not display then hint.Text="Preview unavailable. Select the train again to retry." end
	end)
	task.delay(0.12, function()
		if id == revision and gui.Parent and not busy then
			remote:FireServer("preview", selected, id)
		end
	end)
end

-- Keep the painted board, original lettering and viewport. Each category
-- or version list takes the same space above the preview, one page at a time.
local choices = Instance.new("Frame")
choices.Name = "Choices"
choices.BackgroundTransparency = 1
choices.Position = UDim2.fromScale(.15,.045)
choices.Size = UDim2.fromScale(.835, if gui:FindFirstChild("Reward") then .19 else .10)
choices.Parent = gui
local caption
for _, label in gui:GetChildren() do
	if not label:IsA("TextLabel") then continue end
	if label.Text == "NEW !" or label.Text:upper():find("MAKE A SELECTION",1,true) then
		label.Visible = false
	elseif label.Text:find("ALL GAMEPASSES",1,true) then
		label.Text = "GAMEPASSES IN THE STORE"
		label.Position = UDim2.fromScale(.61,label.Position.Y.Scale)
		label.Size = UDim2.fromScale(.355,.055)
	elseif label.Text == "PREVIEW SCREEN" then
		caption = label
		label.Position = UDim2.fromScale(.30,label.Position.Y.Scale)
		label.Size = UDim2.fromScale(.435,.055)
		label.AnchorPoint = Vector2.zero
	end
end
local pages, allButtons, tabs = {}, {}, {}
local active, picked
local gold, cream = Color3.fromRGB(226,155,64), Color3.fromRGB(255,244,205)

local function show(page)
	if busy then return end
	clear()
	picked = nil
	for _, button in allButtons do
		button.Visible = false
		button.TextColor3 = gold
	end
	for tab, panel in tabs do
		tab.TextColor3 = if panel == active then cream else gold
	end
	if caption then caption.Text = "" end
	local items = pages[page]
	local rows = if #items > 7 then 2 else 1
	local columns = math.max(1,math.ceil(#items/rows))
	local width = math.min(1/columns,.21)
	for i, button in items do
		local row = math.floor((i-1)/columns)
		local count = math.min(columns,#items-row*columns)
		button.Position = UDim2.fromScale((1-count*width)/2 + ((i-1)%columns+.03)*width, (row+.04)/rows)
		button.Size = UDim2.fromScale(width*.94,.92/rows)
		button.Visible = true
	end
end

local function build(page, parent)
	local items = {}
	pages[page] = items
	local function add(button)
		button.Visible = false
		button.Parent = choices
		button.AnchorPoint = Vector2.zero
		button.TextScaled, button.TextWrapped = true, true
		local captionText = button:GetAttribute("EngineerCaption")
		if captionText then button.Text = captionText end
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = if parent then 30 else 40
		limit.Parent = button
		table.insert(items, button)
		table.insert(allButtons, button)
	end
	if parent then
		local back = Instance.new("TextButton")
		back.Name, back.Text = "Back", "< Back"
		back.Font, back.BackgroundTransparency, back.ZIndex = Enum.Font.Kalam, 1, 10
		add(back)
		back.Activated:Connect(function() show(parent) end)
	end
	for _, button in page:GetChildren() do
		if not button:IsA("TextButton") then continue end
		local list = button:FindFirstChild("Versionlist")
		local ref = button:FindFirstChild("Model")
		add(button)
		if list then
			list.Visible = false
			build(list, page)
			button.Text = button.Text:gsub("%s+Expansion$", "") .. " >"
			button.Activated:Connect(function() show(list) end)
		elseif ref and ref:GetAttribute("StockId") then
			button.Activated:Connect(function()
				if busy then return end
				if picked then picked.TextColor3 = gold end
				picked, button.TextColor3 = button, cream
				if caption then caption.Text = if ref:GetAttribute("StockId") == "stock-083" then "SRC 90 • Present Day" else button:GetAttribute("EngineerCaption") or button.Text end
				selectModel(ref)
			end)
		else
			button.TextTransparency = .6
			button.Interactable = false
		end
	end
end

for _, tab in gui.Type:GetChildren() do
	if not tab:IsA("TextButton") then continue end
	local panel = tab.GUI.Value
	if not panel then continue end
	panel.Visible = false
	tabs[tab] = panel
	build(panel)
	tab.Activated:Connect(function()
		if busy then return end
		active = panel
		show(panel)
	end)
end
active = gui.Free
show(active)
gui.Enabled = true

spawnButton.Activated:Connect(function()
	if busy then return end
	if not selected then spawnButton.Text = "Select a train" return end
	busy = true
	spawnButton.Text = "Checking…"
	remote:FireServer("spawn", selected, revision, useRailDrive())
end)

remote.OnClientEvent:Connect(function(status, pass)
	busy = false
	spawnButton.Text = status
	-- A fast spawn can supersede the debounced preview before it is sent.
	if selected and not display and status ~= "Move closer" then
		remote:FireServer("preview", selected, revision)
	end
	if pass then
		game:GetService("MarketplaceService"):PromptGamePassPurchase(game.Players.LocalPlayer, pass)
	end
end)

gui.Cancel.Activated:Connect(function()
	remote:FireServer("close")
	gui.Enabled = false
end)
