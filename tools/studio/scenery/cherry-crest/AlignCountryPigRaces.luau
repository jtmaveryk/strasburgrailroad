local commit = true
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

local m = workspace.Scenery["Cherry Crest | Country Pig Races"]
local prev = m.pigRun_0.CFrame
assert((prev.Position - world(399, 415, 13.91, -9).Position).Magnitude < 0.15)
local dst = world(356, 430, prev.Y, -42)
local delta = dst * prev:Inverse()
local old, new = {}, {}
local data = game.HttpService:JSONDecode(
	[==[{"id":7,"sites":[["Country Pig Races","raceBarn",397.1228,403.1477,-9,0],["Country Pig Races","pickup",397.5829,386.8754,-100,0],["Country Pig Races","pigRun",399,415,-9,0],["Country Pig Races","stands",379.9885,448.3851,1,0],["Country Pig Races","stands",404.0059,446.606,-9,0],["Country Pig Races","stands",427.3976,440.8762,-19,0]],"parts":{"raceBarn":[["S","733522",0,-11.17,11.26,12.43,0.19,2.76,0,0,0,"Country Pig Races"],["S","733522",0,-11.17,13.37,7.12,0.19,1.39,0,0,0,"Cherry Crest"],["S","733522",0,11.17,11.26,12.43,0.19,2.76,180,0,0,"Country Pig Races"],["S","733522",0,11.17,13.37,7.12,0.19,1.39,180,0,0,"Cherry Crest"],["H","earth",0,0,6,19,22,12,0,0,0,""],["P","Ground",0,0,40,26,0],["P","Ground",0,-15,24,9,0]],"pickup":[["H","earth",0,0,2.82,6,16,5.7,0,0,0,""]],"pigRun":[["B","net",20.1481,8.2284,1.27,2.3411,0.05,2.38,11.25,0,0,""],["B","net",22.2694,9.107,1.27,2.3411,0.05,2.38,33.75,0,0,""],["B","net",23.893,10.7306,1.27,2.3411,0.05,2.38,56.25,0,0,""],["B","net",24.7716,12.8519,1.27,2.3411,0.05,2.38,78.75,0,0,""],["B","net",24.7716,15.1481,1.27,2.3411,0.05,2.38,101.25,0,0,""],["B","net",23.893,17.2694,1.27,2.3411,0.05,2.38,123.75,0,0,""],["B","net",22.2694,18.893,1.27,2.3411,0.05,2.38,146.25,0,0,""],["B","net",20.1481,19.7716,1.27,2.3411,0.05,2.38,168.75,0,0,""],["B","net",0,20,1.27,38,0.05,2.38,180,0,0,""],["B","net",-20.1481,19.7716,1.27,2.3411,0.05,2.38,-168.75,0,0,""],["B","net",-22.2694,18.893,1.27,2.3411,0.05,2.38,-146.25,0,0,""],["B","net",-23.893,17.2694,1.27,2.3411,0.05,2.38,-123.75,0,0,""],["B","net",-24.7716,15.1481,1.27,2.3411,0.05,2.38,-101.25,0,0,""],["B","net",-24.7716,12.8519,1.27,2.3411,0.05,2.38,-78.75,0,0,""],["B","net",-23.893,10.7306,1.27,2.3411,0.05,2.38,-56.25,0,0,""],["B","net",-22.2694,9.107,1.27,2.3411,0.05,2.38,-33.75,0,0,""],["B","net",-20.1481,8.2284,1.27,2.3411,0.05,2.38,-11.25,0,0,""],["B","net",0,8,1.27,38,0.05,2.38,0,0,0,""],["B","net",21.4874,1.4948,1.27,5.0723,0.05,2.38,11.25,0,0,""],["B","net",26.0836,3.3986,1.27,5.0723,0.05,2.38,33.75,0,0,""],["B","net",29.6014,6.9164,1.27,5.0723,0.05,2.38,56.25,0,0,""],["B","net",31.5052,11.5126,1.27,5.0723,0.05,2.38,78.75,0,0,""],["B","net",31.5052,16.4874,1.27,5.0723,0.05,2.38,101.25,0,0,""],["B","net",29.6014,21.0836,1.27,5.0723,0.05,2.38,123.75,0,0,""],["B","net",26.0836,24.6014,1.27,5.0723,0.05,2.38,146.25,0,0,""],["B","net",21.4874,26.5052,1.27,5.0723,0.05,2.38,168.75,0,0,""],["B","net",0,27,1.27,38,0.05,2.38,180,0,0,""],["B","net",-21.4874,26.5052,1.27,5.0723,0.05,2.38,-168.75,0,0,""],["B","net",-26.0836,24.6014,1.27,5.0723,0.05,2.38,-146.25,0,0,""],["B","net",-29.6014,21.0836,1.27,5.0723,0.05,2.38,-123.75,0,0,""],["B","net",-31.5052,16.4874,1.27,5.0723,0.05,2.38,-101.25,0,0,""],["B","net",-31.5052,11.5126,1.27,5.0723,0.05,2.38,-78.75,0,0,""],["B","net",-29.6014,6.9164,1.27,5.0723,0.05,2.38,-56.25,0,0,""],["B","net",-26.0836,3.3986,1.27,5.0723,0.05,2.38,-33.75,0,0,""],["B","net",-21.4874,1.4948,1.27,5.0723,0.05,2.38,-11.25,0,0,""],["B","net",0,1,1.27,38,0.05,2.38,0,0,0,""],["P","Ground",0,14,71,31,0],["F","s",-42,-16,-42,0],["F","s",-42,0,-42,26],["F","s",-42,26,-32,33],["F","s",42,-16,42,0],["F","s",42,0,42,26],["F","s",42,26,32,33]],"stands":[["H","earth",0,-0.1,1.28,21,2.84,0.6,0,0,0,""],["H","earth",0,3.22,3.06,21,2.84,0.6,0,0,0,""],["H","earth",0,6.54,4.84,21,2.84,0.6,0,0,0,""],["H","earth",0,9.86,6.62,21,2.84,0.6,0,0,0,""],["H","earth",0,13.18,8.4,21,2.84,0.6,0,0,0,""],["H","earth",0,16.5,10.18,21,2.84,0.6,0,0,0,""],["P","Ground",0,8,22,21,0]]},"meshes":{"raceBarn":[["raceBarn_0","f3f2725d4d",3540]],"pickup":[["pickup_0","d8dcc97cf1",4656]],"pigRun":[["pigRun_0","1d43fc1759",2832]],"stands":[["stands_0","c14437da9e",900]]}}]==]
)
for _, s in data.sites do
	local p = world(s[3], s[4], prev.Y, s[5])
	for _, v in data.parts[s[2]] do
		if v[1] == "P" then
			local f = p * CFrame.new(v[3], 0, -v[4])
			table.insert(old, { f, v[5] / 2, v[6] / 2 })
			table.insert(new, { delta * f, v[5] / 2, v[6] / 2 })
		end
	end
