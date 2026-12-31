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

local root = workspace.Scenery["Bridge Lane | Dairy Farm"]
local src = workspace.Scenery["Crossing Lane | Dairy Farm"].BankBarn:FindFirstChildOfClass("SurfaceAppearance")
local count, tris, drives = 0, 0, 0
local road = template()
local expected = game.HttpService:JSONDecode(
	[[{"BridgeBankBarn":{"c":[68.22750091552734,18.725000381469727,-237.54749298095703],"size":[82.14500427246094,49.45000076293945,157.9550018310547],"nv":6364,"nt":9612,"id":"72769086319079"},"BridgeTowers":{"c":[103.52000045776367,32.34700012207031,-146.64910888671875],"size":[46.14000701904297,72.69400024414062,29.198211669921875],"nv":6548,"nt":9024,"id":"80464621757063"},"BridgeHomesteads":{"c":[-109.28750038146973,13.969999313354492,-229.99999237060547],"size":[165.17499923706055,39.939998626708984,134.59999084472656],"nv":7876,"nt":11864,"id":"102002661796354"},"BridgeOutbuildings":{"c":[0.6350021362304688,8.22499942779541,-147.7499942779541],"size":[427.87001037597656,28.44999885559082,319.0999870300293],"nv":6730,"nt":10204,"id":"76665443832030"},"BridgePaddocks":{"c":[21.5,4.20499974489212,-113.13499450683594],"size":[455.5199890136719,9.889999747276306,426.2699890136719],"nv":5960,"nt":10288,"id":"122586373243419"},"BridgeLagoon":{"c":[264.50000762939453,2.337500035762787,-293.8626480102539],"size":[181.52000427246094,7.8750001192092896,88.26530456542969],"nv":1432,"nt":1826,"id":"111439075431188"}}]]
)
for key, d in expected do
	local p = root:FindFirstChild(key)
	assert(p and p:IsA("MeshPart") and p.MeshId == "rbxassetid://" .. d.id)
	assert((p.Position - (cf * Vector3.new(unpack(d.c)))).Magnitude < 0.01)
	assert((p.MeshSize - p.Size).Magnitude < 0.02)
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	for _, prop in { "ColorMap", "NormalMap", "MetalnessMap", "RoughnessMap" } do
		assert(sa[prop] ~= "" and sa[prop] == src[prop])
	end
	count += 1
	tris += p:GetAttribute("Triangles")
end
for _, v in root:GetDescendants() do
	if v:IsA("BasePart") then
		assert(v.Anchored)
	end
end
for _, v in root["Farm drives"]:GetChildren() do
	assert(v.Material == road.Material and v.MaterialVariant == road.MaterialVariant and v.Color == road.Color)
	drives += 1
end
local p = root["Farm drives"]["Main lane"]
local gap = ((road.CFrame * Vector3.new(0, road.Size.Y / 2, -road.Size.Z / 2)) - (p.CFrame * Vector3.new(
	0,
	p.Size.Y / 2,
	p.Size.Z / 2
))).Magnitude
return game.HttpService:JSONEncode({
	Meshes = count,
	Triangles = tris,
	Drives = drives,
	Trees = #root["Farm trees"]:GetChildren(),
	junctionGap = gap,
	atlas = src.ColorMap,
})
