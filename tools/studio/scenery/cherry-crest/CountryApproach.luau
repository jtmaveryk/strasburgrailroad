local cf = CFrame.new(-12632.1934, 15.4361086, 1605.91162) * CFrame.Angles(0, math.rad(-60), 0)
local s = 1
local function pos(x, z, y)
	return cf * Vector3.new(x * s, y or 0, z * s)
end
local q = RaycastParams.new()
q.FilterType = Enum.RaycastFilterType.Include
q.FilterDescendantsInstances = { workspace.Terrain }
local function gr(x, z)
	return workspace:Raycast(pos(x, z, 55), Vector3.new(0, -100, 0), q)
end
local function vstr(p)
	return string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z)
end
local function loc(p)
	return cf:PointToObjectSpace(p) / s
end

local V = Vector3.new
local function site(x, y, z)
	return cf * V(y, z - 15.4361086, x)
end
local function height(x, y)
	local h = workspace:Raycast(site(x, y, 160), V(0, -240, 0), q)
	assert(h, "No ground")
	return h.Position.Y
end
local function world(x, y, z, a)
	return CFrame.new(site(x, y, z)) * cf.Rotation * CFrame.Angles(0, math.rad(a - 90), 0)
end
local mill = workspace.Scenery["Cherry Crest | Feed Mill Playground"]
local sourceFence = mill:FindFirstChild("Split rail 01", true)
local sourceSeat = mill:FindFirstChild("Blue picnic bench 01", true)
local f = workspace.Scenery["Cherry Crest | Country Pig Races"].pigRun_0.CFrame
assert((f.Position - site(356, 430, 13.91)).Magnitude < 0.2)
local groundOps = {
	{ f * CFrame.new(3, 0, 28), 13, 7, "Ground" },
	{ f * CFrame.new(-15, 0, 32), 4.8, 12, "Ground" },
	{ f * CFrame.new(0, 0, -38.5), 34, 10.5, "Ground" },
}
local t = workspace.Terrain
local changed = 0
local tiles = {}
for _, op in groundOps do
	local f, w, d, k = table.unpack(op)
	local hx = math.abs(f.XVector.X) * w + math.abs(f.ZVector.X) * d
	local hz = math.abs(f.XVector.Z) * w + math.abs(f.ZVector.Z) * d
	for i = math.floor((f.X - hx) / 64), math.floor((f.X + hx) / 64) do
		for j = math.floor((f.Z - hz) / 64), math.floor((f.Z + hz) / 64) do
			local key = i .. ":" .. j
			if not tiles[key] then
				tiles[key] = { i, j, {} }
			end
			table.insert(tiles[key][3], op)
		end
	end
end
for _, tile in tiles do
	local i, j, ops = table.unpack(tile)
	local a = V(i * 64, 0, j * 64)
	local region = Region3.new(a, a + V(64, 64, 64))
	local mats, oc = t:ReadVoxels(region, 4)
	local dirty = false
	for u = 1, 16 do
		for v = 1, 16 do
			local p = a + V(u * 4 - 2, 0, v * 4 - 2)
			local new = nil
			for _, op in ops do
				local pt = op[1]:PointToObjectSpace(p)
				if math.abs(pt.X) <= op[2] and math.abs(pt.Z) <= op[3] then
					new = Enum.Material[op[4]]
				end
			end
			if new then
				local top = nil
				for h = 16, 2, -1 do
					if oc[u][h][v] > 0 then
						top = top or h
						if h < top - 1 then
							break
						end
						local old = mats[u][h][v]
						if
							old == Enum.Material.Grass
							or old == Enum.Material.LeafyGrass
							or old == Enum.Material.Ground
						then
							if old ~= new then
								mats[u][h][v] = new
								dirty = true
								changed += 1
							end
						end
					end
				end
			end
		end
	end
	if dirty then
		t:WriteVoxels(region, 4, mats, oc)
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Country Pig Races | foot traffic")
return changed
