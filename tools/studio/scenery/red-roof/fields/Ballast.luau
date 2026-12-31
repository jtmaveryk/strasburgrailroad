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
local root = workspace.Track["Eshelman Run Curve"]
local sections = {}
for _, m in root:GetChildren() do
	local pair = {}
	for _, r in m:GetChildren() do
		if r.Name == "MeshRail" then
			table.insert(pair, r)
		end
	end
	assert(#pair == 2 and not m:FindFirstChild("Ties"))
	local a, b = unpack(pair)
	assert(a.MeshId == "rbxassetid://622973432" and b.MeshId == a.MeshId)
	local middle = (a.Position + b.Position) * 0.5
	local forward = (a.CFrame.LookVector + b.CFrame.LookVector).Unit
	local x, y = site(middle)
	assert(x > -493 and x < 143 and y > 900 and y < 1910)
	local half = (a.Size.Z + b.Size.Z) * 0.25
	if select(2, site(middle + forward)) > y then
		forward = -forward
	end
	table.insert(
		sections,
		{ parent = m, y = y, p = middle, f = forward, l = middle + forward * half, r = middle - forward * half }
	)
end
table.sort(sections, function(a, b)
	return a.y < b.y
end)
assert(#sections == 71)
local source, prev, nextBed
for _, p in workspace.Track:GetChildren() do
	if p.Name == "Track" then
		for _, t in p:GetChildren() do
			if
				t.Name == "Ties"
				and t:IsA("MeshPart")
				and t.MeshId == "rbxassetid://869752370"
				and t.Material == Enum.Material.Salt
			then
				local x, y, z = site(t.Position)
				if math.abs(x + 533.98) < 0.1 and math.abs(y - 877.12) < 0.1 then
					source = t
				end
				if math.abs(x + 501.36) < 0.1 and math.abs(y - 897.28) < 0.1 then
					prev = t
				end
				if math.abs(x - 191.74) < 0.1 and math.abs(y - 2303.98) < 0.1 and z > 7 then
					nextBed = t
				end
			end
		end
	end
end
assert(source and prev and nextBed and source.Size.X == 20 and source.Size.Y == 1)
local start = prev.Position - prev.CFrame.LookVector * prev.Size.Z * 0.5
local stop = nextBed.Position + nextBed.CFrame.LookVector * nextBed.Size.Z * 0.5

local temp = {}
local maxDeviation = 0
local down = Vector3.yAxis * 1.33
for i, e in sections do
	local a = if i == 1 then e.l - down else (sections[i - 1].r + e.l) * 0.5 - down
	local b = if i == #sections then e.r - down else (e.r + sections[i + 1].l) * 0.5 - down
	if i == 1 then
		a += e.f * e.f:Dot(start - a)
	end
	if i == #sections then
		b += e.f * e.f:Dot(stop - b)
	end
	assert((a - b).Magnitude < 18 and (a - b).Magnitude > 5)
	local v = source:Clone()
	v.Size = Vector3.new(20, 1, (b - a).Magnitude + 0.208)
	v.CFrame = CFrame.lookAt((a + b) / 2, a)
	v.Anchored = true
	assert(not v.CanCollide and v.Material == Enum.Material.Salt)
	local rel = v.CFrame:PointToObjectSpace(e.p)
	maxDeviation = math.max(maxDeviation, math.abs(rel.X))
	assert(math.abs(rel.X) < 0.11 and math.abs(rel.Y - 1.33) < 0.02)
	temp[i] = v
end
for i, v in temp do
	if commit then
		v.Parent = sections[i].parent
	else
		v:Destroy()
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Eshelman Run Curve | restore matching ballast under the timber ties")
end
return game.HttpService:JSONEncode({ committed = commit, restored = #temp, offset = maxDeviation })
