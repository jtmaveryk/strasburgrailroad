local m = workspace.Scenery["Cherry Crest | Tractor Pull"]
local tr = m:FindFirstChild("Raised lettering", true)
local f = tr and tr.CFrame or m:GetPivot()
local function coords(v)
	return { v.X, v.Y, v.Z }
end
local function encode(v)
	return game.HttpService:JSONEncode(v)
end

local timber = m["Timber frame and fence"]
local panels = {}
for _, p in tr:GetChildren() do
	if p:IsA("Part") and p:GetAttribute("MillLetterpress") and p.Name:find("Tractor Pull") then
		local gui = p:FindFirstChildOfClass("SurfaceGui")
		assert(gui and gui.Face == Enum.NormalId.Back and gui:FindFirstChild("Tractor Pull"))
		table.insert(panels, p)
	end
end
assert(#panels == 2 and timber.MeshId == "rbxassetid://81139158639162" and tr.Transparency == 1)
local ss = game:GetService("ServerStorage")
local backupName = "Tractor Pull | Before trackside sign repair"
if not ss:FindFirstChild(backupName) then
	local b = tr:Clone()
	b.Name = backupName
	b.Parent = ss
end
local function add(ui, name, x, y, w, h, c, t)
	local v = Instance.new("Frame")
	v.Name = name
	v.AnchorPoint = Vector2.new(0.5, 0.5)
	v.Size = UDim2.fromScale(w, h)
	v.Position = UDim2.fromScale(x, y)
	v.BorderSizePixel = 0
	v.BackgroundColor3 = Color3.fromHex(c)
	v.BackgroundTransparency = t or 0
	v.ZIndex = 1
	v.Parent = ui
	return v
end
local function hardware(p, name, x, y, z, w, h, d)
	local b = Instance.new("Part")
	b.Name = name
	b.Anchored = true
	b.CanQuery = false
	b.CanCollide = false
	b.CanTouch = false
	b.CastShadow = false
	b.Material = Enum.Material.Metal
	b.Color = Color3.fromHex("373128")
	b.Size = Vector3.new(w, h, d)
	b.CFrame = p.CFrame * CFrame.new(x, y, z)
	b:SetAttribute("PullBoardDetail", true)
	b.Parent = p
	return b
end
for _, p in panels do
	local dir = p.Name:find("Little") and -1 or 1
	local ui = p:FindFirstChildOfClass("SurfaceGui")
	for _, v in p:GetChildren() do
		if v:GetAttribute("PullBoardDetail") then
			v:Destroy()
		end
	end
	for _, v in ui:GetChildren() do
		if v:GetAttribute("PullBoardDetail") then
			v:Destroy()
		end
	end
	p.Size = Vector3.new(14.37, 3.75, 0.695)
	p.CFrame = timber.CFrame * CFrame.new(8 * dir, 14.57 + dir, 0.051)
	p.Color = Color3.fromHex("68181b")
	p.Material = Enum.Material.Wood
	p.Transparency = 0
	p.CastShadow = true
	ui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	ui.CanvasSize = Vector2.new(502, 126)
	ui.AlwaysOnTop = false
	ui.LightInfluence = 1
	ui.MaxDistance = 1200
	local work = add(ui, "Painted cedar", 0.5, 0.5, 1, 1, "68181b", 1)
	work:SetAttribute("PullBoardDetail", true)
	for i = 0, 15 do
		if i % 4 == 0 or i % 4 == 2 then
			add(work, "Wash", (i + 0.5) / 16, 0.5, 1 / 16, 0.94, "320e12", i % 4 == 0 and 0.84 or 0.91)
		end
		if i > 0 then
			add(work, "Joint", i / 16, 0.5, 0.002, 0.93, "300d0e", 0.58)
		end
	end
	for _, k in { 0.021, 0.979 } do
		add(work, "Border", 0.5, k, 1, 0.042, "bfb499")
	end
	for _, k in { 0.0055, 0.9945 } do
		add(work, "Border", k, 0.5, 0.011, 1, "bfb499")
	end
	for _, v in ui:GetChildren() do
		if v:IsA("TextLabel") then
			v.ZIndex = 3
			v.TextColor3 = Color3.fromHex("d1c4a7")
			v.TextStrokeTransparency = 0.59
			if v.Name == "Tractor Pull" then
				v.Size = UDim2.fromScale(0.643, 0.84)
				v.Position = UDim2.fromScale(0.642, 0.492)
			elseif v.Name == "Farmer" then
				v.Position = UDim2.fromScale(0.154, 0.675)
				v.Size = UDim2.fromScale(0.235, 0.40)
			else
				v.Position = UDim2.fromScale(0.154, 0.316)
				v.Size = UDim2.fromScale(0.216, 0.414)
			end
		elseif v.Name == "Inlay" then
			v.ZIndex = 3
		end
	end
	for i = -1, 1 do
		hardware(p, "Iron hanger", i * 6, 2.48, -0.05, 0.142, 1.48, 0.154)
		local pin = hardware(p, "Through bolt", i * 6, 1.47, 0.35, 0.19, 0.19, 0.069)
		pin.Shape = Enum.PartType.Cylinder
		pin.Size = Vector3.new(0.083, 0.182, 0.182)
		pin.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Tractor Pull | Solid signs at track distance")
return encode({ panels[1].Name, panels[2].Name, tostring(f:ToObjectSpace(panels[1].CFrame)) })
