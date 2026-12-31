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
for _, x in { -79, 472 } do
	for _, y in { -278, 255 } do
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
		if x < -67 or y < -267 or y > 246 then
			continue
		end
		-- Do not touch the planting line, including the inward bend in the wheat.
		local wheatEnd = if y < -176 then 90 + 0.354 * (-y - 180) else 29 - 0.492 * (y + 180)
		if y < -37 and x < wheatEnd or y > 15 and x < -39 then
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
		local w = 0
		local function zone(a, b, c, d, r, z)
			local f = area(x, y, a, b, c, d, r)
			if f > 0 then
				h += (z - h) * f
				w = math.max(w, f)
			end
		end
		zone(-10, 101, 26, 174, 27, -23.9)
		zone(111, 187, 82, 139, 32, -24.5)
		zone(117, 244, 90, 147, 16, -24.5)
		zone(250, 319, 156, 202, 39, -23.9)
		zone(146, 311, 16, 77, 27, -28.3)
		zone(181, 242, 82, 126, 9, -24.5)
		zone(76, 127, -81, -20, 24, -29.5)
		zone(124, 285, -75, -6, 18, -29.5)
		zone(123, 202, -131, -40, 21, -29.5)
		zone(113, 265, -234, -157, 28, -33.4)
		zone(207, 275, -132, -84, 11, -31.45)
		zone(274, 336, -131, -72, 12, -31.45 - 3.4 * math.clamp((x - 274) / 62, 0, 1))
		local q = math.sqrt((x - 376) ^ 2 + (y + 119) ^ 2)
		if q < 84 then
			local f = blend((84 - q) / 43)
			h += (-34.85 - h) * f
			w = math.max(w, f)
		end
		local noise = math.noise(x * 0.057, y * 0.057) * 1.7
		local material = soil
		if w > 0.58 then
			material = E.LeafyGrass
		end
		if q <= 39 then
			material = E.Ground
		end
		if x > 112 and x < 266 and y < -158 and y > -235 then
			material = E.Ground
		end
		if x >= 201 and y < -69 and y > -134 and (x < 281 or x < 345 and y < -74 - (x - 282) * 0.45) then
			material = E.Sand
		end
		if
			line(x, y, 192, -142, 247, -146) < 8 + noise
			or line(x, y, 138, -139, 192, -142) < 9 + noise
			or line(x, y, 107, -98, 138, -139) < 9 + noise
			or line(x, y, 94, -79, 107, -98) < 12 + noise
		then
			material = E.Limestone
		end
		if
			line(x, y, 54, -6, 76, -76) < 18 + noise
			or line(x, y, 76, -76, 102, -81) < 15 + noise
			or line(x, y, 118, -88, 130, -78) < 12 + noise
		then
			material = E.Limestone
		end
		if
			line(x, y, 84, 3, 149, 41) < 16 + noise
			or line(x, y, 162, 47, 177, 85) < 8 + noise
			or line(x, y, 285, -8, 303, 4) < 7 + noise
		then
			material = E.Limestone
		end
		if
			line(x, y, 148, 79, 178, 80) < 3.2
			or line(x, y, 149, 78, 147, 89) < 3.1
			or line(x, y, 183, 96, 197, 88) < 3.4
			or line(x, y, 197, 88, 216, 92) < 3
		then
			material = E.Ground
		end
		if
			line(x, y, 282, -128, 334, -130) < 5.67
			or line(x, y, 196, -145, 282, -128) < 5
			or line(x, y, 350, -150, 393, -160) < 5.5
		then
			material = E.Limestone
		end
		for _, d in drives do
			local _, l, r, b, t, h1, h2, sy = unpack(d)
			local u = math.clamp(if sy then (y - b) / (t - b) else (x - l) / (r - l), 0, 1)
			local f = area(x, y, l - 1.9, r + 1.9, b - 1.9, t + 1.9, 9)
			if f > 0 then
				local z = h1 + (h2 - h1) * u - 0.62
				h += (z - h) * f
				w = math.max(w, f)
				if f > 0.41 then
					material = E.Limestone
				end
			end
		end
		if w < 0.01 and material == soil then
			continue
		end
		if y < -37 then
			h = old + (h - old) * blend((x - wheatEnd) / 12)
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
	changed < 17800 and changed > 5400 and maxDelta < 10,
	"grade outside expected bounds " .. changed .. " / " .. maxDelta
)
if commit then
	terrain:WriteVoxels(region, 4, mat, occ)
	game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | grade drive, structures and pasture")
end
return game.HttpService:JSONEncode({ committed = commit, columns = changed, soil = groups, maxChange = maxDelta })
