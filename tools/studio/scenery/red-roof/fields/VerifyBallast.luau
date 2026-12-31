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
local ground = workspace.Terrain
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { ground }
local function h(x, z)
	return workspace:Raycast(Vector3.new(x, 180, z), Vector3.yAxis * -440, rp)
end
local root = workspace.Track["Eshelman Run Curve"]
local count, n, high, low, rails, coverage = 0, 0, -100, 100, 0, 0
local spans = {}
for _, m in root:GetChildren() do
	local t = m.Ties
	local rr = {}
	assert(
		t.MeshId == "rbxassetid://869752370" and t.Material == Enum.Material.Salt and t.Anchored and not t.CanCollide
	)
	for _, p in m:GetChildren() do
		if p.Name == "MeshRail" then
			rails += 1
			table.insert(rr, p)
		end
	end
	assert(#rr == 2)
	local pos = (rr[1].Position + rr[2].Position) / 2
	local d = t.CFrame:PointToObjectSpace(pos)
	assert(math.abs(d.X) < 0.05 and math.abs(d.Y - 1.33) < 0.022)
	count += 1
	local _, yy = site(t.Position)
	table.insert(spans, { yy, t })
	for a = -4, 4 do
		for j = -2, 2 do
			local p = t.CFrame * Vector3.new(j * 3.4, 0, t.Size.Z * a * 0.12)
			local u, v = site(p)
			if v < 960 then
				continue
			end
			local hit = h(p.X, p.Z)
			local dist = hit.Position.Y - p.Y
			high = math.max(dist, high)
			low = math.min(dist, low)
			if dist < -0.50 then
				n += 1
			end
			coverage += 1
		end
	end
end
table.sort(spans, function(a, b)
	return a[1] < b[1]
end)
local seam = -100
for i = 2, #spans do
	local a, b = spans[i - 1][2], spans[i][2]
	for _, x in { -9.99, 0, 9.99 } do
		local l = a.CFrame * Vector3.new(x, 0, 0.5 * a.Size.Z)
		local r = b.CFrame * Vector3.new(x, 0, -0.5 * b.Size.Z)
		seam = math.max(seam, (l - r):Dot(a.CFrame.LookVector))
	end
end
return game.HttpService:JSONEncode({
	bed = count,
	rails = rails,
	low = low,
	high = high,
	samples = coverage,
	unsupported = n,
	worstSeam = seam,
})
