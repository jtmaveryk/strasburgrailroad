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
local rc = cf * CFrame.new(1.5, 0, -1232) * CFrame.Angles(0, math.pi / 2, 0)
local function at(x, y, z)
	return rc * Vector3.new(x, (z or -21.25) + 21.25, -y)
end
local function site(pos)
	local d = rc:PointToObjectSpace(pos)
	return d.X, -d.Z, pos.Y
end

assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game.RunService:IsRunning())
local name = "Red Roof Dairy"
local farm = workspace.Scenery["Bridge Lane | Dairy Farm"]
local lane
for _, p in farm["Farm drives"]:GetChildren() do
	if p.Name == "Narrow lane" and p:IsA("BasePart") then
		local x, y, z = site(p.CFrame * Vector3.new(0, p.Size.Y * 0.5, -p.Size.Z * 0.5))
		if math.abs(x + 57.145) < 0.3 and math.abs(y) < 0.05 and math.abs(z + 23.042) < 0.1 then
			lane = p
		end
	end
end
assert(lane and lane.Material == Enum.Material.Concrete, "The approach road has moved")
-- X or Y slope. All bounds use the top face so adjoining lanes meet at the surface.
local drives = {
	{ "Approach", -57.146, 83, -10.5, 10.5, -23.04236, -28.05, false },
	{ "Forecourt", 83, 129.8, -10.5, 10.5, -28.05, -28.86, false },
	{ "Barn threshold", 129.8, 284, -10.5, -1, -29.47, -28.86, true },
	{ "Cross lane", 129.8, 309, -1, 10.5, -28.86, -28.86, true },
	{ "Garage apron", 134, 309, 10.5, 24.18, -28.86, -28.28, true },
	{ "Sliding door apron", 94, 129.8, -79, -10.5, -29.52, -28.8, true },
	{ "Shop yard", 150, 199.8, 24.18, 55, -28.28, -27.95, true },
}
local ground = workspace.Terrain
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { ground }
local function h(x, z)
	return workspace:Raycast(Vector3.new(x, 180, z), Vector3.yAxis * -440, rp)
end
local root = workspace.Scenery[name]
assert(not root:FindFirstChild("Farm trees"))
local trees = Instance.new("Model")
trees.Name = "Farm trees"
local src = farm["Farm trees"]["Tree 01"]
local b, sz = src:GetBoundingBox()
for _, p in src:GetDescendants() do
	assert(p:IsA("MeshPart"))
end
local entries = {
	{ 106, 143, 33, 215, "a8b5b4" },
	{ 121, 47, 35, 47, "bb6880" },
	{ 195, 116, 19, 11 },
	{ 91, 156, 15, 51 },
	{ 180, 158, 16, 207 },
	{ 226, 142, 13, 76 },
	{ 129, -119, 37, 142, "a5b4ad" },
	{ 309, 172, 19, 255, "ba7386" },
	{ 267, 206, 27, 80, "c9aa69" },
	{ 362, 43, 30, 55, "b89e7c" },
	{ 383, 27, 34, 133 },
	{ 402, 4, 28, 14, "b3a281" },
	{ 396, -14, 33, 166, "af9985" },
	{ 427, 33, 36, 90 },
	{ 444, 8, 20, 309 },
	{ 460, -41, 37, 168, "a48b72" },
	{ 438, -56, 32, 108 },
	{ 473, -71, 41, 150, "bbab87" },
	{ 452, -94, 29, 54 },
	{ 453, -166, 20, 230, "a18f68" },
}

for i, a in entries do
	local x, y, height, yaw = table.unpack(a)
	local g = at(x, y)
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
		if v.MeshId == "rbxassetid://682945142" and a[5] then
			v.Color = Color3.fromHex(a[5])
		end
	end
	m.Parent = trees
end
trees.Parent = root
root.RoseZinc:FindFirstChildOfClass("SurfaceAppearance").Color = Color3.fromRGB(188, 121, 109)
game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | yard trees and faded red roofs")
return #trees:GetChildren()
