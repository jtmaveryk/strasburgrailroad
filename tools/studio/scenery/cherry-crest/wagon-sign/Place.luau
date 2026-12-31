local A = game:GetService("AssetService")
local history = game:GetService("ChangeHistoryService")
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game:GetService("RunService"):IsRunning())
local site = workspace.Scenery
local name = "Cherry Crest | Farm Tour Wagon Ride"
assert(not site:FindFirstChild(name), "Existing Farm Tour sign")
local spec = game.HttpService:JSONDecode(
	[=[{"TourFrame":{"size":[20.920000076293945,21.367500066757202,0.8149999976158142],"center":[0,-7.236250042915344,0],"triangles":132,"vertices":72,"material":"Wood","color":"5d503a","palette":["5d503a"],"id":"81137198770022"},"EnamelBoard":{"size":[12.868000030517578,4.124000072479248,0.28299999237060547],"center":[0,0,0],"triangles":484,"vertices":264,"material":"Wood","color":"ffffff","palette":["977c55","e4d9b9","e9dfc2","e5dbbd","cbbc96","cfc3a5"],"id":"135359521737449"},"TourHardware":{"size":[15.920000076293945,5.482444524765015,0.9580000042915344],"center":[0,0.8592778444290161,0],"triangles":2328,"vertices":1252,"material":"Metal","color":"ffffff","palette":["352e24","786e5f","625745","41392e","534b41","54544f","585959","858279","494944","827f73","78776c","403c35","786d57"],"id":"104039531894508"},"WagonLettering":{"size":[12.245949745178223,3.5324199199676514,0.10000000149011612],"center":[-0.00677490234375,0.0010066032409667969,-0.1549999974668026],"triangles":8464,"vertices":4252,"material":"SmoothPlastic","color":"ffffff","palette":["80252b","3a221d","41201d","752129","7d2026","792129","1e2121","152e2b","363739","ede4c9","b0aa8a","425842","e1c276","367352","bed2bb","dae9db","b5d3c8","dce3ce","ddae4d","25563e","242728","274b36","8a917f","2c3834","f9d992","8b947d","132e2a","101d24","251f24","f2c578","3f7043","d89a4b","873f2d","ffde54","dc8925","379546","b0d64d","c17423","eb8936","fff7dc","ffffff","f5bc36","c99244","fff1bb","134338","2f473e","e36a4c","c1c78d","fff9e9","f4ce85","1f4936","163e32"],"id":"112391269806101"},"GeraniumTub":{"size":[3.438910484313965,3.093886435031891,3.394526720046997],"center":[0.004145026206970215,1.2469432055950165,-0.08927106857299805],"triangles":3818,"vertices":2607,"material":"SmoothPlastic","color":"ffffff","palette":["37251e","925441","522f21","643d2d","895640","573328","98634c","593328","372a22","302117","294325","1f331b","2d471f","3d5621","375323","517033","4a6928","213b20","42692e","64823a","2d4319","f85636","b23728","ffdd87","d18726","ce243e","8b1326","f8e9cd","c0a17a","ee3431","a82320","d8352d","9b1824"],"id":"98750901822921"}}]=]
)
local origin = Vector3.new(-13725.04, 34.14, 2056.96)
local frame = CFrame.lookAt(origin, origin + Vector3.new(0.977, 0, -0.216))
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function land(x, z)
	local r = workspace:Raycast(Vector3.new(x, 90, z), Vector3.new(0, -160, 0), rp)
	return r and r.Position.Y or 0, r and r.Material.Name or "-"
end

local near = frame * Vector3.new(-7.55, -17.92, 0)
local far = frame * Vector3.new(7.55, -17.10, 0)
local pot = frame * Vector3.new(-6.63, 0, -1.61)
local yp, surface = land(pot.X, pot.Z)
assert(surface == "Grass" and math.abs(yp - 17.5) < 0.3)
local planter = CFrame.new(pot.X, yp + 0.015, pot.Z) * frame.Rotation
for _, p in { near, far } do
	local g, mat = land(p.X, p.Z)
	assert(mat == "Grass" and g > p.Y and g - p.Y < 1.2)
