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
local cf = c * CFrame.new(1736, -21.25, 0) * CFrame.Angles(0, math.rad(-90), 0)
local function xyz(x, y, z)
	return cf * Vector3.new(x, z or 0, -y)
end
local function localAt(pos)
	local d = cf:PointToObjectSpace(pos)
	return d.X, -d.Z, d.Y
end
local ground = workspace.Terrain
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { ground }
local function h(x, z)
	return workspace:Raycast(Vector3.new(x, 180, z), Vector3.yAxis * -440, rp)
end
assert(game.PlaceId == 5690559708 and not game.RunService:IsRunning())
local root = workspace.Scenery["Bridge Lane | Dairy Farm"]
assert(not root:FindFirstChild("Farm trees"))
local trees = Instance.new("Model")
trees.Name = "Farm trees"
local src
for _, m in workspace.Scenery:GetChildren() do
	if m:IsA("Model") and m.Name == "Model" then
		local b, sz = m:GetBoundingBox()
		local x, y = localAt(b.Position)
		if math.abs(x + 409) < 2 and math.abs(y + 51) < 3 and #m:GetDescendants() == 2 and sz.Y > 85 then
			src = m
			break
		end
	end
end
assert(src)
local b, sz = src:GetBoundingBox()
for _, p in src:GetDescendants() do
	assert(p:IsA("MeshPart"))
end
local entries = {
	{ -82, 266, 43, 224 },
	{ -101, 291, 29, 10 },
	{ -96, 193, 41, 96 },
	{ -82, 211, 26, 89 },
	{ -109, 177, 14, 275 },
	{ -207, 188, 31, 120 },
	{ -194, 159, 34, 234 },
	{ -218, 206, 23, 330 },
	{ -186, 98, 26, 112 },
	{ -161, 89, 34, 65 },
	{ -136, 91, 17, 191 },
	{ -226, 244, 24, 121 },
	{ -221, 294, 32, 19 },
	{ -188, 321, 33, 341 },
	{ -160, 335, 47, 189 },
	{ -129, 340, 48, 61 },
	{ -96, 348, 45, 118 },
	{ -70, 353, 51, 302 },
	{ -47, 369, 41, 240 },
	{ -18, 373, 36, 174 },
	{ -243, 149, 19, 143 },
	{ -266, 114, 24, 205 },
	{ -278, 66, 27, 113 },
	{ -302, 164, 25, 241 },
	{ -335, 196, 22, 222 },
	{ -26, 151, 33, 138 },
	{ -28, 89, 29, 188 },
	{ -32, 109, 17, 276 },
	{ 23, 147, 23, 21 },
	{ 85, 125, 26, 182 },
	{ 210, 181, 39, 237 },
	{ 222, 197, 26, 80 },
	{ 354, 192, 33, 73 },
	{ 377, 180, 48, 90 },
	{ 396, 188, 37, 164 },
	{ 422, 182, 23, 212 },
	{ 445, 176, 38, 332 },
}
local minY = 1e9
for i, a in entries do
	local x, y, height, yaw = table.unpack(a)
	local g = xyz(x, y)
	local hit = h(g.X, g.Z)
	assert(hit and hit.Instance == workspace.Terrain)
	local m = src:Clone()
	m.Name = "Tree " .. string.format("%02d", i)
	m:ScaleTo(m:GetScale() * height / sz.Y)
	local box, size = m:GetBoundingBox()
	local bottom = box.Position - Vector3.yAxis * (size.Y / 2)
	local dest = hit.Position - Vector3.yAxis * math.max(0.7, height * 0.033)
	m:PivotTo(CFrame.new(dest) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(-bottom) * m:GetPivot())
	for _, v in m:GetChildren() do
		v.Anchored = true
		if v.MeshId == "rbxassetid://682945142" and i % 3 == 0 then
			v.Color = Color3.fromRGB(178, 180, 142)
		end
	end
	m.Parent = trees
end
trees.Parent = root
game.ChangeHistoryService:SetWaypoint("Bridge Lane | orchard and field windbreaks")
return #trees:GetChildren()
