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
local jobs = game.HttpService:JSONDecode(
	[==[[{"label":"Tandem Swings","k":"swings","prev":[-46,575,3],"fresh":[-35.36,557.22,16.37,-7],"pads":[["Sand",0,0,46,29,0]]},{"label":"Round Bale Racers","k":"bales","prev":[-228,151,-23],"fresh":[-242.05,150.99,17.09,-43],"pads":[["Ground",0,0,50,53,0]]},{"label":"Tractor Display","k":"tractor","prev":[88.2,260,29],"fresh":[101.24,237.23,13.37,19],"pads":[["Ground",0,0,12,16,0]]},{"label":"Tractor Display","k":"tractor","prev":[101.6,267.5,29],"fresh":[115.74,242.29,13.36,19],"pads":[["Ground",0,0,12,16,0]]},{"label":"Tractor Display","k":"tractor","prev":[115,275,29],"fresh":[130.24,247.35,13.35,19],"pads":[["Ground",0,0,12,16,0]]},{"label":"Tractor Display","k":"tractor","prev":[128.4,282.5,29],"fresh":[144.73,252.41,13.34,19],"pads":[["Ground",0,0,12,16,0]]},{"label":"Tractor Display","k":"tractor","prev":[141.8,290,29],"fresh":[159.23,257.46,13.32,19],"pads":[["Ground",0,0,12,16,0]]},{"label":"Tractor Display","k":"museum","prev":[115,275,29],"fresh":[130.24,247.35,13.35,19],"pads":[]},{"label":"Giant Swing","k":"shaker","prev":[199,313,44],"fresh":[211.69,299.86,12.41,44],"pads":[["Sand",0,0,28,34,0]]},{"label":"Apple Blasters","k":"apple","prev":[-421,32,64],"fresh":[-427.67,42.81,17.09,64],"pads":[["Ground",0,-2,72,25,0],["Ground",0,-16,70,17,0]]},{"label":"Paintball Range","k":"gallery","prev":[-384,112,65],"fresh":[-383.24,113.64,17.09,65],"pads":[["Ground",0,-2,50,25,0]]},{"label":"Battle Zone","k":"rangefront","prev":[-348,183,64],"fresh":[-330.53,163.1,17.09,49],"pads":[["Ground",0,-4,28,24,0]]},{"label":"Paintball Range","k":"range","prev":[-428,132,65],"fresh":[-427.23,133.64,17.09,65],"pads":[["Ground",0,1,65,52,0]]},{"label":"Battle Zone","k":"battle","prev":[-411,221,3],"fresh":[-381.55,216.11,17.09,-12],"pads":[["Ground",0,0,98,60,0]]},{"label":"Farm Tour Wagon Drop Off","k":"ride","prev":[-389,-16,62],"pads":[["Ground",0,0,16,33,0]]},{"label":"Farm Tour Wagon Drop Off","k":"rideSign","prev":[-366,7,64],"pads":[]},{"label":"Highland pastures","k":"pastures","prev":[-389,346,0],"fresh":[-368.13,339.43,17.09,0],"pads":[["Ground",-14,-75,115.5,10,0],["Ground",65.5,-52,72.7086,10,43.1913],["Ground",90,11.5,86.5,10,90],["Ground",72,49,17,23,0]]},{"label":"Highland pastures","k":"byre","prev":[-443,301,180],"fresh":[-422.13,294.43,17.09,-180],"pads":[["Ground",0,-4,31,24,0]]},{"label":"Highland pastures","k":"byre","prev":[-381,300,180],"fresh":[-360.13,293.43,17.09,-180],"pads":[["Ground",0,-4,31,24,0]]},{"label":"Highland pastures","k":"byre","prev":[-328,373,90],"fresh":[-307.13,366.43,17.09,90],"pads":[["Ground",0,-4,31,24,0]]},{"label":"Highland pastures","k":"highland0","prev":[-455,327,24],"fresh":[-434.13,320.43,17.09,24],"pads":[]},{"label":"Highland pastures","k":"highland1","prev":[-423,348,-52],"fresh":[-402.13,341.43,17.09,-52],"pads":[]},{"label":"Highland pastures","k":"highland0","prev":[-431,369,167],"fresh":[-410.13,362.43,17.09,167],"pads":[]},{"label":"Highland pastures","k":"highland1","prev":[-373,358,115],"fresh":[-352.13,351.43,17.09,115],"pads":[]},{"label":"Highland pastures","k":"highland0","prev":[-369,346,80],"fresh":[-348.13,339.43,17.09,80],"pads":[]},{"label":"Highland pastures","k":"highland1","prev":[-353,324,31],"fresh":[-332.13,317.43,17.09,31],"pads":[]},{"label":"Highland pastures","k":"highland0","prev":[-318,338,87],"fresh":[-297.13,331.43,17.09,87],"pads":[]},{"label":"Highland pastures","k":"highland1","prev":[-319,358,43],"fresh":[-298.13,351.43,17.09,43],"pads":[]},{"label":"Highland pastures","k":"water","prev":[-411,323,0],"fresh":[-390.13,316.43,17.09,0],"pads":[["Ground",0,0,10,10,0]]},{"label":"Highland pastures","k":"water","prev":[-333,365,0],"fresh":[-312.13,358.43,17.09,0],"pads":[["Ground",0,0,10,10,0]]},{"label":"Highland pastures","k":"water","prev":[-381,370,0],"fresh":[-360.13,363.43,17.09,0],"pads":[["Ground",0,0,10,10,0]]},{"label":"Twisted Tail Rope Maker","k":"ropeWorks","prev":[-273,308,37],"fresh":[-234.91,314.09,17.09,37],"pads":[["Ground",0,0,24,19,0]]},{"label":"Lil' Farmers Playland","k":"lawn","prev":[213,555,-9],"fresh":[211.3,544.29,23.5,-9],"pads":[["Ground",0,0,125,62,0],["Ground",0,-42,14,26,0]]},{"label":"Lil' Farmers Playland","k":"combine","prev":[205.8316,567.2725,-24],"fresh":[204.13,556.57,23.5,-24],"pads":[]},{"label":"Lil' Farmers Playland","k":"truckSlide","prev":[233.3304,561.9046,43],"fresh":[231.63,551.2,23.5,43],"pads":[]},{"label":"Lil' Farmers Playland","k":"cornShed","prev":[171.4189,573.7354,-9],"fresh":[169.72,563.03,23.5,-9],"pads":[]},{"label":"Lil' Farmers Playland","k":"ducks","prev":[165.6891,550.3437,81],"fresh":[163.99,539.64,23.5,81],"pads":[]},{"label":"Lil' Farmers Playland","k":"swings","prev":[259.0594,551.7548,81],"fresh":[257.36,541.05,23.5,81],"pads":[["Sand",0,0,46,29,0]]},{"label":"Spin Chairs","k":"spun","prev":[125,410,0],"pads":[["Ground",0,0,8,8,0]]},{"label":"Spin Chairs","k":"spun","prev":[116.7082,419.5106,0],"pads":[["Ground",0,0,8,8,0]]},{"label":"Spin Chairs","k":"spun","prev":[103.2918,415.8779,0],"pads":[["Ground",0,0,8,8,0]]},{"label":"Spin Chairs","k":"spun","prev":[103.2918,404.1221,0],"pads":[["Ground",0,0,8,8,0]]},{"label":"Spin Chairs","k":"spun","prev":[116.7082,400.4894,0],"pads":[["Ground",0,0,8,8,0]]},{"label":"Corn Hole","k":"toss0","prev":[159.8252,402.0649,-102],"pads":[["Ground",0,0,6,9,0]]},{"label":"Corn Hole","k":"toss0","prev":[161.9043,411.8464,-102],"pads":[["Ground",0,0,6,9,0]]},{"label":"Corn Hole","k":"toss0","prev":[163.9834,421.6278,-102],"pads":[["Ground",0,0,6,9,0]]},{"label":"Corn Hole","k":"toss1","prev":[196.0166,394.3722,78],"pads":[["Ground",0,0,6,9,0]]},{"label":"Corn Hole","k":"toss1","prev":[198.0957,404.1536,78],"pads":[["Ground",0,0,6,9,0]]},{"label":"Corn Hole","k":"toss1","prev":[200.1748,413.9351,78],"pads":[["Ground",0,0,6,9,0]]},{"label":"Barnyard Entrance","k":"gateFarm","prev":[-357,63,64],"pads":[]},{"label":"Sunflower Stage","k":"stage","prev":[95,558,-4],"fresh":[93.6,536.61,18.45,-9],"pads":[["Ground",0,0,44,31,0]]},{"label":"Grilled Cheese Wagon","k":"foodCart","prev":[17,552,-84],"fresh":[37.45,537.94,16.24,-84],"pads":[["Ground",2,0,16,21,0]]},{"label":"Stage picnic area","k":"tables","prev":[105,455,-4],"pads":[["Ground",-19,-7,17,8,0],["Ground",-19,7,17,8,0],["Ground",0,-7,17,8,0],["Ground",0,7,17,8,0],["Ground",19,-7,17,8,0],["Ground",19,7,17,8,0]]}]]==]
)

