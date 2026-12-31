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
for _, x in { -177, 148 } do
	for _, y in { -30, 32 } do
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

		local edge = x > -171 and x < -69 and math.abs(y) < 13.5
		local corner = x > 123 and x < 138 and y > -15.5 and y < -6.5
		if not (edge or corner) then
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

		if edge then
			local road = -20.6821365 - (x + 153.7167) * (if x < -153.7167 then 0.01571 else 0.02444)
			h = math.min(h, road - 1.05)
		elseif corner then
			h = math.min(h, -29.94)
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
	changed < 116 and changed > 3 and maxDelta < 1.4,
	"grade outside expected bounds " .. changed .. " / " .. maxDelta
)
if commit then
	terrain:WriteVoxels(region, 4, mat, occ)
	game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | transition beneath bank barn threshold")
end
return game.HttpService:JSONEncode({ committed = commit, columns = changed, soil = groups, maxChange = maxDelta })
