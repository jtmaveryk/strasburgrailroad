local gui = script.Parent
local viewport = gui:WaitForChild("ViewportFrame")
local spawnButton = viewport:WaitForChild("Spawn")
local remote = gui:WaitForChild("Spawn")
local dark = viewport.BackgroundColor3
local paper = Color3.fromRGB(183,166,135)
local selected, display
local revision = 0
local busy = false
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
	local height = math.max(size.Y, size.X / math.max(0.1, aspect))
	local z = height * 0.54 / math.tan(math.rad(camera.FieldOfView / 2)) + size.Z / 2
	camera.CFrame = CFrame.new(0, 0, z)
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(framePreview)

local function clear()
	revision += 1
	if display then display:Destroy() end
	display, selected = nil, nil
	viewport.BackgroundColor3 = dark
	spawnButton.Text = "Spawn"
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
	if not selected then
		spawnButton.Text = "Unavailable"
		return
	end
	local id = revision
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
	if label.Text == "NEW !" then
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
	if caption then caption.Text = "PREVIEW SCREEN" end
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
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = if parent then 30 else 44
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
				if caption then caption.Text = if ref:GetAttribute("StockId") == "stock-083" then "SRC 90 • Present Day" else button.Text end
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
	remote:FireServer("spawn", selected)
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
