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

local sec = game.HttpService:JSONDecode(
	[==[[{"key":"HillsideSeats_1","hash":"485699a069","tri":2736,"levels":[[0,4.32,2.54],[3.32,5.97,4.19],[6.64,7.55,5.77],[9.959999999999999,9.25,7.47],[13.28,10.7,8.92],[16.599999999999998,12.64,10.86]],"legs":[[-9.19,0,1.89],[-9.19,-1.44,0.97],[-3.11,0,1.85],[-3.11,-1.44,1.18],[3.11,0,2.1],[3.11,-1.44,1.48],[9.19,0,2.31],[9.19,-1.44,1.54],[-9.19,3.32,3.65],[-9.19,1.88,3.11],[-3.11,3.32,3.6],[-3.11,1.88,2.95],[3.11,3.32,3.62],[3.11,1.88,3],[9.19,3.32,3.64],[9.19,1.88,3.09],[-9.19,6.64,5.45],[-9.19,5.2,4.74],[-3.11,6.64,5.25],[-3.11,5.2,4.6],[3.11,6.64,5.44],[3.11,5.2,4.68],[9.19,6.64,5.49],[9.19,5.2,4.65],[-9.19,9.96,7.11],[-9.19,8.52,6.53],[-3.11,9.96,6.93],[-3.11,8.52,6.24],[3.11,9.96,6.96],[3.11,8.52,6.36],[9.19,9.96,7.08],[9.19,8.52,6.57],[-9.19,13.28,8.44],[-9.19,11.84,7.78],[-3.11,13.28,8.61],[-3.11,11.84,7.93],[3.11,13.28,8.64],[3.11,11.84,7.92],[9.19,13.28,8.6],[9.19,11.84,7.95],[-9.19,16.6,10.31],[-9.19,15.16,9.52],[-3.11,16.6,10.23],[-3.11,15.16,9.61],[3.11,16.6,10.33],[3.11,15.16,9.77],[9.19,16.6,10.55],[9.19,15.16,9.87]]},{"key":"HillsideSeats_2","hash":"e2e0189de2","tri":2736,"levels":[[0,4.44,2.66],[3.32,5.95,4.17],[6.64,7.76,5.98],[9.959999999999999,9.38,7.6],[13.28,11,9.22],[16.599999999999998,12.72,10.94]],"legs":[[-9.19,0,2.28],[-9.19,-1.44,1.55],[-3.11,0,2.33],[-3.11,-1.44,1.74],[3.11,0,2.36],[3.11,-1.44,1.7],[9.19,0,2.28],[9.19,-1.44,1.43],[-9.19,3.32,3.82],[-9.19,1.88,3.28],[-3.11,3.32,3.92],[-3.11,1.88,3.28],[3.11,3.32,3.76],[3.11,1.88,3.19],[9.19,3.32,3.7],[9.19,1.88,3.23],[-9.19,6.64,5.6],[-9.19,5.2,4.89],[-3.11,6.64,5.72],[-3.11,5.2,5.04],[3.11,6.64,5.64],[3.11,5.2,4.82],[9.19,6.64,5.5],[9.19,5.2,4.77],[-9.19,9.96,7.36],[-9.19,8.52,6.68],[-3.11,9.96,7.23],[-3.11,8.52,6.63],[3.11,9.96,7.15],[3.11,8.52,6.62],[9.19,9.96,7.24],[9.19,8.52,6.63],[-9.19,13.28,8.98],[-9.19,11.84,8.34],[-3.11,13.28,8.98],[-3.11,11.84,8.22],[3.11,13.28,8.75],[3.11,11.84,8.06],[9.19,13.28,8.85],[9.19,11.84,8.12],[-9.19,16.6,10.66],[-9.19,15.16,9.97],[-3.11,16.6,10.6],[-3.11,15.16,10.01],[3.11,16.6,10.65],[3.11,15.16,10.02],[9.19,16.6,10.65],[9.19,15.16,9.94]]},{"key":"HillsideSeats_3","hash":"920fe02dbf","tri":2736,"levels":[[0,4.22,2.44],[3.32,5.94,4.16],[6.64,7.66,5.88],[9.959999999999999,9.27,7.49],[13.28,10.95,9.17],[16.599999999999998,12.58,10.8]],"legs":[[-9.19,0,2.19],[-9.19,-1.44,1.55],[-3.11,0,2.11],[-3.11,-1.44,1.4],[3.11,0,1.8],[3.11,-1.44,1.07],[9.19,0,1.76],[9.19,-1.44,1.11],[-9.19,3.32,3.86],[-9.19,1.88,3.21],[-3.11,3.32,3.52],[-3.11,1.88,2.96],[3.11,3.32,3.44],[3.11,1.88,2.92],[9.19,3.32,3.33],[9.19,1.88,2.72],[-9.19,6.64,5.63],[-9.19,5.2,4.95],[-3.11,6.64,5.34],[-3.11,5.2,4.52],[3.11,6.64,5.14],[3.11,5.2,4.44],[9.19,6.64,5.07],[9.19,5.2,4.35],[-9.19,9.96,7.16],[-9.19,8.52,6.55],[-3.11,9.96,6.93],[-3.11,8.52,6.4],[3.11,9.96,6.86],[3.11,8.52,6.21],[9.19,9.96,6.64],[9.19,8.52,6.04],[-9.19,13.28,8.89],[-9.19,11.84,8.14],[-3.11,13.28,8.44],[-3.11,11.84,7.8],[3.11,13.28,8.24],[3.11,11.84,7.59],[9.19,13.28,8.26],[9.19,11.84,7.61],[-9.19,16.6,10.51],[-9.19,15.16,9.92],[-3.11,16.6,10.39],[-3.11,15.16,9.67],[3.11,16.6,10.04],[3.11,15.16,9.32],[9.19,16.6,9.98],[9.19,15.16,9.36]]}]]==]
)
local function pose(i)
	local n = i - 2
	return f * CFrame.new(n * 24, 0, -(34 - math.abs(n) * 0.74)) * CFrame.Angles(0, math.rad(-n * 3.5), 0)