local mats = Enum.Material
local t = workspace.Terrain
local tiles = {}
local function add(f, w, d, kind, mat, r, tag)
	r = r or 0
	local hx = math.abs(f.XVector.X) * w + math.abs(f.ZVector.X) * d + r
	local hz = math.abs(f.XVector.Z) * w + math.abs(f.ZVector.Z) * d + r
	for i = math.floor((f.X - hx) / 64), math.floor((f.X + hx) / 64) do
		for j = math.floor((f.Z - hz) / 64), math.floor((f.Z + hz) / 64) do
			local key = i .. ":" .. j
			if not tiles[key] then
				tiles[key] = { i, j, {} }
			end
			table.insert(tiles[key][3], { f, w, d, kind, mat, r, tag })
		end
	end
end
for _, j in jobs do
	local f = world(j.prev[1], j.prev[2], 0, j.prev[3])
	for _, p in j.pads do
		add(
			f * CFrame.new(p[2], 0, -p[3]) * CFrame.Angles(0, math.rad(p[6]), 0),
			p[4] / 2,
			p[5] / 2,
			"clear",
			mats[p[1]]
		)
	end
end
for _, j in jobs do
	if j.fresh then
		local f = world(table.unpack(j.fresh))
		for _, p in j.pads do
			local w, d, y = p[4] / 2, p[5] / 2, p[3]
			if j.k == "tractor" then
				w = 7.85
				d = 9.5
			end
			if j.k == "lawn" and y == -42 then
				y = -43
				d = 14
			end
			add(f * CFrame.new(p[2], 0, -y) * CFrame.Angles(0, math.rad(p[6]), 0), w, d, "new", mats[p[1]])
		end
		if j.k == "stage" then
			add(f * CFrame.new(0, 0, 18), 6, 5, "new", mats.Ground)
			add(f, 21, 14.5, "grade", false, 10, j.k)
		elseif j.k == "museum" then
			add(f, 38, 11, "grade", false, 8, j.k)
		elseif j.k == "lawn" then
			add(f * CFrame.new(0, 0, 30), 64, 4.5, "grade", false, 16, j.k)
		elseif j.label == "Tandem Swings" then
			add(f, 21, 9, "grade", false, 10, j.k)
		elseif j.k == "foodCart" then
			add(f, 6, 9, "grade", false, 8, j.k)
		end
	end
