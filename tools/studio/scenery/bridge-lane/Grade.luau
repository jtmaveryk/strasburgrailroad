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
local p = template()
local terrain = workspace.Terrain
local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
for _, x in { -300, 430 } do
	for _, y in { -125, 446 } do
		local pt = xyz(x, y)
		lo = lo:Min(pt)
		hi = hi:Max(pt)
	end
end
local region = Region3.new(Vector3.new(lo.X, -52, lo.Z), Vector3.new(hi.X, 8, hi.Z)):ExpandToGrid(4)
local origin = region.CFrame.Position - region.Size / 2
local mat, occ = terrain:ReadVoxels(region, 4)
local sz = occ.Size
local E = Enum.Material
local function blend(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function inArea(x, y, a, b, c, d, r)
	return blend(1 - math.sqrt(math.max(a - x, 0, x - b) ^ 2 + math.max(c - y, 0, y - d) ^ 2) / r)
end
local paths = {
	-- main junction and barn apron
	{ -107, -79, -70, -42, 10, E.Sand },
	{ -70, -42, -33, 6, 10, E.Sand },
	{ -33, 6, -8, 17, 12, E.Sand },
	{ 7, 109, 61, 109, 21, E.Limestone },
	{ 22, 122, 42, 152, 17, E.Limestone },
	{ 32, 143, 82, 144, 10, E.Limestone },
	{ 15, 169, 24, 198, 12, E.Limestone },
	{ 12, 208, 28, 225, 11, E.Limestone },
	{ 15, 265, 36, 264, 9, E.Limestone },
	{ 18, 89, 68, 92, 11, E.Limestone },
	{ 55, 90, 91, 94, 8, E.Ground },
	-- cattle lanes and feed lots
	{ 75, 105, 162, 97, 10, E.Ground },
	{ 168, 95, 154, 59, 7, E.Ground },
	{ 154, 59, 118, 50, 7, E.Ground },
	{ 118, 50, 84, 50, 9, E.Ground },
	{ 96, 52, 93, 94, 9, E.Ground },
	{ 151, 95, 161, 111, 8, E.Ground },
	{ 168, 104, 211, 105, 6, E.Ground },
	{ 207, 105, 223, 109, 7, E.Ground },
	{ 214, 92, 227, 112, 8, E.Ground },
	{ 227, 112, 250, 139, 7, E.Ground },
	{ 32, -20, 70, -20, 7, E.Limestone },
	{ 35, -20, 8, -14, 7, E.Limestone },
	{ 68, -21, 75, -82, 5, E.Ground },
	{ 54, -18, 39, -65, 6, E.Ground },
	-- lagoon route
	{ 194, 218, 198, 191, 7, E.Ground },
	{ 198, 191, 231, 155, 7, E.Ground },
	{ 194, 219, 325, 222, 10, E.Ground },
	{ 325, 222, 391, 217, 9, E.Ground },
	{ 190, 216, 178, 266, 7, E.Ground },
	{ 178, 266, 178, 305, 7, E.Ground },
	{ 177, 306, 198, 304, 6, E.Ground },
	{ 179, 300, 163, 292, 4, E.Ground },
	{ 173, 300, 158, 320, 3, E.Ground },
	{ 159, 320, 53, 328, 3.2, E.Ground },
	{ 53, 328, 12, 328, 6, E.Limestone },
	{ 9, 301, 18, 363, 7, E.Limestone },
	{ 18, 363, 20, 386, 5, E.Limestone },
	-- home paths
	{ -104, 235, -115, 236, 7, E.Limestone },
	{ -175, 232, -191, 229, 4, E.Limestone },
	{ -194, 230, -203, 248, 3, E.Ground },
	{ -175, 230, -174, 222, 4, E.Limestone },
	{ -130, 160, -155, 189, 2.8, E.Ground },
	{ -110, 190, -88, 193, 4, E.Ground },
	{ -92, 194, -90, 232, 4.5, E.Ground },
	{ -53, 202, -47, 228, 3.6, E.Limestone },
}
local function d2(x, y, a, b, c, d)
	local dx, dy = c - a, d - b
	local t = math.clamp(((x - a) * dx + (y - b) * dy) / (dx * dx + dy * dy), 0, 1)
	return (x - a - t * dx) ^ 2 + (y - b - t * dy) ^ 2
end
local changed, count = 0, {}
for i = 1, sz.X do
	for k = 1, sz.Z do
		local wx, wz = origin.X + 4 * i - 2, origin.Z + 4 * k - 2
		local x, y = localAt(Vector3.new(wx, 0, wz))
		local w = math.max(
			inArea(x, y, -218, 107, 85, 331, 68),
			inArea(x, y, 91, 357, 90, 340, 63),
			inArea(x, y, -20, 120, -18, 100, 27),
			inArea(x, y, 28, 118, -105, 3, 12),
			inArea(x, y, -100, 40, -12, 96, 46),
			inArea(x, y, -5, 35, 290, 358, 46)
		)
		if x > 116 then
			w *= blend((y - (20 + 0.13 * (x - 126))) / 17)
		end
		if x > 22 and x <= 116 then
			w *= blend((y + 108) / 6)
		end
		local spur = d2(x, y, -107, -79, -70, -42) < 130 or d2(x, y, -70, -42, -33, 6) < 130
		if w < 0.001 and not spur then
			continue
		end
		local col, top, existing = 0, 0, E.Air
		for j = sz.Y, 1, -1 do
			if occ[i][j][k] > 0.01 then
				col = origin.Y + 4 * (j - 1) + occ[i][j][k] * 4
				top = j
				existing = mat[i][j][k]
				break
			end
		end
		if
			top == 0
			or top >= sz.Y
			or (
				existing ~= E.Grass
				and existing ~= E.Sand
				and existing ~= E.Ground
				and existing ~= E.LeafyGrass
				and existing ~= E.Limestone
			)
		then
			continue
		end
		local soil = if w > 0.65 then E.LeafyGrass else existing
		if existing == E.Sand then
			soil = existing
		end
		for _, seg in paths do
			local a, b, c, d, r, typ = table.unpack(seg)
			if
				x < math.min(a, c) - r - 2
				or x > math.max(a, c) + r + 2
				or y < math.min(b, d) - r - 2
				or y > math.max(b, d) + r + 2
			then
				continue
			end
			if d2(x, y, a, b, c, d) < (r + math.noise(x * 0.06, y * 0.06) * 1.8) ^ 2 then
				soil = typ
				break
			end
		end
		if
			x > 108 and x < 181 and y > 113 and y < 245
			or x > 90 and x < 170 and y > 164 and y < 193
			or x > 164 and x < 212 and y > 63 and y < 110
			or x > 31 and x < 117 and y < -19
			or x > 82 and x < 117 and y < 50
		then
			soil = E.Ground
		end
		-- The Studio terrain isosurface is two studs above the occupancy integral here.
		if x > -91 and x < -38 and y > 109 and y < 163 then
			soil = E.Grass
		end
		if soil == E.LeafyGrass then
			local edge = math.noise(x / 32, y / 32) * 15
			if
				y > 350 + edge
				or x < -220 + edge
				or x > 365 + edge
				or (x < -32 and y < 94 + edge)
				or (x > 230 + edge and y < 190 + edge)
				or (x > 99 and y > 284 and x < 149)
				or (x < -40 and y > 307 + edge)
				or (x < -209 and y < 222 + edge)
			then
				soil = E.Grass
			end
		end
		local target = -23.24
		-- shoulder and grade beneath the paved strips
		if
			x > 11 and x < 32.5 and y > 159 and y < 215
			or x > 10 and x < 37 and y > 248 and y < 279
			or math.abs(x) < 16.2 and y < 235
			or x >= -108 and x <= 2 and y >= 214 and y <= 239
			or x >= -166 and x < -104 and y >= 226 and y <= 246
			or x > -10 and x < 12 and y >= 232 and y < 316
		then
			target = -23.82
			soil = E.Limestone
		end
		if x > 201 and x < 340 and y > 266 and y < 321 then
			target = -24.25
		end
		local height = col + (target - col) * w
		if height <= origin.Y or height >= origin.Y + region.Size.Y then
			continue
		end
		for j = 1, sz.Y do
			local bottom = origin.Y + 4 * (j - 1)
			local vol = math.clamp((height - bottom) / 4, 0, 1)
			if vol == 0 then
				if occ[i][j][k] > 0 then
					mat[i][j][k] = E.Air
					occ[i][j][k] = 0
				end
			elseif bottom + 4 >= height - 4 or j > top then
				mat[i][j][k] = soil
				occ[i][j][k] = vol
			end
		end
		changed += 1
		count[soil.Name] = (count[soil.Name] or 0) + 1
	end
end
assert(changed > 11000 and changed < 26000)
if commit then
	terrain:WriteVoxels(region, 4, mat, occ)
	game.ChangeHistoryService:SetWaypoint("Bridge Lane | grade only the farm yard and paths")
end
return game.HttpService:JSONEncode({ committed = commit, changed = changed, soil = count })
