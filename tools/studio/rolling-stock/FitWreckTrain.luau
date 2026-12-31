-- Studio Edit mode. Only for a fresh import of group model 70611763420546 named Workspace.WreckTrain.
-- Surveyed track coordinates for the Strasburg museum yard. Requires ServerStorage.StrasburgCoupler.
local log = print
assert(workspace.WreckTrain:FindFirstChild("CR45210_Node"), "Expected the original, unfitted crane import")
local x = Vector3.new(-0.824123561, 0, -0.566415787).Unit
local cf = CFrame.fromMatrix(Vector3.new(961.058014, 1.328665, -138.758087), x, Vector3.yAxis)
local m = workspace.WreckTrain
local spec = {
	{ "CR45210", 46.5, 13.72 },
	{ "CR31188", 53.25, 18.5 },
	{ "LNE14518", 36.6, 11.583 },
	{ "PRR33164", 34.5, 10.5 },
	{ "PRR477947", 38.5, 10.5 },
}
local curves = {
	{ 80.263, 0, 0 },
	{ 96.9735, 0.292, 0.03492 },
	{ 113.6635, 1.1675, 0.06993 },
	{ 130.313, 2.624, 0.10510 },
	{ 147.087, 4.536, 0.12278 },
	{ 163.8245, 6.7395, 0.14054 },
	{ 180.5215, 9.235, 0.15838 },
	{ 197.172, 12.0215, 0.17633 },
	{ 213.7715, 15.0985, 0.19438 },
}
curves[1][4] = curves[1][1]
for j = 2, #curves do
	local a, b = curves[j - 1], curves[j]
	b[4] = a[4] + math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
end
local function pos(u)
	local c = curves[1]
	for _, p in curves do
		if math.abs(p[4] - u) < math.abs(c[4] - u) then
			c = p
		end
	end
	local d = (u - c[4]) / math.sqrt(1 + c[3] ^ 2)
	return cf * Vector3.new(c[1] + d, 0, c[2] + d * c[3])
end
local function railframe(u, r)
	local a, b = pos(u - r), pos(u + r)
	return CFrame.fromMatrix((a + b) / 2, (a - b).Unit, Vector3.yAxis)
end
local S = 1.33
local u = -66.6
local F = {}
for i, k in spec do
	local l, r = k[2] * S / 2, k[3] * S
	local t = u + l
	local b = (i == 1 and 4.57 or 2.75) * S
	local A, B = railframe(t - r, b), railframe(t + r, b)
	local o = CFrame.fromMatrix((A.Position + B.Position) / 2, (A.Position - B.Position).Unit, Vector3.yAxis)
	F[i] = { o, A, B, l }
	u += 2 * l + 0.087
end

local centers = {
	CR45210 = Vector3.new(-8.25467, 8.27854, -0.00673),
	CR45210_A = Vector3.new(0, 1.46457, 0),
	CR45210_B = Vector3.new(0, 1.46457, 0),
	CR31188 = Vector3.new(-0.00053, 5.81229, 0),
	CR31188_A = Vector3.new(0, 1.46457, 0),
	CR31188_B = Vector3.new(0, 1.46457, 0),
	LNE14518 = Vector3.new(-0.13448, 6.05229, 0),
	LNE14518_A = Vector3.new(0, 1.46457, 0),
	LNE14518_B = Vector3.new(0, 1.46457, 0),
	PRR33164 = Vector3.new(-0.13448, 5.94879, 0),
	PRR33164_A = Vector3.new(0, 1.46457, 0),
	PRR33164_B = Vector3.new(0, 1.46457, 0),
	PRR477947 = Vector3.new(-0.00053, 7.96734, 0),
	PRR477947_A = Vector3.new(0, 1.46457, 0),
	PRR477947_B = Vector3.new(0, 1.46457, 0),
}
local tpl = game.ServerStorage.StrasburgCoupler
assert(not m:FindFirstChild("Coupler", true))
for key, v in centers do
	assert(m:FindFirstChild(key, true))
