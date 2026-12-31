local commit = true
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

local assets = game.HttpService:JSONDecode(
	[=[{"RedBankBarn":{"c":[203.11499404907227,18.322500228881836,55.49999809265137],"size":[153.18999481201172,48.64500045776367,93.56000137329102],"nv":5680,"nt":8588,"id":"130614507865041"},"RedSilos":{"c":[181,31.025001525878906,114.95293807983398],"size":[47.040008544921875,70.05000305175781,29.85413360595703],"nv":6096,"nt":8400,"id":"118982277064068"},"RedHouse":{"c":[149.7874984741211,20.39499855041504,-110.3375015258789],"size":[76.76499938964844,38.78999710083008,51.66499328613281],"nv":4444,"nt":6700,"id":"120010872310162"},"RedShop":{"c":[250.38499450683594,14.374999523162842,-71.68821620941162],"size":[119.82998657226562,38.34999942779541,107.3264331817627],"nv":4678,"nt":7044,"id":"83573726420671"},"RedYard":{"c":[188.76000213623047,6.25499963760376,195.24500274658203],"size":[143.97999572753906,22.589999198913574,71.99000549316406],"nv":3244,"nt":4860,"id":"112524783912205"},"RedFeed":{"c":[246.2249984741211,3.5749998092651367,100.78000259399414],"size":[80.05000305175781,23.049999237060547,54.040000915527344],"nv":1936,"nt":2898,"id":"81159307591953"},"RedTank":{"c":[343.46250915527344,-1.7049996852874756,114.9375],"size":[139.47500610351562,11.690001010894775,82.52499389648438],"nv":2632,"nt":4896,"id":"134704060880858"},"RedGarden":{"c":[152.60873126983643,11.894404172897339,-112.59231853485107],"size":[325.62616539001465,14.588808536529541,171.66463661193848],"nv":4322,"nt":6686,"id":"93950257171268"},"RoseZinc":{"c":[188.06827926635742,23.976406812667847,65.33813667297363],"size":[180.2934341430664,32.94718790054321,250.77627182006836],"nv":1576,"nt":2364,"id":"101407050921721"}}]=]
)
local src = workspace.Scenery["Crossing Lane | Dairy Farm"].BankBarn:FindFirstChildOfClass("SurfaceAppearance")
assert(src and src.ColorMap == "rbxassetid://100850012273278")
assert(not workspace.Scenery:FindFirstChild(name))
local root = Instance.new("Model")
root.Name = name
local base = rc * CFrame.new(0, -8.25, 0)
root.WorldPivot = base
local triangles = 0
for key, d in assets do
	local v = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	local size = Vector3.new(unpack(d.size))
	assert((v.MeshSize - size).Magnitude < 0.01, "Mesh size mismatch " .. key)
	v.Name = key
	v.Size = size
	v.CFrame = base * CFrame.new(unpack(d.c))
	v.Anchored = true
	v.CanCollide = false
	v.CanTouch = false
	v.CanQuery = false
	v.Color = Color3.new(1, 1, 1)
	v.Material = Enum.Material.SmoothPlastic
	v.DoubleSided = true
	local a = src:Clone()
	if key == "RoseZinc" then
		a.Color = Color3.fromRGB(216, 142, 129)
	end
	a.Parent = v
	v:SetAttribute("Triangles", d.nt)
	v.Parent = root
	triangles += d.nt
end
root:SetAttribute("TriangleCount", triangles)
root:SetAttribute("Source", "Red Roof Dairy.blend")
local function group(k)
	local m = Instance.new("Model")
	m.Name = k
	m.Parent = root
	return m
end
local roads = group("Farm drives")
for _, d in drives do
	local label, x0, x1, y0, y1, h0, h1, sy = unpack(d)
	local v = lane:Clone()
	v.Name = label
	local angle = math.atan2(h1 - h0, if sy then (y1 - y0) else (x1 - x0))
	v.Size =
		Vector3.new((x1 - x0) / (if sy then 1 else math.cos(angle)), 2, (y1 - y0) / (if sy then math.cos(angle) else 1))
	v.CFrame = rc
		* CFrame.new((x1 + x0) / 2, 21.25 + (h1 + h0) / 2, -(y1 + y0) / 2)
		* (if sy then CFrame.Angles(angle, 0, 0) else CFrame.Angles(0, 0, angle))
		* CFrame.new(0, -1, 0)
	v.Anchored = true
	v.Parent = roads
end
local proxies = group("Building collisions")
local function proxy(label, l, r, b, t, z, h)
	local v = Instance.new("Part")
	v.Name = label
	v.Anchored = true
	v.CanTouch = false
	v.Transparency = 1
	v.CastShadow = false
	v.Size = Vector3.new(r - l, h + 1, t - b)
	v.CFrame = rc * CFrame.new((l + r) / 2, 21.25 + z + (h - 1) * 0.5, -(b + t) / 2)
	v.Parent = proxies
end
proxy("Bank barn", 130, 187, -101, -10, -29.5, 24)
proxy("Dairy wing", 187, 277, -70, -27, -29.5, 15)
proxy("House", 123, 161, 87, 135, -24.5, 21.5)
proxy("Kitchen", 161, 187, 90, 124, -24.5, 12.6)
proxy("Shop", 200, 235, 21, 76, -28.3, 23)
proxy("Machinery garage", 235, 309, 24, 73, -28.3, 15.6)
proxy("Feed house", 207, 230, -126, -98, -31.45, 11)
for _, t in
	{ { 165, -115, 7.1, -29.5, 60 }, { 181, -119, 7.1, -29.5, 60 }, { 197, -122, 7.1, -29.5, 59 }, {
		376,
		-119,
		36.3,
		-34.85,
		5.84,
	} }
do
	local x, y, r, z, h = unpack(t)
	local v = Instance.new("Part")
	v.Name = if r < 10 then "Silo" else "Holding tank"
	v.Anchored = true
	v.CanTouch = false
	v.Transparency = 1
	v.CastShadow = false
	v.Shape = Enum.PartType.Cylinder
	v.Size = Vector3.new(h, 2 * r, 2 * r)
	v.CFrame = rc * CFrame.new(x, 21.25 + z + h / 2, -y) * CFrame.Angles(0, 0, math.pi / 2)
	v.Parent = proxies
end
if commit then
	root.Parent = workspace.Scenery
	game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | barns, house, tank, pens and paved lane")
else
	root:Destroy()
end
return tostring(commit) .. " | " .. triangles .. " triangles"
