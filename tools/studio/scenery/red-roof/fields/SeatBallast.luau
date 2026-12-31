local commit = false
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

assert(game.PlaceId == 5690559708 and not game.RunService:IsRunning())
local bed = workspace.Track["Eshelman Run Curve"]
local terrain = workspace.Terrain
local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
local list = {}
for i, m in bed:GetChildren() do
	local slab = m:FindFirstChild("Ties")
	assert(
		slab and slab.MeshId == "rbxassetid://869752370" and slab.Size.X == 20 and slab.Material == Enum.Material.Salt
	)
	lo = lo:Min(slab.Position)
	hi = hi:Max(slab.Position)
	table.insert(list, slab)
end
assert(#list == 71)
local region = Region3.new(Vector3.new(lo.X - 26, -4, lo.Z - 26), Vector3.new(hi.X + 26, 24, hi.Z + 26)):ExpandToGrid(4)
local mat, occ = terrain:ReadVoxels(region, 4)
local size = occ.Size
local origin = region.CFrame.Position - region.Size / 2
local targets = {}
for _, p in list do
	local ix = math.floor((p.Position.X - origin.X) / 4 + 1)
	local iz = math.floor((p.Position.Z - origin.Z) / 4 + 1)
	for i = ix - 6, ix + 6 do
		for k = iz - 6, iz + 6 do
			local world = origin + Vector3.new(4 * i - 2, p.Position.Y - origin.Y, 4 * k - 2)
			local x, y = site(world)
			if y < 940 or y > 1906 then
				continue
			end
			local v = p.CFrame:PointToObjectSpace(world)
			local dist = math.sqrt(v.X ^ 2 + math.max(0, math.abs(v.Z) - p.Size.Z / 2) ^ 2)
			if dist > 13.5 then
				continue
			end
			local index = i * size.Z + k
			if not targets[index] or targets[index].dist > dist then
				targets[index] = {
					dist = dist,
					i = i,
					k = k,
					top = p.Position.Y + v.Z * p.CFrame.ZVector.Y + 0.09 - 0.13 * math.clamp((dist - 6) / 3, 0, 1),
					blend = math.clamp((13.5 - dist) / 4, 0, 1)
						* math.clamp((y - 940) / 20, 0, 1)
						* math.clamp((1906 - y) / 14, 0, 1),
				}
			end
		end
	end
end
local total, raised, deepest, highest = 0, 0, 0, 0
for _, q in targets do
	local i, k = q.i, q.k
	local j = size.Y
	while j > 0 and occ[i][j][k] < 0.001 do
		j -= 1
	end
	if j == 0 or mat[i][j][k] ~= Enum.Material.Salt then
		continue
	end
	local old = origin.Y + (j - 1 + occ[i][j][k]) * 4 + 2
	local dz = (q.top - old) * q.blend
	dz = math.clamp(dz, -1.65, 1.85)
	if math.abs(dz) < 0.175 then
		continue
	end
	total += 1
	if dz > 0 then
		raised += 1
	end
	deepest = math.min(dz, deepest)
	highest = math.max(dz, highest)
	for t = j - 1, j + 1 do
		local amount = math.clamp((old + dz - 2 - origin.Y) / 4 - t + 1, 0, 1)
		if math.abs(occ[i][t][k] - amount) > 0.0001 then
			occ[i][t][k] = amount
			mat[i][t][k] = if amount > 0 then Enum.Material.Salt else Enum.Material.Air
		end
	end
end
if commit then
	assert(total < 2350 and deepest > -2.2 and highest < 2.15)
	terrain:WriteVoxels(region, 4, mat, occ)
	game.ChangeHistoryService:SetWaypoint("Eshelman Run Curve | seat ballast on the existing gravel bed")
end
return game.HttpService:JSONEncode({ committed = commit, total = total, raised = raised, low = deepest, high = highest })