end
m:PivotTo(cf)
m:ScaleTo(S / 0.3048)
for i, k in spec do
	local car = Instance.new("Model")
	car.Name = k[1]
	car.Parent = m
	for j, suffix in { "", "_A", "_B" } do
		local name = k[1] .. suffix
		local node = m[name .. "_Node"]
		local p = node[name]
		p.Anchored = true
		local sa = p:FindFirstChildWhichIsA("SurfaceAppearance")
		if sa then
			sa.Color = if j == 1 and i == 4
				then Color3.fromRGB(194, 186, 178)
				elseif j == 1 and i == 5 then Color3.fromRGB(220, 207, 201)
				elseif j == 1 then Color3.fromRGB(240, 236, 223)
				else Color3.fromRGB(197, 194, 187)
		end
		p.CFrame = F[i][j] * CFrame.new(centers[name] * S)
		node.WorldPivot = p.CFrame
		node.Parent = car
	end
	car.WorldPivot = F[i][1]
end
for i, k in spec do
	local frame = F[i][1]
	for _, sign in { -1, 1 } do
		local out = frame.RightVector * sign
		local tip = frame.Position + out * F[i][4]
		local other = F[i - sign]
		if other then
			local b = other[1]
			local end2 = b.Position - b.RightVector * sign * other[4]
			out = (out + b.RightVector * sign).Unit
			log(i, sign, "gap", (tip - end2).Magnitude)
			tip = (tip + end2) * 0.5 + out * 0.215
		end
		local p = tpl:Clone()
		p.Name = "Coupler"
		p.Anchored = true
		p.CFrame = CFrame.fromMatrix(tip + Vector3.yAxis * 2.712 - out * p.Size.X / 2, out, Vector3.yAxis)
		p.Parent = m[k[1]]
	end
end
m.WorldPivot = cf * CFrame.new(73, 0, 0)
log(tostring(m:GetExtentsSize()))

local m = workspace.WreckTrain.CR45210
local f = m:GetPivot()
local S = 1.33
for _, s in { -1, 1 } do
	local p = Instance.new("Part")
	p.Name = "Boom nameplate"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = Color3.fromRGB(35, 38, 43)
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(10.15, 1.138, 0.132) * S
	p.CFrame = f * CFrame.new(-26.685 * S, 11.542 * S, s * 2.061 * S) * CFrame.Angles(0, 0, -math.atan(0.123))
	local g = Instance.new("SurfaceGui")
	g.Name = "Builder"
	g.Face = s == 1 and Enum.NormalId.Back or Enum.NormalId.Front
	g.LightInfluence = 1
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(748, 88)
	g.Parent = p
	local a = Instance.new("ImageLabel")
	a.BackgroundTransparency = 1
	a.Size = UDim2.fromScale(1, 1)
	a.Image = "rbxassetid://108536095512187"
	a.ImageRectOffset = Vector2.new(8, 205)
	a.ImageRectSize = Vector2.new(374, 44)
	a.Parent = g
	p.Parent = m
end

local function lineHopper(car, d, w, h, tint)
	assert(not car:FindFirstChild("Interior steel"))
	local function panel(x, y, z, l, b, h)
		local p = Instance.new("Part")
		p.Name = "Interior steel"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Material = Enum.Material.Metal
		p.Color = tint
		p.Size = Vector3.new(l, h, b) * 1.33
		p.CFrame = car:GetPivot() * CFrame.new(Vector3.new(x, z, y) * 1.33)
		p.Parent = car
	end
	for _, s in { -1, 1 } do
		panel(0, s * (w - 0.014), (6.56 + h) / 2, 2 * d + 0.08, 0.086, h - 6.56)
		panel(s * (d - 0.016), 0, h - 1.51, 0.086, w * 2 + 0.032, 3.02)
	end
end
lineHopper(workspace.WreckTrain.LNE14518, 16.565, 4.622, 11.174, Color3.fromRGB(39, 37, 36))
lineHopper(workspace.WreckTrain.PRR33164, 15.516, 4.48, 10.967, Color3.fromRGB(75, 45, 38))

game:GetService("ChangeHistoryService"):SetWaypoint("Fit five-car wreck train to curved museum track")
