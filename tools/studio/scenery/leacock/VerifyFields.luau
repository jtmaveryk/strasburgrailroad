local ground = workspace.Terrain
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { ground }
local function h(x, z)
	return workspace:Raycast(Vector3.new(x, 180, z), Vector3.yAxis * -440, rp)
end
local t = {}
local f = workspace["West Crossing Fields"]
for _, v in { f["Black Horse Corn"].Canopy, f["Grove Harvest"]["Grove West Straw"].Canopy } do
	local m = game.AssetService:CreateEditableMeshAsync(v.MeshContent, { FixedSize = true })
	local pts = {}
	for _, i in m:GetVertices() do
		local p = v.CFrame * (m:GetPosition(i) * v.Size / v.MeshSize)
		local k = math.round(p.X * 10) .. "/" .. math.round(p.Z * 10)
		if not pts[k] or pts[k].Y < p.Y then
			pts[k] = p
		end
	end
	m:Destroy()
	local cnt, clipped, empty, low, high = 0, 0, 0, 1e4, -1e4
	for _, p in pts do
		local hit = h(p.X, p.Z)
		if hit then
			local dh = p.Y - hit.Position.Y
			cnt += 1
			if dh < 0.01 then
				clipped += 1
			end
			low = math.min(low, dh)
			high = math.max(high, dh)
		else
			empty += 1
		end
	end
	table.insert(t, { v.Parent.Name, cnt, clipped, empty, low, high })
end
return game.HttpService:JSONEncode(t)
