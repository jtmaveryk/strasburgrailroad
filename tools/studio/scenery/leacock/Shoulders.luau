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
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Include
p.FilterDescendantsInstances = { workspace.Terrain }
local function H(x, y)
	local a = workspace:Raycast(pt(x, y, 120), Vector3.yAxis * -270, p)
	return a and a.Position.Y or -300
end
local r = RaycastParams.new()
r.FilterType = Enum.RaycastFilterType.Include
r.FilterDescendantsInstances = { workspace["Man Made Objects"] }
local function top(x, y)
	local a = workspace:Raycast(pt(x, y, 100), Vector3.yAxis * -160, r)
	return a and a.Position.Y or -100
end

local md = workspace.Scenery["Leacock Shoe Store"]
assert(game.PlaceId == 5690559708 and md:GetAttribute("Lowered") == 10)
local t = workspace.Terrain
local region = Region3.new(Vector3.new(-17976, -16, 1748), Vector3.new(-16776, 36, 2116)):ExpandToGrid(4)
local mat, oc = t:ReadVoxels(region, 4)
local f = region.CFrame.Position - region.Size * 0.5
local function sat(x)
	return math.clamp(x, 0, 1)
end
local n = { 0, 0, 0, 0 }
for i = 1, oc.Size.X do
	for k = 1, oc.Size.Z do
		local q = c:PointToObjectSpace(f + Vector3.new(4 * i - 2, 0, 4 * k - 2))
		local x, y = q.X, -q.Z
		local target, weight, key
		if x > 405 and x < 1115 and math.abs(y) < 16 then
			target = top(x, y) - 6.9
			weight = sat((16 - math.abs(y)) / 6) * sat((x - 405) / 26) * sat((1115 - x) / 40)
			key = 1
		elseif x > 18 and x < 445 and y < -9 and y > -32 then
			target = top(x, -14) - 2.54
			weight = sat((y + 32) / 11) * sat((-y - 9) / 6) * sat((x - 18) / 10) * sat((445 - x) / 20)
			key = 2
		elseif x > 83 and x < 178 and y > 18 and y < 54 then
			target = 2.85
			weight = sat((x - 83) / 12) * sat((178 - x) / 10) * sat((y - 18) / 7) * sat((54 - y) / 12)
			key = 3
		elseif ((x < -9 and x > -25) or (x > 10 and x < 26 and y < -17)) and y > -152 and y < 176 then
			target = top(0.5, y) - 2.48
			weight = sat((math.abs(x) - 9) / 5)
				* sat((25 - math.abs(x)) / 7)
				* sat((y + 152) / 20)
				* sat((176 - y) / 15)
			key = 4
		else
			continue
		end
		local j0 = 0
		for j = oc.Size.Y, 1, -1 do
			if oc[i][j][k] > 0.001 then
				j0 = j
				break
			end
		end
		if j0 == 0 then
			continue
		end
		local orig = f.Y + 4 * (j0 - 1 + oc[i][j0][k])
		if key == 1 then
			target = math.min(orig, target)
		else
			target = math.max(orig, target)
		end
		local h = orig + (target - orig) * weight
		if math.abs(h - orig) < 0.01 then
			continue
		end
		assert(h > -13 and h < 26 and math.abs(h - orig) < 6)
		local surface = mat[i][j0][k]
		for j = math.max(1, j0 - 3), math.min(j0 + 2, oc.Size.Y) do
			local o = sat((h - f.Y) / 4 - j + 1)
			if o <= 0 then
				mat[i][j][k] = Enum.Material.Air
			elseif j >= j0 or o < 1 then
				mat[i][j][k] = surface
			end
			oc[i][j][k] = o
		end
		n[key] += 1
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Before Leacock shoulder grading")
	t:WriteVoxels(region, 4, mat, oc)
	game.ChangeHistoryService:SetWaypoint("Grade front walk, road shoulders and subgrade")
end
return game.HttpService:JSONEncode(n)
