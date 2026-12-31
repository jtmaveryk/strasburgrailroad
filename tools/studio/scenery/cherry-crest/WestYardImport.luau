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
local palette = {
	oak = "93673f",
	wood = "724729",
	bark = "513222",
	cedar = "905838",
	walnut = "5b3923",
	honey = "b58049",
	trim = "c1ac87",
	straw = "b78944",
	hay = "c29347",
	rope = "544233",
	fresh = "9a7146",
	pine = "847658",
	post = "645036",
	tin = "9ba2a2",
	seam = "727d81",
	iron = "35393c",
	steel = "778186",
	red = "952e27",
	scarlet = "b83929",
	rust = "79392a",
	navy = "244664",
	sky = "448398",
	green = "326048",
	olive = "566137",
	blue = "285590",
	yellow = "d7a539",
	orange = "ce702a",
	cream = "cdc4a9",
	glass = "1e2c32",
	black = "1b1c1c",
	coal = "252421",
	rubber = "252325",
	stone = "82796c",
	earth = "6d5034",
	sand = "b19873",
	grass = "425931",
	leaves = "40522b",
	sage = "546635",
	bottle = "29412e",
	white = "c5c4b9",
	pink = "b77061",
	aqua = "528c80",
	net = "202323",
}
local function mat(k)
	if table.find({ "oak", "wood", "walnut", "bark", "cedar", "honey", "fresh", "pine", "post", "trim" }, k) then
		return Enum.Material.Wood
	end
	if k == "straw" or k == "hay" then
		return Enum.Material.Grass
	end
	if k == "stone" then
		return Enum.Material.Concrete
	end
	if k == "net" or k == "rope" or k == "leaves" or k == "sage" or k == "grass" or k == "bottle" then
		return Enum.Material.Fabric
	end
	if k == "steel" or k == "iron" or k == "seam" then
		return Enum.Material.Metal
	end
	if k == "sand" or k == "earth" then
		return Enum.Material.Sand
	end
	return Enum.Material.SmoothPlastic
