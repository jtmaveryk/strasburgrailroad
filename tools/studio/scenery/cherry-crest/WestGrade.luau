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
local pads = {
	{ 213, 555, 68, 35, -9, 23.5, 30 },
	{ 399, 415, 44, 31, -9, 13.9, 36 },
	{ 95, 558, 24, 16, -4, 18.45, 19 },
	{ 180, 408, 29, 18, -12, 14.45, 16 },
	{ 113, 410, 17, 14, -6, 16.85, 13 },
}
local terrain = workspace.Terrain
local out = {}
for _, pad in pads do
	local x, y, w, d, a, z, r = table.unpack(pad)
	local f = world(x, y, 0, a)
	local rad = math.sqrt(w * w + d * d) + r
	local region = Region3.new(f.Position - V(rad, 0, rad), f.Position + V(rad, 60, rad)):ExpandToGrid(4)
	local m, o = terrain:ReadVoxels(region, 4)
	local count = 0
	local maxcut = 0
	local maxfill = 0
	local skip = 0
	for i = 1, #m do
		for j = 1, #m[i][1] do
			local v = f:PointToObjectSpace(region.CFrame.Position - region.Size / 2 + V(4 * i - 2, 0, 4 * j - 2))
			local dist = Vector2.new(math.max(math.abs(v.X) - w, 0), math.max(math.abs(v.Z) - d, 0)).Magnitude
			if dist >= r then
				continue
			end
			local top = 15
			while top > 0 and o[i][top][j] == 0 do
				top -= 1
			end
			if top == 0 or m[i][top][j] ~= Enum.Material.Grass then
				if dist < 1 then
					skip += 1
				end
				continue
			end
			local old = top - 1 + o[i][top][j]
			local b = dist / r
			local finish = old + ((z - 2) * 0.25 - old) * (1 - b * b * (3 - 2 * b))
			maxcut = math.max(maxcut, 4 * (old - finish))
			maxfill = math.max(maxfill, 4 * (finish - old))
			for h = math.max(1, math.ceil(math.min(finish, old))), math.ceil(math.max(finish, old)) do
				if m[i][h][j] == Enum.Material.Grass or m[i][h][j] == Enum.Material.Air then
					o[i][h][j] = math.clamp(finish - h + 1, 0, 1)
					m[i][h][j] = if o[i][h][j] > 0 then Enum.Material.Grass else Enum.Material.Air
				end
			end
			count += 1
		end
	end
	table.insert(out, string.format("%d %d voxels cut %.2f fill %.2f skip %d", x, count, maxcut, maxfill, skip))
	if commit then
		terrain:WriteVoxels(region, 4, m, o)
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Level Cherry Crest playland and pig arena lawns")
end
return table.concat(out, "\n")
