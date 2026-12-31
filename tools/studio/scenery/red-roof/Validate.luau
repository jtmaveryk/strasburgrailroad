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
local m = workspace.Scenery[name]
local assets = game.HttpService:JSONDecode(
	[=[{"RedBankBarn":{"c":[203.11499404907227,18.322500228881836,55.49999809265137],"size":[153.18999481201172,48.64500045776367,93.56000137329102],"nv":5680,"nt":8588,"id":"130614507865041"},"RedSilos":{"c":[181,31.025001525878906,114.95293807983398],"size":[47.040008544921875,70.05000305175781,29.85413360595703],"nv":6096,"nt":8400,"id":"118982277064068"},"RedHouse":{"c":[149.7874984741211,20.39499855041504,-110.3375015258789],"size":[76.76499938964844,38.78999710083008,51.66499328613281],"nv":4444,"nt":6700,"id":"120010872310162"},"RedShop":{"c":[250.38499450683594,14.374999523162842,-71.68821620941162],"size":[119.82998657226562,38.34999942779541,107.3264331817627],"nv":4678,"nt":7044,"id":"83573726420671"},"RedYard":{"c":[188.76000213623047,6.25499963760376,195.24500274658203],"size":[143.97999572753906,22.589999198913574,71.99000549316406],"nv":3244,"nt":4860,"id":"112524783912205"},"RedFeed":{"c":[246.2249984741211,3.5749998092651367,100.78000259399414],"size":[80.05000305175781,23.049999237060547,54.040000915527344],"nv":1936,"nt":2898,"id":"81159307591953"},"RedTank":{"c":[343.46250915527344,-1.7049996852874756,114.9375],"size":[139.47500610351562,11.690001010894775,82.52499389648438],"nv":2632,"nt":4896,"id":"134704060880858"},"RedGarden":{"c":[152.60873126983643,11.894404172897339,-112.59231853485107],"size":[325.62616539001465,14.588808536529541,171.66463661193848],"nv":4322,"nt":6686,"id":"93950257171268"},"RoseZinc":{"c":[188.06827926635742,23.976406812667847,65.33813667297363],"size":[180.2934341430664,32.94718790054321,250.77627182006836],"nv":1576,"nt":2364,"id":"101407050921721"}}]=]
)
local base = rc * CFrame.new(0, -8.25, 0)
local count, nt, anchored, trees, drivesChecked = 0, 0, 0, 0, 0
for key, d in assets do
	local part = m[key]
	assert(part.MeshId == "rbxassetid://" .. d.id, key)
	assert(
		(part.Position - base * Vector3.new(unpack(d.c))).Magnitude < 0.01
			and (part.Size - Vector3.new(unpack(d.size))).Magnitude < 0.01,
		key
	)
	local a = part:FindFirstChildOfClass("SurfaceAppearance")
	assert(a and #a.ColorMap > 10 and #a.NormalMap > 10 and #a.RoughnessMap > 10, key)
	count += 1
	nt += d.nt
end
for _, p in m:GetDescendants() do
	if p:IsA("BasePart") then
		assert(p.Anchored)
		anchored += 1
	end
end
for _, p in m["Farm trees"]:GetChildren() do
	local c, s = p:GetBoundingBox()
	local t = h(c.X, c.Z)
	local diff = t.Position.Y - (c.Y - s.Y / 2)
	assert(diff > 0 and diff < 2, p.Name .. " " .. diff)
	trees += 1
end
local hi = -100
local low = 100
local above = 0
for _, p in m["Farm drives"]:GetChildren() do
	assert(p.Material == lane.Material and p.Color == lane.Color and p.MaterialVariant == lane.MaterialVariant)
	drivesChecked += 1
	for i = -10, 10 do
		for j = -10, 10 do
			local v = p.CFrame * Vector3.new(i * p.Size.X / 20.2, p.Size.Y / 2, j * p.Size.Z / 20.2)
			local t = h(v.X, v.Z)
			local dy = t.Position.Y - v.Y
			hi = math.max(hi, dy)
			low = math.min(low, dy)
			if dy > 0.03 then
				above += 1
			end
		end
	end
end
local gap = (
	(m["Farm drives"].Approach.CFrame * Vector3.new(-m["Farm drives"].Approach.Size.X * 0.5, 1, 0))
	- (lane.CFrame * Vector3.new(0, 1, -lane.Size.Z * 0.5))
).Magnitude
return game.HttpService:JSONEncode({
	meshCount = count,
	triangles = nt,
	anchored = anchored,
	trees = trees,
	drives = drivesChecked,
	terrainMax = hi,
	terrainMin = low,
	above = above,
	join = gap,
	pivot = tostring(m:GetPivot().Position),
})
