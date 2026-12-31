local c = CFrame.new(-16986.125, 0, 1937.955) * CFrame.Angles(0, math.rad(-175), 0) * CFrame.new(-159, 0, 0)
local function pt(u, v, h)
	return c * Vector3.new(u, h, -v)
end
local function template()
	for _, p in workspace["Man Made Objects"]:GetDescendants() do
		if p:IsA("Part") and (p.Position - Vector3.new(-18617.0254, -24.749754, 2080.58447)).Magnitude < 0.05 then
			return p
		end
	end
	error("missing source")
end
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Include
p.FilterDescendantsInstances = { workspace.Terrain }
local function H(x, y)
	return workspace:Raycast(pt(x, y, 120), Vector3.yAxis * -270, p).Position.Y
end
local function addpart(g, name, cf, size, color, mat, solid)
	local v = Instance.new("Part")
	v.Anchored = true
	v.Size = size
	v.CFrame = cf
	v.Name = name
	v.Color = Color3.fromHex(color)
	v.Material = mat or Enum.Material.SmoothPlastic
	v.CanCollide = solid or false
	v.CanTouch = false
	v.CastShadow = solid or false
	v.Parent = g
	return v
end

local md = workspace.Scenery["Leacock Shoe Store"]
assert(md:GetAttribute("Lowered") == 10 and not md:FindFirstChild("Roadside"))
local g = Instance.new("Model")
g.Name = "Roadside"
local tree, bush
for _, q in workspace.Scenery:GetChildren() do
	if q:IsA("Model") and #q:GetChildren() <= 2 then
		for _, v in q:GetChildren() do
			if v:IsA("MeshPart") then
				if v.MeshId == "rbxassetid://682945142" and #q:GetChildren() == 2 and v.Size.Y > 75 then
					tree = q
				end
				if v.MeshId == "rbxassetid://5547037928" and q.Name == "Extra Large Bush" then
					bush = q
				end
			end
		end
	end
	if tree and bush then
		break
	end
end
local function plant(src, x, y, h, a, color)
	local o = src:Clone()
	for _, p in o:GetDescendants() do
		if p:IsA("LuaSourceContainer") then
			p:Destroy()
		elseif p:IsA("BasePart") then
			p.CanCollide = false
			p.Anchored = true
			p.CanQuery = false
			p.CanTouch = false
			if color and p.Transparency > 0.1 then
				p.Color = Color3.fromHex(color)
			end
		end
	end
	o:ScaleTo(o:GetScale() * h / o:GetExtentsSize().Y)
	local box, sz = o:GetBoundingBox()
	local target = CFrame.new(pt(x, y, H(x, y) + sz.Y * 0.5 - h * 0.08)) * CFrame.Angles(0, a, 0) * box.Rotation
	o:PivotTo(target * box:ToObjectSpace(o:GetPivot()))
	o.Parent = g
end
assert(tree and bush)
plant(tree, 62, 54, 53, 1.1, "a97b66")
plant(tree, 78, 78, 38, 2.5, "949978")
plant(tree, 79, 34, 30, 0.3, "a99c73")
for j, a in
	{
		{ 51, 37, 11 },
		{ 56, 38, 14 },
		{ 62, 39, 8 },
		{ 85, 67, 11 },
		{ 91, 63, 9 },
		{ 170, 52, 13 },
		{ 172, 61, 16 },
		{ 108, 34, 3.5 },
		{ 115, 29, 3.2 },
		{ 143, 30, 3.6 },
		{ 49, 26, 6 },
		{ 174, 35, 4 },
		{ 188, 123, 3 },
	}
do
	plant(bush, a[1], a[2], a[3], j * 1.23)
end
local function part(n, x, y, z, w, h, d, col, angle, mat, solid)
	return addpart(
		g,
		n,
		c * CFrame.new(x, z, -y) * CFrame.Angles(0, math.rad(angle or 0), 0),
		Vector3.new(w, h, d),
		col,
		mat,
		solid
	)
end
local function walk(n, x, y, w, d, z)
	part(n, x, y, z - 1.5, w, 3, d, "8d877c", 0, Enum.Material.Concrete, true)
end
walk("Paver path", 130, 25.45, 59.5, 4, 5.27)
walk("Paver path", 104, 34, 7.2, 13.05, 5.24)
walk("Paver path", 158.9, 34.6, 6.27, 14.34, 5.23)
walk("Paver path", 169.9, 42, 16.26, 6.65, 5.24)

for i = 0, 13 do
	part("Joint", 102 + i * 4.2, 25.45, 5.277, 0.048, 0.021, 3.98, "57534d")
end
local src = template()
local function wedge(name, x, y, wide, length, front, back)
	local a = math.atan((back - front) / length)
	local u = src:Clone()
	u.Name = name
	u.Size = Vector3.new(wide, 2, length / math.cos(a))
	u.CFrame = c * CFrame.new(x, (front + back) / 2, -y) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -1, 0)
	u.Parent = g
end
wedge("Garage approach", 268.5, 18.08, 55, 4.14, 3.62, 5.255)
wedge("Garage landing", 268.5, 26.64, 55, 13.02, 5.255, 5.255)
local apron = md["Parking and drives"]["Store apron"]
apron.Size += Vector3.new(0.055, 0, 0.04)
local face = part("Leacock roadside sign", 29, 30, 10.1, 6.74, 6.24, 0.46, "ccc8ba", -47)
local ui = Instance.new("SurfaceGui")
ui.Face = Enum.NormalId.Front
ui.PixelsPerStud = 70
ui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
ui.LightInfluence = 0.86
ui.Parent = face
for i, line in { "LEACOCK", "Shoe Store", "→" } do
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.fromHex(i == 3 and "853824" or "302f29")
	t.Text = line
	t.TextScaled = true
	t.Size = UDim2.fromScale(0.91, 0.28)
	t.Position = UDim2.fromScale(0.045, (i - 1) * 0.315 + 0.026)
	t.Parent = ui
end
for _, i in { -1, 1 } do
	local x = 29 + 2.39 * i
	local y = 30 - 2.56 * i
	part("Sign post", x, y, 8.44, 0.47, 10.76, 0.47, "d2cab9", -47)
	part("Post cap", x, y, 13.91, 0.72, 0.33, 0.72, "d2cab9", -47)
end
part("Postal post", 20, 50, 6.48, 0.42, 5.5, 0.42, "4a3626")
part("Mailbox", 20, 50, 9.09, 2.43, 1.14, 1.15, "242523")
for i = 0, 15 do
	local a = i * math.pi / 30
	local x = 35 - 18 * math.cos(a)
	local y = 34 - 16 * math.sin(a)
	part("Curved curb", x, y, H(x, y) - 0.22, 1.2, 1.25, 2.06, "96816b", i * 6, Enum.Material.Concrete, true)
end
for i = 0, 25 do
	local y = 36 + 4.1 * i
	part("Road curb", 17, y, H(18, y) - 0.14, 1.2, 1.25, 4.11, "96816b", 0, Enum.Material.Concrete, true)
end
for i = 0, 15 do
	part("Curb", 37 + 4 * i, 18, 3.42, 4.01, 1.04, 1.14, "96816b", 0, Enum.Material.Concrete, true)
end
g.Parent = md
game.ChangeHistoryService:SetWaypoint("Leacock frontage and approaches")
return #g:GetDescendants()