end
local pkg = game.HttpService:JSONDecode(DATA)
local parent = workspace.Scenery
local created = {}
local groundOps = {}
local count = 0
local assets = game:GetService("AssetService")
local prefabs = {}
local function install(model, key, pivot)
	for _, entry in pkg.meshes[key] do
		local label, hash, num, id = table.unpack(entry)
		if not prefabs[hash] then
			local made = assets:CreateMeshPartAsync(
				Content.fromUri("rbxassetid://" .. id),
				{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
			)
			made.Name = label
			made.Anchored = true
			made.CanCollide = false
			made.CanTouch = false
			made:SetAttribute("BlenderSource", "CherryCrestWest.blend")
			made:SetAttribute("Triangles", num)
			made.Material = Enum.Material.SmoothPlastic
			made.Color = Color3.fromRGB(128, 126, 122)
			made.DoubleSided = true
			prefabs[hash] = made
		end
		local obj = prefabs[hash]:Clone()
		obj.CFrame = pivot
		obj.Parent = model
		count += 1
	end
end
local function addGroup(label)
	local m = Instance.new("Model")
	m.Name = "Cherry Crest | " .. label
	m:SetAttribute("WestBarnyardSet", pkg.id)
	return m
end
local function standard(model, desc, cf0)
	local typ, k, x, y, z, w, d, h, a, u, r, label = table.unpack(desc)
	local function abs(X, Y)
		local v = loc(cf0 * V(X, 0, -Y))
		return v.Z, v.X
	end
	if typ == "P" then
		local f = cf0 * CFrame.new(x, 0, -y) * CFrame.Angles(0, math.rad(d), 0)
		table.insert(groundOps, { f, z * 0.5, w * 0.5, k })
		return
	end
	if typ == "F" then
		local x1, y1 = abs(x, y)
		local x2, y2 = abs(z, w)
		local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		local n = math.max(1, math.round(len / (sourceFence.Size.X / 1.044)))
		local function at(i)
			local X = x1 + (x2 - x1) * i / n
			local Y = y1 + (y2 - y1) * i / n
			return site(X, Y, height(X, Y) + 1.445)
		end
		local A = at(0)
		for i = 1, n do
			local b = at(i)
			local dir = (b - A).Unit
			local p = sourceFence:Clone()
			p.Name = "Split rail"
			p:SetAttribute("FarmTemplate", sourceFence.Name)
			p.Size = V((A - b).Magnitude * 1.044, sourceFence.Size.Y, sourceFence.Size.Z)
			p.CFrame = CFrame.fromMatrix((b + A) * 0.5, dir, dir:Cross(Vector3.yAxis):Cross(dir).Unit)
			p.Parent = model
			A = b
		end
		return
	end
	if typ == "T" then
		local X, Y = abs(x, y)
		local p = sourceSeat:Clone()
		p.Name = "Blue picnic bench"
		p.CFrame = world(X, Y, height(X, Y) + 1.31, z)
		p.Parent = model
		return
	end
	local p = Instance.new(typ == "W" and "WedgePart" or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = k
	p.Material = mat(k)
	p.Color = Color3.fromHex(palette[k] or k)
	if typ == "L" then
		local start = V(x, z, -y)
		local finish = V(w, h, -d)
		local dir = (finish - start).Unit
		local up = if math.abs(dir.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis
		p.Size = V((finish - start).Magnitude + 0.012, a, if u == 0 then a else u)
		p.CFrame = cf0 * CFrame.fromMatrix((start + finish) * 0.5, dir, dir:Cross(up):Cross(dir).Unit)
		if u == 0 then
			p.Shape = Enum.PartType.Cylinder
		end
	else
		p.Size = V(w, h, d)
		p.CFrame = cf0
			* CFrame.new(x, z, -y)
			* CFrame.Angles(0, math.rad(a), 0)
			* CFrame.Angles(0, 0, -math.rad(u))
			* CFrame.Angles(math.rad(r), 0, 0)
		if typ == "C" then
			p.Shape = Enum.PartType.Cylinder
			p.Size = V(w, d, h)
		end
		if typ == "O" then
			p.Shape = Enum.PartType.Ball
		end
		if typ == "S" then
			p.Name = label
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Farm lettering"
			gui.Face = Enum.NormalId.Back
			gui.CanvasSize = Vector2.new(math.round(w * 68), math.round(h * 68))
			gui.LightInfluence = 0.82
			gui.MaxDistance = 260
			gui.Parent = p
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(0.97, 0.88)
			l.Position = UDim2.fromScale(0.015, 0.06)
			l.BorderSizePixel = 0
			l.BackgroundTransparency = 1
			l.Text = label
			l.TextScaled = true
			l.TextColor3 = Color3.fromRGB(232, 221, 190)
			l.TextStrokeColor3 = Color3.fromRGB(34, 25, 17)
			l.TextStrokeTransparency = 0.48
			l.Font = Enum.Font.FredokaOne
			l.Parent = gui
			local border = Instance.new("UIStroke")
			border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			border.Thickness = 3
			border.Color = Color3.fromRGB(206, 187, 149)
			border.Parent = l
		end
	end
	if k == "net" then
		p.Transparency = 0.71
		p.CastShadow = false
	end
	if
		k == "net"
		or k == "leaves"
		or k == "sage"
		or p.Size.Magnitude < 1.75
		or math.min(p.Size.X, p.Size.Y, p.Size.Z) < 0.14
	then
		p.CanCollide = false
		p.CanTouch = false
	end
	if typ == "H" then
		p.Name = "Walk surface"
		p.Transparency = 1
		p.CastShadow = false
		p.CanCollide = true
	end
	p.Parent = model
	count += 1
end
for _, item in pkg.sites do
	local label, key, x, y, a, dz = table.unpack(item)
	local m = created[label] or addGroup(label)
	created[label] = m
	local pivot = world(x, y, height(x, y) + dz, a)
	install(m, key, pivot)
	for _, d in pkg.parts[key] do
		standard(m, d, pivot)
	end
end
for _, p in prefabs do
	p:Destroy()
end
local t = workspace.Terrain
local changed = 0
local tiles = {}
for _, op in groundOps do
	local f, w, d, k = table.unpack(op)
	local hx = math.abs(f.XVector.X) * w + math.abs(f.ZVector.X) * d
	local hz = math.abs(f.XVector.Z) * w + math.abs(f.ZVector.Z) * d
	for i = math.floor((f.X - hx) / 64), math.floor((f.X + hx) / 64) do
		for j = math.floor((f.Z - hz) / 64), math.floor((f.Z + hz) / 64) do
			local key = i .. ":" .. j
			if not tiles[key] then
				tiles[key] = { i, j, {} }
			end
			table.insert(tiles[key][3], op)
		end
	end
end
for _, tile in tiles do
	local i, j, ops = table.unpack(tile)
	local a = V(i * 64, 0, j * 64)
	local region = Region3.new(a, a + V(64, 64, 64))
	local mats, oc = t:ReadVoxels(region, 4)
	local dirty = false
	for u = 1, 16 do
		for v = 1, 16 do
			local p = a + V(u * 4 - 2, 0, v * 4 - 2)
			local new = nil
			for _, op in ops do
				local pt = op[1]:PointToObjectSpace(p)
				if math.abs(pt.X) <= op[2] and math.abs(pt.Z) <= op[3] then
					new = Enum.Material[op[4]]
				end
			end
			if new then
				local top = nil
				for h = 16, 2, -1 do
					if oc[u][h][v] > 0 then
						top = top or h
						if h < top - 1 then
							break
						end
						local old = mats[u][h][v]
						if
							old == Enum.Material.Grass
							or old == Enum.Material.LeafyGrass
							or old == Enum.Material.Ground
							or old == Enum.Material.Sand
						then
							if old ~= new then
								mats[u][h][v] = new
								dirty = true
								changed += 1
							end
						end
					end
				end
			end
		end
	end
	if dirty then
		t:WriteVoxels(region, 4, mats, oc)
	end
end
local n = 0
for label, m in created do
	for _, old in parent:GetChildren() do
		if old.Name == m.Name and old:GetAttribute("WestBarnyardSet") == pkg.id then
			old:Destroy()
		end
	end
	m.Parent = parent
	n += 1
end
game:GetService("ChangeHistoryService"):SetWaypoint("Cherry Crest west | " .. tostring(pkg.id))
return { groups = n, parts = count, pads = changed }