end
local function hit(ops, pt)
	for _, r in ops do
		local v = r[1]:PointToObjectSpace(pt)
		if math.abs(v.X) <= r[2] and math.abs(v.Z) <= r[3] then
			return true
		end
	end
end
local t = workspace.Terrain
local center = dst.Position + V(17, 0, 0)
local a = V(math.floor(center.X / 4) * 4 - 116, 0, math.floor(center.Z / 4) * 4 - 116)
local reg = Region3.new(a, a + V(232, 64, 232))
local mats, oc = t:ReadVoxels(reg, 4)
local n, maxDiff, road = 0, 0, 0
local G, D, A = Enum.Material.Grass, Enum.Material.Ground, Enum.Material.Air
for i = 1, 58 do
	for j = 1, 58 do
		local pt = a + V(i * 4 - 2, 0, j * 4 - 2)
		local v = dst:PointToObjectSpace(pt)
		local d = math.min(
			math.max(math.abs(v.X) - 45, v.Z - 20, -v.Z - 36),
			math.max(math.abs(v.X) - 37, v.Z - 18, -v.Z - 52)
		)
		if v.Z > 22 then
			d = math.min(d, math.max(math.abs(v.X) - 17, v.Z - 37))
		end
		local reset = hit(old, pt)
		local dirt = hit(new, pt)
		if d < 24 or reset or dirt then
			local last = 0
			local h = 0
			for k = 1, 16 do
				if oc[i][k][j] > 0 then
					last = k
					h += oc[i][k][j]
				end
			end
			if last == 0 or last == 16 then
				continue
			end
			local col = mats[i][last][j]
			if col ~= G and col ~= D and col ~= Enum.Material.LeafyGrass then
				if d < 0 then
					road += 1
				end
				continue
			end
			local w = math.clamp(1 - d / 24, 0, 1)
			w = w * w * (3 - 2 * w)
			local target = h + (2.97647 - h) * w
			maxDiff = math.max(maxDiff, math.abs(h - target) * 4)
			local material = if dirt then D elseif reset then G else col
			for k = 2, 16 do
				local occ = math.clamp(target - k + 1, 0, 1)
				if occ == 0 then
					mats[i][k][j] = A
				elseif k > math.ceil(target) - 2 or mats[i][k][j] == A then
					mats[i][k][j] = material
				end
				oc[i][k][j] = occ
			end
			n += 1
		end
	end
end
local obstacles = {}
for _, p in workspace:GetPartBoundsInBox(dst * CFrame.new(0, 8, -14), V(89, 26, 66)) do
	if not p:IsDescendantOf(m) and p.Size.Magnitude > 3 then
		table.insert(obstacles, p:GetFullName())
	end
end
if commit then
	assert(road == 0 and #obstacles == 0)
	local undo = game:GetService("ChangeHistoryService")
	undo:SetWaypoint("Before aligning Country Pig Races")
	t:WriteVoxels(reg, 4, mats, oc)
	m:PivotTo(delta * m:GetPivot())
	undo:SetWaypoint("Country Pig Races along west walkway")
end
return { changed = n, grade = maxDiff, road = road, obstacles = obstacles }
