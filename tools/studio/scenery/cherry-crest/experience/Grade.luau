assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game:GetService("RunService"):IsRunning())
local sc = workspace.Scenery
local an = sc["Cherry Crest | Farm Tour Wagon Ride"]
local V = Vector3.new
local cf = CFrame.new
local A = CFrame.Angles
assert(
	(an.TourFrame.Position - V(-13777.936, 20.979, 1916.020)).Magnitude < 0.03
		and math.abs(an.TourFrame.Orientation.Y + 47.524) < 0.12,
	"Check wagon anchor"
)
local name = "Cherry Crest | Farm Experience Center"
local T = workspace.Terrain
local hist = game:GetService("ChangeHistoryService")
local function pos(x, y, h)
	return V(-13778 + x, h or 0, 1916 - y)
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { T }
local function ground(x, y)
	local r = workspace:Raycast(pos(x, y, 75), V(0, -140, 0), rp)
	assert(r)
	return r.Position.Y
end
local function frame(x, y, z, d)
	return cf(pos(x, y, z)) * A(0, math.rad(d or 0), 0)
end
local reg = Region3.new(pos(-46, 320, 0), pos(130, 4, 20))
local m, o = T:ReadVoxels(reg, 4)
local function snapshot()
	local values = {}
	for i = 1, m.Size.X do
		for j = 1, m.Size.Y do
			for k = 1, m.Size.Z do
				local v = m[i][j][k]
				table.insert(values, string.format("%03x%02x", v.Value, math.round(o[i][j][k] * 255)))
			end
		end
	end
	local packed = {}
	local a = 1
	while a <= #values do
		local b = a + 1
		while values[a] == values[b] and b - a < 4095 do
			b += 1
		end
		table.insert(packed, string.format("%03x", b - a) .. values[a])
		a = b
	end
	return table.concat(packed)
end
assert(not sc:FindFirstChild(name))
assert(snapshot() == expected, "Terrain changed, inspect new site")
local E = Enum.Material
local changed = 0
local peak = 0
for i = 1, m.Size.X do
	for k = 1, m.Size.Z do
		local x = -48 + 4 * i
		local y = 322 - 4 * k
		local j = 5
		while j > 0 and o[i][j][k] == 0 do
			j -= 1
		end
		if j < 1 then
			continue
		end
		local mat = m[i][j][k]
		assert(
			mat == E.Grass
				or mat == E.Asphalt
				or mat == E.LeafyGrass
				or mat == E.Ground
				or mat == E.Mud
				or mat == E.Pavement,
			tostring(mat)
		)
		local h = 4 * (j - 1 + o[i][j][k])
		local orig = h
		local function pad(x0, x1, y0, y1, z, r)
			local d = math.max(0, x0 - x, x - x1, y0 - y, y - y1)
			local f = math.clamp(1 - d / r, 0, 1)
			h += (z - 2 - h) * f * f * (3 - 2 * f)
		end
		local old = mat
		if x >= -40 and x <= 30 and y >= 23 and y <= 309 and mat == E.Grass then
			mat = E.LeafyGrass
		end
		if x >= -36 and x <= 31 and y >= 79 and y <= 123 then
			mat = E.Ground
		end
		if x >= -17 and x <= 21 and y >= 120 and y <= 224 then
			mat = E.Ground
		end
		if x >= -37 and x <= 33 and y >= 215 and y <= 229 then
			mat = E.Ground
		end
		if x >= -14 and x <= -5 and y >= 225 and y <= 300 then
			mat = E.Ground
		end
		if x >= 22 and x <= 53 and y >= 222 and y <= 230 then
			mat = E.Ground
		end
		if x >= 29 and x <= 46 and y >= 75 and y <= 224 then
			mat = E.Ground
		end
		if x >= 46 and x <= 117 and y >= 135 and y <= 211 then
			mat = E.Asphalt
		end
		if x >= 32 and x <= 52 and y >= 240 and y <= 304 then
			mat = E.LeafyGrass
		end
		if x >= -30 and x <= -22 and y >= 25 and y <= 52 then
			pad(-31, -19, 27, 46, 11.4, 7)
		end
		pad(-37, -21, 54, 70, 10.85, 8)
		pad(-24, 25, 83, 119, 9.83, 10)
		pad(-32, 28, 129, 219, 8.34, 14)
		pad(49, 114, 136, 212, 5.18, 14)
		pad(-35, 17, 235, 302, 6.50, 10)
		pad(11, 48, 279, 309, 6.37, 9)
		peak = math.max(peak, math.abs(h - orig))
		if math.abs(h - orig) > 0.009 or old ~= mat then
			changed += 1
			for n = 1, 5 do
				if math.abs(h - orig) > 0.009 then
					local fill = math.clamp(h / 4 - (n - 1), 0, 1)
					if n > 1 or o[i][1][k] > 0 then
						o[i][n][k] = fill
						if fill == 0 then
							m[i][n][k] = E.Air
						elseif n >= math.ceil(h / 4) - 1 or m[i][n][k] == E.Air then
							m[i][n][k] = mat
						end
					end
				elseif n >= j - 1 and n <= j and o[i][n][k] > 0 then
					m[i][n][k] = mat
				end
			end
		end
	end
end
assert(peak < 4.0, tostring(peak))
if commit then
	hist:SetWaypoint("Before Farm Experience grading")
	T:WriteVoxels(reg, 4, m, o)
	hist:SetWaypoint("Discovery Barn and Farm Experience paths")
end
return changed .. " columns, peak " .. peak