end
local changed = {}
local stats = { grades = {}, paint = {}, tiles = 0 }
local function soft(m)
	return m == mats.Grass or m == mats.LeafyGrass or m == mats.Sand or m == mats.Ground
end
for key, tile in tiles do
	local i, j, ops = table.unpack(tile)
	local a = V(i * 64, 0, j * 64)
	local region = Region3.new(a, a + V(64, 64, 64))
	local m, o = t:ReadVoxels(region, 4)
	local dirty = false
	for u = 1, 16 do
		for v = 1, 16 do
			local top = 16
			while top > 0 and o[u][top][v] == 0 do
				top -= 1
			end
			if top < 2 or top >= 16 or not soft(m[u][top][v]) then
				continue
			end
			local orig = m[u][top][v]
			local dest = orig
			local old = top - 1 + o[u][top][v]
			local finish = old
			local p = a + V(u * 4 - 2, 0, v * 4 - 2)
			for _, op in ops do
				local f, w, d, kind, mat, r, tag = table.unpack(op)
				local pt = f:PointToObjectSpace(p)
				local dx, dz = math.max(0, math.abs(pt.X) - w), math.max(0, math.abs(pt.Z) - d)
				if kind == "grade" then
					local b = math.sqrt(dx * dx + dz * dz) / r
					if b < 1 then
						finish = old + ((f.Y - 2) * 0.25 - old) * (1 - b * b * (3 - 2 * b))
						local st = stats.grades[tag] or { cut = 0, fill = 0 }
						st.cut = math.max(st.cut, (old - finish) * 4)
						st.fill = math.max(st.fill, (finish - old) * 4)
						stats.grades[tag] = st
					end
				elseif dx + dz == 0 then
					if kind == "new" then
						dest = mat
					elseif orig == mat then
						dest = mats.Grass
					end
				end
			end
			if math.abs(finish - old) < 0.001 then
				finish = old
			end
			if orig == dest and finish == old then
				continue
			end
			assert(math.abs(finish - old) < 1.1 and finish > 1)
			local action = orig.Name .. " to " .. dest.Name
			stats.paint[action] = (stats.paint[action] or 0) + 1
			for h = math.max(1, math.min(top, math.ceil(finish)) - 1), math.max(top, math.ceil(finish)) do
				if soft(m[u][h][v]) or m[u][h][v] == mats.Air then
					if finish ~= old and h >= math.min(top, math.ceil(finish)) then
						o[u][h][v] = math.clamp(finish - h + 1, 0, 1)
					end
					if o[u][h][v] > 0 then
						m[u][h][v] = dest
					else
						m[u][h][v] = mats.Air
					end
				end
			end
			dirty = true
		end
	end
	if dirty then
		table.insert(changed, { key, a, region, m, o })
	end
end
stats.tiles = #changed
if commit and #changed > 0 then
	local backup = Instance.new("Folder")
	backup.Name = "Cherry Crest | Ground before west moves " .. os.time()
	for _, row in changed do
		local a = row[2] / 4
		local saved =
			t:CopyRegion(Region3int16.new(Vector3int16.new(a.X, 0, a.Z), Vector3int16.new(a.X + 15, 15, a.Z + 15)))
		saved.Name = row[1]
		saved:SetAttribute("CellOrigin", a)
		saved.Parent = backup
	end
	backup.Parent = game:GetService("ServerStorage")
	stats.backup = backup.Name
	for _, row in changed do
		t:WriteVoxels(row[3], 4, row[4], row[5])
	end
	game:GetService("ChangeHistoryService"):SetWaypoint("Cherry Crest | Match west grounds to moved attractions")
end
return game.HttpService:JSONEncode(stats)
