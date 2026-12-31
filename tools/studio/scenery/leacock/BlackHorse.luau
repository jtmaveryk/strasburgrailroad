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
local lane = template().Parent
local md = workspace.Scenery["Leacock Shoe Store"]
assert(game.PlaceId == 5690559708 and not md:GetAttribute("Lowered"))
local function sat(x)
	return math.clamp(x, 0, 1)
end
local function shift(x, y)
	local width = sat((x + 268) / 240) * sat((1131 - x) / 687)
	local lead = 16 + 115 * sat((x - 26) / 76)
	return 10 * width * sat(1 - math.max(0, y - lead) / (224 - lead)) * sat(1 - math.max(0, -y - 16) / 189)
end
local changes = {}
local function move(o, cf, sz)
	changes[o] = { cf, sz }
end
local function tip(p, x, y, dz, k, l, sz)
	local angle = math.atan((k - l) / dz)
	local pivot = pt(x, y, p.Position.Y + 3.5)
	local rot = c.Rotation * CFrame.Angles(angle, 0, 0) * c.Rotation:Inverse()
	local function one(o)
		local cf = CFrame.new(pivot - Vector3.yAxis * (k + l) / 2) * rot * CFrame.new(-pivot) * o.CFrame
		move(o, cf, o.Size + sz)
	end
	for _, o in p.Parent:GetChildren() do
		if o:IsA("BasePart") then
			one(o)
		end
	end
end
for _, p in workspace["Man Made Objects"]:GetDescendants() do
	if not p:IsA("Part") or p.Size.Z < 28 or p.CFrame.UpVector.Y < 0.99 then
		continue
	end
	local q = c:PointToObjectSpace(p.Position)
	if
		p.Parent ~= lane
		and math.abs(q.X - 0.5) < 0.15
		and -q.Z > -205
		and -q.Z < 240
		and math.abs(p.Size.X - 32) < 0.1
		and #p.Parent:GetChildren() <= 5
	then
		local y = -q.Z
		local k, l = shift(0, y - 16), shift(0, y + 16)
		if y > 207 then
			k = shift(0, 208)
			l = 0
		end
		tip(p, 0.5, y, 32, k, l, Vector3.new(32 * (math.sqrt(1 + ((k - l) / 32) ^ 2) - 1) + 0.04, 0, 0))
	end
end
for _, p in lane:GetChildren() do
	if p:IsA("BasePart") then
		local q = c:PointToObjectSpace(p.Position)
		if q.X >= -25 and q.X < 465 and math.abs(q.Z) < 55 then
			move(p, p.CFrame - Vector3.yAxis * 10, p.Size)
		elseif math.abs(q.X - 787.36) < 0.3 and math.abs(q.Z) < 26 and p.Size.Z > 686 then
			local pivot = pt(787.36, -0.06, 15.12)
			local rot = c.Rotation * CFrame.Angles(0, 0, math.atan(10 / 687.25)) * c.Rotation:Inverse()
			move(
				p,
				CFrame.new(pivot - Vector3.yAxis * 5) * rot * CFrame.new(-pivot) * p.CFrame,
				p.Size + Vector3.new(0, 0, 0.09)
			)
		end
	end
end
local count = 0
for p, v in changes do
	count += 1
end
assert(count >= 85 and count < 120, tostring(count))
local t = workspace.Terrain
local region = Region3.new(Vector3.new(-17980, -44, 1664), Vector3.new(-16532, 84, 2280)):ExpandToGrid(4)
local mat, oc = t:ReadVoxels(region, 4)
local f = region.CFrame.Position - region.Size * 0.5
local touched = 0
for i = 1, oc.Size.X do
	for k = 1, oc.Size.Z do
		local q = c:PointToObjectSpace(f + Vector3.new(4 * i - 2, 0, 4 * k - 2))
		local x, y = q.X, -q.Z
		local amount = shift(x, y)
		if amount < 0.006 then
			continue
		end
		local top = 0
		for j = oc.Size.Y, 1, -1 do
			if oc[i][j][k] > 0.001 then
				top = j
				break
			end
		end
		if top == 0 then
			continue
		end
		local orig = f.Y + 4 * (top - 1) + 4 * oc[i][top][k]
		local h = orig - amount
		local surface = mat[i][top][k]
		local function blend(dest, w)
			h += sat(w) * (dest - h)
		end
		if x > 11 and x < 105 and y > 10 and y < 176 then
			local shoulder = math.min(sat((x - 11) / 9), sat((105 - x) / 27), sat((y - 10) / 12), sat((176 - y) / 23))
			local road = 3.53 + (y - 16) * 0.064
			local slope = math.min(1, sat((x - 22) / 60))
			local lawn = 3.48 + 0.007 * (y - 18) + math.max(y - 68, 0) * 0.085
			if y > 146 then
				lawn = 11.15 + (y - 146) * 0.095
			end
			blend(road * (1 - slope) + lawn * slope - 2.3, shoulder)
		end
		if x > 23 and x < 460 and y > 141 and y < 205 then
			local s = sat((y - 145) / 60)
			local target = 9.45 + (orig - 9.45) * s
			blend(target, math.min(sat((y - 141) / 6), sat((205 - y) / 9), sat((x - 23) / 38), sat((460 - x) / 36)))
		end
		if x > 80 and x < 175 and y > 14 and y < 80 then
			blend(1.87, math.min(sat((x - 80) / 12), sat((175 - x) / 9), sat((y - 14) / 10), sat((80 - y) / 18)))
		end
		if x > 175 and x < 449 and y > 10 and y < 85 then
			h = math.min(h, 2.23)
		end
		if x > 15 and x < 1131 and math.abs(y) < 21 then
			h = math.min(h, (x < 335 and 3.16 + 0.028 * y or 15.1 - amount) - 2.5)
		end
		if math.abs(x) < 18 and y >= 16 then
			h = math.min(h, math.min(16.6, 3.58 + (y - 16) * 0.065) - 2.6)
		end
		for j = math.max(1, math.floor((math.min(h, orig) - f.Y) / 4) - 1), math.min(top + 5, oc.Size.Y) do
			local value = sat((h - f.Y) / 4 - j + 1)
			if value == 0 then
				mat[i][j][k] = Enum.Material.Air
			elseif j >= top or value < 1 then
				mat[i][j][k] = surface
			end
			oc[i][j][k] = value
		end
		touched += 1
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Before Black Horse grade")
	t:WriteVoxels(region, 4, mat, oc)
	for o, v in changes do
		o.Size = v[2]
		o.CFrame = v[1]
	end
	md:PivotTo(md:GetPivot() - Vector3.yAxis * 10)
	md:SetAttribute("Lowered", 10)
	game.ChangeHistoryService:SetWaypoint("Lower intersection and Leacock")
end
return { count, touched }