end
local sign = Instance.new("Model")
sign.Name = name
sign.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
local info = {}
for _, key in { "TourFrame", "EnamelBoard", "TourHardware", "WagonLettering", "GeraniumTub" } do
	local d = spec[key]
	local obj = A:CreateMeshPartAsync(Content.fromAssetId(tonumber(d.id)), {
		RenderFidelity = Enum.RenderFidelity.Precise,
		CollisionFidelity = key == "TourFrame" and Enum.CollisionFidelity.PreciseConvexDecomposition
			or Enum.CollisionFidelity.Box,
	})
	local expected = Vector3.new(table.unpack(d.size))
	assert((expected - obj.MeshSize).Magnitude < 0.05, key .. " size mismatch: " .. tostring(obj.MeshSize))
	obj.Name = key
	obj.Size = expected
	obj.Material = Enum.Material[d.material]
	obj.Color = Color3.fromHex(d.color)
	obj.Anchored = true
	obj.CanCollide = key == "TourFrame" or key == "EnamelBoard"
	obj.CanTouch = false
	obj.CanQuery = obj.CanCollide
	obj.CastShadow = true
	obj.CFrame = (key == "GeraniumTub" and planter or frame) * CFrame.new(table.unpack(d.center))
	obj.Parent = sign
	table.insert(info, { key, obj.MeshId, tostring(obj.MeshSize), obj.RenderFidelity.Name })
end
sign.PrimaryPart = sign.EnamelBoard
local fence
for _, d in workspace:GetPartBoundsInRadius(near + Vector3.new(0, 2, 0), 3) do
	if d.Name == "imagetostl_mesh0" and d.Material == Enum.Material.Wood then
		fence = d
		break
	end
end
if fence then
	sign.TourFrame.Color = fence.Color
	sign.TourFrame.MaterialVariant = fence.MaterialVariant
end
local function clear(cf, size, only)
	local p = Instance.new("Part")
	p.Name = "Wagon clearance check"
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide = false
	p.Anchored = true
	p.CanTouch = false
	local op = OverlapParams.new()
	if only then
		op.FilterType = Enum.RaycastFilterType.Include
		op.FilterDescendantsInstances = { only }
	end
	p.Parent = workspace
	local hits = workspace:GetPartsInPart(p, op)
	p:Destroy()
	for _, h in hits do
		if h ~= workspace.Terrain and (not only or h.CanCollide) then
			return false, h:GetFullName()
		end
	end
	return true, ""
end
for _, p in { near, far } do
	local ok, err = clear(CFrame.new(p.X, 26.8, p.Z) * frame.Rotation, Vector3.new(0.8, 18.18, 0.82))
	assert(ok, "footing overlap " .. err)
end
local ok, err = clear(frame * CFrame.new(0, 1.09, 0), Vector3.new(20.95, 5.3, 0.98))
assert(ok, "board overlap " .. err)
local ok, err = clear(planter * CFrame.new(0, 1.48, 0), Vector3.new(2.4, 2.65, 2.4))
assert(ok, "tub overlap " .. err)
for _, p in workspace:GetPartBoundsInRadius(origin - Vector3.yAxis * 15, 22) do
	assert(not p:IsA("SpawnLocation"))
end
assert(not site:FindFirstChild(name))
history:SetWaypoint("Before Farm Tour gateway")
sign.Parent = site
local open, hit = clear(frame * CFrame.new(0, -9.95, 0), Vector3.new(12.4, 11.9, 4), sign)
if not open then
	sign:Destroy()
	error("blocked arch " .. hit)
end
history:SetWaypoint("Cherry Crest - Farm Tour Wagon Ride")
local c, s = sign:GetBoundingBox()
return game.HttpService:JSONEncode({
	info = info,
	open = open,
	ground = yp,
	near = land(near.X, near.Z) - near.Y,
	far = land(far.X, far.Z) - far.Y,
	wood = sign.TourFrame.Color:ToHex(),
	size = tostring(s),
	pivot = tostring(sign:GetPivot()),
})
