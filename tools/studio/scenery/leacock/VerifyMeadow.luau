local g = workspace["Outer Meadow Hills"]
local r = workspace["North Meadow Hills"]
local function points(v)
	local m = game.AssetService:CreateEditableMeshAsync(v.MeshContent, { FixedSize = true })
	local vs = {}
	for _, i in m:GetVertices() do
		local p = v.CFrame * (m:GetPosition(i) * v.Size / v.MeshSize)
		local k = math.round(p.X) .. "/" .. math.round(p.Z)
		if not vs[k] or p.Y > vs[k].Y then
			vs[k] = p
		end
	end
	m:Destroy()
	return vs
end
local a = points(g.MeadowLink)
local mx, n = 0, 0
for _, v in { g.Hill28, g.Hill29, r.Hill00, r.Hill01 } do
	for k, p in points(v) do
		if a[k] then
			n += 1
			mx = math.max(mx, (a[k] - p).Magnitude)
		end
	end
end
return { n, mx }
