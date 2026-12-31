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
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Include
p.FilterDescendantsInstances = { workspace.Terrain }
local function H(x, y)
	local a = workspace:Raycast(pt(x, y, 120), Vector3.yAxis * -270, p)
	return a and a.Position.Y or -300
end
local r = RaycastParams.new()
r.FilterType = Enum.RaycastFilterType.Include
r.FilterDescendantsInstances = { workspace["Man Made Objects"] }
local function top(x, y)
	local a = workspace:Raycast(pt(x, y, 100), Vector3.yAxis * -160, r)
	return a and a.Position.Y or -100
end
local t = {}
for y = -210, 230, 20 do
	local a = { y }
	for _, v in { top(0.5, y), H(0, y), H(-15, y), H(16, y), H(50, y) } do
		table.insert(a, math.round(v * 10) / 10)
	end
	table.insert(t, a)
end
local stats = {}
for _, a in { { 0, -220, 0, 1, 460, 12 }, { 17, 0, 1, 0, 1111, 14 } } do
	local missed, bad, step = 0, 0, 0
	local prev = 0
	for i = 0, a[5] do
		local x, y = a[1] + i * a[3], a[2] + i * a[4]
		local v = top(x, y)
		if i > 0 then
			step = math.max(step, math.abs(v - prev))
		end
		prev = v
		if v < -55 then
			missed += 1
		end
		for j = -1, 1 do
			local u, w = x + a[4] * j * a[6], y + a[3] * j * a[6]
			if H(u, w) > top(u, w) then
				bad += 1
			end
		end
	end
	table.insert(stats, { missed, bad, step })
end
return game.HttpService:JSONEncode({ stats, t })