end
local function elev(cf, x, y)
	local v = f:PointToObjectSpace(cf * V(x, 0, -y))
	return ground(v.X, -v.Z) - f.Y
end
local maxB, minB, seat, step, legs = 0, 100, 100, 100, 0
for i, s in sec do
	local at = pose(i)
	for _, leg in s.legs do
		local depth = elev(at, leg[1], leg[2]) - leg[3]
		maxB = math.max(maxB, depth)
		minB = math.min(minB, depth)
		legs += 1
	end
	for _, row in s.levels do
		for x = -10.5, 10.5, 0.25 do
			seat = math.min(seat, row[2] - 0.25 - elev(at, x, row[1] + 0.79))
			step = math.min(step, row[3] - elev(at, x, row[1] - 0.89))
		end
	end
end
local report = { minFootClearance = step, minSeatClearance = seat, postCount = legs, shallowest = minB, deepest = maxB }

local ids = { "137276556514422", "139073210147626", "126541324431045" }
assert(step > 0.12 and minB > 0.15 and seat > 0.6)
local old = {}
local fences = {}
local template
for _, p in m:GetChildren() do
	if not p:IsA("BasePart") then
		continue
	end
	local pt = f:PointToObjectSpace(p.Position)
	if p.Name == "stands_0" then
		assert(p.MeshId == "rbxassetid://72082996504286")
		template = p
		table.insert(old, p)
	elseif p.Name == "Walk surface" and pt.Z < -24 and math.abs(p.Size.X - 21) < 0.01 then
		table.insert(old, p)
	elseif p.Name == "Split rail" and pt.Z < -27 then
		table.insert(fences, p)
	end
end
assert(#old == 21 and #fences == 2)
local assets = game:GetService("AssetService")
local add = {}
for i, s in sec do
	local at = pose(i)
	local model = assets:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. ids[i]),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert(
		math.abs(model.Size.X - 21) < 0.05
			and model.Size.Y > 11
			and model.Size.Y < 16
			and model.Size.Z > 19
			and model.Size.Z < 20
	)
	model.DoubleSided = true
	model.Anchored = true
	model.CanTouch = false
	model.CanCollide = false
	model.Name = s.key
	model.CFrame = at
	model.Color = template.Color
	model.Material = template.Material
	model.MaterialVariant = template.MaterialVariant
	model:SetAttribute("BlenderSource", "CherryCrestWestHillside.blend")
	model:SetAttribute("Triangles", s.tri)
	table.insert(add, model)
	for j, row in s.levels do
		for k = 1, 2 do
			local b = Instance.new("Part")
			b.Name = (if k == 1 then "Seat " else "Footboard ") .. i .. "." .. j
			b.Transparency = 1
			b.Anchored = true
			b.CanCollide = true
			b.CanTouch = false
			b.CastShadow = false
			b.Size = if k == 1 then V(21, 0.25, 1.565) else V(21, 0.232, 1.005)
			b.CFrame = at * CFrame.new(0, row[1 + k] - b.Size.Y / 2, -row[1] + (if k == 1 then 0 else 1.4))
			table.insert(add, b)
		end
	end
end
local history = game:GetService("ChangeHistoryService")
history:SetWaypoint("Before fitting hillside bleachers")
for _, p in add do
	p.Parent = m
end
for _, p in old do
	p:Destroy()
end
for _, p in fences do
	local sign = math.sign(f:PointToObjectSpace(p.Position).X)
	local a = f * V(sign * 42, 1.445, -26)
	local b = f * V(sign * 36, ground(sign * 36, 34) - f.Y + 1.445, -34)
	local dir = (b - a).Unit
	p.CFrame = CFrame.fromMatrix((a + b) * 0.5, dir, dir:Cross(V(0, 1, 0)):Cross(dir).Unit)
	p.Size = V((b - a).Magnitude * 1.044, p.Size.Y, p.Size.Z)
end
history:SetWaypoint("Country Pig Races | fit benches to hillside")
report.new = #add
report.old = #old
return report
