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
local f = m.pigRun_0.CFrame
local function ground(x, y)
	local h = workspace:Raycast(f * V(x, 90, -y), V(0, -180, 0), q)
	return h.Position.Y
end
local function tableHeight()
	local rows = {}
	for y = 0, 100, 5 do
		local s = {}
		for x = -60, 60, 5 do
			table.insert(s, string.format("%2d", math.round(ground(x, y))))
		end
		table.insert(rows, y .. " " .. table.concat(s, " "))
	end
	return table.concat(rows, "\n")
end

assert((f.Position - site(356, 430, 13.91)).Magnitude < 0.15)
local t = workspace.Terrain
local a = V(-12832, 0, 2124)
local reg = Region3.new(a, a + V(216, 64, 128))
local mats, oc = t:ReadVoxels(reg, 4)
local function smooth(n)
	n = math.clamp(n, 0, 1)
	return n * n * (3 - 2 * n)
end
local changes = 0
local mx = 0
local non = 0
for i = 1, 54 do
	for j = 1, 32 do
		local pt = f:PointToObjectSpace(a + V(i * 4 - 2, 0, j * 4 - 2))
		local x, y = pt.X, -pt.Z
		if y <= 27.25 or y >= 76 or math.abs(x) >= 67 then
			continue
		end
		local d = math.min(math.max(math.abs(x) - 45, y - 36), math.max(math.abs(x) - 37, y - 52))
		if d >= 24 then
			continue
		end
		local h = 0
		local top = 0
		for k = 1, 16 do
			if oc[i][k][j] > 0 then
				top = k
				h += oc[i][k][j]
			end
		end
		if top == 0 or top == 16 then
			continue
		end
		local col = mats[i][top][j]
		if col ~= Enum.Material.Grass and col ~= Enum.Material.Ground and col ~= Enum.Material.LeafyGrass then
			non += 1
			continue
		end
		local before = h * 4 + 2
		local side = smooth((math.abs(x) - 36) / 30)
		local rise = math.max(0, y - 28.4) * 0.50
		if y > 52 then
			local u = y - 52
			rise = 11.8 + 0.50 * u - 0.008 * u * u
		end
		local goal = 13.906 + rise
		if x < 0 then
			goal += smooth((-x - 27) / 27) * math.max(0, 4 - (y - 28) * 0.092) * smooth((y - 28) / 8)
		end
		local final = before + math.max(0, goal - before) * (1 - side) * (1 - smooth((y - 59) / 17))
		local target = math.round((final - 2) / 4 * 255) / 255
		if target <= h + 0.001 then
			continue
		end
		mx = math.max(mx, final - before)
		local mat = if math.abs(x) < 36 and y < 55 and y >= 28 then Enum.Material.Ground else col
		for k = top, math.ceil(target) do
			oc[i][k][j] = math.max(oc[i][k][j], math.clamp(target - k + 1, 0, 1))
			mats[i][k][j] = mat
		end
		changes += 1
	end
end
if commit then
	local ss = game:GetService("ServerStorage")
	local name = "Country Pig Races | Before hillside seating"
	assert(not ss:FindFirstChild(name))
	local saved = t:CopyRegion(Region3int16.new(Vector3int16.new(-3208, 0, 531), Vector3int16.new(-3155, 15, 562)))
	saved.Name = name
	saved:SetAttribute("CellOrigin", a / 4)
	saved.Parent = ss
	t:WriteVoxels(reg, 4, mats, oc)
	game:GetService("ChangeHistoryService"):SetWaypoint("Restore the bank behind Country Pig Races")
end
return { raised = changes, maximum = mx, nonGrassSkipped = non }
