local ground = workspace.Terrain
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { ground }
local function h(x, z)
	return workspace:Raycast(Vector3.new(x, 180, z), Vector3.yAxis * -440, rp)
end
-- Inspect the live meshes in world space. The beveled wheat skirt is offset from the upper rim.
local results = {}
local fields = workspace["West Crossing Fields"]
local function key(p)
	return string.format("%.3f/%.3f/%.3f", p.X, p.Y, p.Z)
end
local pair = fields["Rail Yard Fields"]
for _, v in { pair["Yard Wheat"].Canopy, pair["Yard Corn"].Canopy } do
	local mesh = game.AssetService:CreateEditableMeshAsync(v.MeshContent, { FixedSize = true })
	local pts, low, top, sides = {}, {}, {}, {}
	local scale = v.Size / v.MeshSize
	for _, i in mesh:GetVertices() do
		pts[i] = v.CFrame * (mesh:GetPosition(i) * scale)
	end
	for _, f in mesh:GetFaces() do
		local i, j, k = unpack(mesh:GetFaceVertices(f))
		local a, b, c = pts[i], pts[j], pts[k]
		local tri = { a, b, c }
		local function hem(p, q)
			return math.abs(p.Y - q.Y) > 1 and ((p - q) * Vector3.new(1, 0, 1)).Magnitude < 0.35
		end
		if hem(a, b) or hem(b, c) or hem(c, a) then
			table.insert(sides, tri)
			for l, p in tri do
				local q = tri[l % 3 + 1]
				if math.abs(p.Y - q.Y) > 1 and ((p - q) * Vector3.new(1, 0, 1)).Magnitude < 0.35 then
					local bottom = if p.Y < q.Y then p else q
					low[key(bottom)] = bottom
				end
			end
		else
			for _, p in tri do
				top[key(p)] = p
			end
		end
	end
	mesh:Destroy()
	local res = {
		edges = 0,
		groundSamples = 0,
		open = 0,
		maxGap = -100,
		upperSamples = 0,
		minHeight = 100,
		clipped = 0,
		missingGround = 0,
		sides = #sides,
	}
	for _, tri in sides do
		for j, a in tri do
			local b = tri[j % 3 + 1]
			if not (low[key(a)] and low[key(b)]) then
				continue
			end
			res.edges += 1
			local n = math.max(1, math.ceil((a - b).Magnitude / 0.45))
			for x = 0, n do
				local p = a:Lerp(b, x / n)
				local hit = h(p.X, p.Z)
				if not hit then
					res.missingGround += 1
					continue
				end
				local d = p.Y - hit.Position.Y
				if d > 0.05 then
					res.open += 1
				end
				if d > res.maxGap then
					res.maxGap = d
					res.worst = tostring(p)
				end
				res.groundSamples += 1
				if res.groundSamples % 3000 == 0 then
					task.wait()
				end
			end
		end
	end
	for _, p in top do
		local hit = h(p.X, p.Z)
		if not hit then
			res.missingGround += 1
			continue
		end
		local d = p.Y - hit.Position.Y
		if d < 0.01 then
			res.clipped += 1
		end
		res.minHeight = math.min(res.minHeight, d)
		res.upperSamples += 1
	end
	results[v.Parent.Name] = res
end
return game.HttpService:JSONEncode(results)
