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
local terrain = workspace.Terrain
local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
for _, x in { -162, 170 } do
	for _, y in { -140, 80 } do
		local pt = at(x, y)
		lo = lo:Min(pt)
		hi = hi:Max(pt)
	end
end
local region = Region3.new(Vector3.new(lo.X, -56, lo.Z), Vector3.new(hi.X, 4, hi.Z)):ExpandToGrid(4)
local origin = region.CFrame.Position - region.Size / 2
local mat, occ = terrain:ReadVoxels(region, 4)
local sz = occ.Size
local E = Enum.Material
local function blend(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function area(x, y, a, b, c, d, r)
	return blend(1 - math.sqrt(math.max(a - x, 0, x - b) ^ 2 + math.max(c - y, 0, y - d) ^ 2) / r)
end
local function line(x, y, a, b, c, d)
	local dx, dy = c - a, d - b
	local t = math.clamp(((x - a) * dx + (y - b) * dy) / (dx * dx + dy * dy), 0, 1)
	return math.sqrt((x - a - t * dx) ^ 2 + (y - b - t * dy) ^ 2)
end
local changed, groups, maxDelta = 0, {}, 0
for i = 1, sz.X do
	for k = 1, sz.Z do
		local x, y = site(origin + Vector3.new(4 * i - 2, 0, 4 * k - 2))

		local approach = x >= -153.71 and x < 82 and math.abs(y) < 12.5
		local entrance = x >= 64 and x <= 114 and y <= -14 and y >= -83
		local yard = x > 82 and x < 150 and y > 24 and y < 80
		local strip = x > 112 and x < 136 and y < -89 and y > -133
		if not (approach or entrance or yard or strip) then
			continue
		end
		local top, old, soil = 0, 0, E.Air
		for j = sz.Y, 1, -1 do
			if occ[i][j][k] > 0.01 then
				top = j
				old = origin.Y + (j - 1 + occ[i][j][k]) * 4 + 2
				soil = mat[i][j][k]
				break
			end
		end
		if
			top == 0
			or (
				soil ~= E.Grass
				and soil ~= E.Ground
				and soil ~= E.LeafyGrass
				and soil ~= E.Mud
				and soil ~= E.Sand
				and soil ~= E.Limestone
			)
		then
			continue
		end
		local h = old

		local material = soil
		if approach then
			local road = -23.04236 - (x + 57.146) * (if x < -57.146 then 0.02444 else 5.00764 / 140.146)
			local center = math.clamp((13 - math.abs(y)) / 4, 0, 1)
			h = math.min(old, road - 0.55 - 0.70 * center)
		elseif entrance then
			material = E.Limestone
		elseif yard and soil == E.Grass then
			material = E.LeafyGrass
		elseif strip and soil == E.Grass then
			material = E.LeafyGrass
		end
		if math.abs(h - old) < 0.025 and soil == material then
			continue
		end
		local height = h - 2
		maxDelta = math.max(math.abs(h - old), maxDelta)
		for j = 1, sz.Y do
			local bottom = origin.Y + 4 * (j - 1)
			local vol = math.clamp((height - bottom) / 4, 0, 1)
			if vol == 0 then
				if occ[i][j][k] > 0 then
					mat[i][j][k] = E.Air
					occ[i][j][k] = 0
				end
			elseif bottom + 4 >= height - 4 or j > top then
				mat[i][j][k] = material
				occ[i][j][k] = vol
			end
		end
		changed += 1
		groups[material.Name] = (groups[material.Name] or 0) + 1
	end
end
assert(
	changed < 520 and changed > 38 and maxDelta < 2.45,
	"grade outside expected bounds " .. changed .. " / " .. maxDelta
)
if commit then
	local root = workspace.Scenery[name]
	local tree = root["Farm trees"]["Tree 08"]
	local box, size = tree:GetBoundingBox()
	local bottom = box.Position - Vector3.yAxis * (size.Y / 2)
	local nx, ny = site(bottom)
	local g = at(319, 163)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(g + Vector3.yAxis * 100, Vector3.yAxis * -200, rp)
	if math.abs(nx - 309) < 1 and hit then
		tree:PivotTo(tree:GetPivot() + (hit.Position - Vector3.yAxis * 0.7 - bottom))
	end
	terrain:WriteVoxels(region, 4, mat, occ)
	game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | driveway clearance and yard finish")
end
return game.HttpService:JSONEncode({ committed = commit, columns = changed, soil = groups, maxChange = maxDelta })
