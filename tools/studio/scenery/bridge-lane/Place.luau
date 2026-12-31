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

assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game.RunService:IsRunning())
local assetData = game.HttpService:JSONDecode(
	[[{"BridgeBankBarn":{"c":[68.22750091552734,18.725000381469727,-237.54749298095703],"size":[82.14500427246094,49.45000076293945,157.9550018310547],"nv":6364,"nt":9612,"id":"72769086319079"},"BridgeTowers":{"c":[103.52000045776367,32.34700012207031,-146.64910888671875],"size":[46.14000701904297,72.69400024414062,29.198211669921875],"nv":6548,"nt":9024,"id":"80464621757063"},"BridgeHomesteads":{"c":[-109.28750038146973,13.969999313354492,-229.99999237060547],"size":[165.17499923706055,39.939998626708984,134.59999084472656],"nv":7876,"nt":11864,"id":"102002661796354"},"BridgeOutbuildings":{"c":[0.6350021362304688,8.22499942779541,-147.7499942779541],"size":[427.87001037597656,28.44999885559082,319.0999870300293],"nv":6730,"nt":10204,"id":"76665443832030"},"BridgePaddocks":{"c":[21.5,4.20499974489212,-113.13499450683594],"size":[455.5199890136719,9.889999747276306,426.2699890136719],"nv":5960,"nt":10288,"id":"122586373243419"},"BridgeLagoon":{"c":[264.50000762939453,2.337500035762787,-293.8626480102539],"size":[181.52000427246094,7.8750001192092896,88.26530456542969],"nv":1432,"nt":1826,"id":"111439075431188"}}]]
)
local src = workspace.Scenery["Crossing Lane | Dairy Farm"].BankBarn:FindFirstChildOfClass("SurfaceAppearance")
assert(src and src.ColorMap == "rbxassetid://100850012273278")
local name = "Bridge Lane | Dairy Farm"
assert(not workspace.Scenery:FindFirstChild(name))
local root = Instance.new("Model")
root.Name = name
root.WorldPivot = cf
local triangles = 0
for key, d in assetData do
	local v = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	local size = Vector3.new(unpack(d.size))
	assert((v.MeshSize - size).Magnitude < 0.01, "Mesh size mismatch " .. key .. " " .. tostring(v.MeshSize))
	v.Name = key
	v.Size = size
	v.CFrame = cf * CFrame.new(unpack(d.c))
	v.Anchored = true
	v.CanCollide = false
	v.CanTouch = false
	v.CanQuery = false
	v.Color = Color3.new(1, 1, 1)
	v.Material = Enum.Material.SmoothPlastic
	v.DoubleSided = true
	src:Clone().Parent = v
	v:SetAttribute("Triangles", d.nt)
	v.Parent = root
	triangles += d.nt
end
root:SetAttribute("TriangleCount", triangles)
root:SetAttribute("Source", "Bridge Farm.blend")
local p = template()
local function group(k)
	local m = Instance.new("Model")
	m.Name = k
	m.Parent = root
	return m
end
local roads = group("Farm drives")
local function paved(label, x1, y1, x2, y2, top)
	local v = p:Clone()
	v.Name = label
	v.Size = Vector3.new(x2 - x1, 2, y2 - y1)
	v.CFrame = cf * CFrame.new((x1 + x2) / 2, top - 1, -(y1 + y2) / 2)
	v.Anchored = true
	v.Parent = roads
end
paved("Main lane", -15.9447, 198.744, 16.0553, 235, 0.00024)
paved("House drive", -108, 215, -15.9447, 236, 0)
paved("Garage court", -164, 226, -108, 247, 0.005)
paved("Narrow lane", -9, 235, 12, 315, 0)
paved("Bank apron", 16.0553, 160, 31.3, 214, 0.001)
paved("Milkhouse apron", 12, 249, 36.2, 278, 0.004)
local proxies = group("Building collisions")
local function proxy(name, x1, x2, y1, y2, top)
	local v = Instance.new("Part")
	v.Name = name
	v.Anchored = true
	v.CanTouch = false
	v.Transparency = 1
	v.CastShadow = false
	v.Size = Vector3.new(x2 - x1, top + 1, y2 - y1)
	v.CFrame = cf * CFrame.new((x1 + x2) / 2, (top - 1) / 2, -(y1 + y2) / 2)
	v.Parent = proxies
end
proxy("Bank barn", 31, 108, 160, 214, 26)
proxy("Dairy wing", 36, 76, 214, 315, 14)
proxy("Equipment", 33.5, 78.5, -10.5, 80.5, 15)
proxy("Heifer barn", 143, 187, 205, 239, 12)
proxy("Feed stack", 167, 191, 71, 101, 7)
proxy("Lane house", -67, -28, 240, 277, 21)
proxy("Lane extension", -63.6, -29.6, 276, 296, 14)
proxy("North house", -190, -143, 198, 225, 18)
proxy("Garden wing", -145, -115, 182, 220, 16)
proxy("Garden annex", -136, -116, 164, 183, 11)
proxy("Garage", -161, -117, 247, 284, 10)
for _, p in { { 88, 143, 6.9, 60 }, { 103.6, 141, 6.6, 55 }, { 119.4, 139.5, 6.6, 55 } } do
	local v = Instance.new("Part")
	v.Name = "Silo"
	v.Anchored = true
	v.CanTouch = false
	v.Transparency = 1
	v.CastShadow = false
	v.Shape = Enum.PartType.Cylinder
	v.Size = Vector3.new(p[4], 2 * p[3], 2 * p[3])
	v.CFrame = cf * CFrame.new(p[1], p[4] / 2, -p[2]) * CFrame.Angles(0, 0, math.pi / 2)
	v.Parent = proxies
end
if commit then
	root.Parent = workspace.Scenery
	game.ChangeHistoryService:SetWaypoint("Bridge Lane | dairy farm, silos, lagoon and drives")
else
	root:Destroy()
end
return "Bridge Lane " .. triangles .. " tris. Commit " .. tostring(commit)
