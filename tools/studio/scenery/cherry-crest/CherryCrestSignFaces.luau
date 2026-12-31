local sc = workspace.Scenery
local g = sc["Cherry Crest | Grandma's Kitchen"]["Grandma's Kitchen signs"]
local tr = sc["Cherry Crest | Tractor Pull"]["Raised lettering"]
local s = game:GetService("AssetService")

local C, V = CFrame.new, Vector3.new
local color = Color3.fromHex
local cream = "cbbd9f"
local red = "702220"
local gold = "c38c3d"
local result = {}
local function plate(p, name, x, y, z, w, h, d, paint, rot, aspect)
	local prev = p:FindFirstChild(name)
	if prev then
		assert(prev:GetAttribute("MillLetterpress"))
	end
	local a = Instance.new("Part")
	a.Name = name
	a.Anchored = true
	a.CanCollide = false
	a.CanTouch = false
	a.CanQuery = false
	a.CastShadow = false
	a.Size = V(w, h, d)
	a.CFrame = p.CFrame * C(x, y, z) * (rot or CFrame.identity) * C(0, 0, -d / 2)
	a.Material = Enum.Material.SmoothPlastic
	a.Color = color(paint or red)
	a.Transparency = paint and 0 or 1
	a:SetAttribute("MillLetterpress", true)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Painted face"
	gui.Active = false
	gui.Face = Enum.NormalId.Back
	gui.LightInfluence = 1
	gui.AlwaysOnTop = false
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	local px = math.min(204, math.floor(1550 / (aspect or w / h)))
	gui.CanvasSize = Vector2.new(math.floor(px * (aspect or w / h)), px)
	gui.MaxDistance = 1200
	gui.Parent = a
	if prev then
		prev:Destroy()
	end
	a.Parent = p
	table.insert(result, name)
	return gui
end
local function block(g, x, y, w, h, c, ang, r)
	local f = Instance.new("Frame")
	f.Name = "Inlay"
	f.BackgroundColor3 = color(c)
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = ang or 0
	f.Parent = g
	if r then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(r, 0)
		corner.Parent = f
	end
	return f
end
local function word(g, title, x, y, w, h, ink, fam, weight)
	local l = Instance.new("TextLabel")
	l.Name = title
	l.Text = title
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.fromScale(w, h)
	l.Position = UDim2.fromScale(x, y)
	l.BackgroundTransparency = 1
	l.FontFace = Font.fromName(fam or "Oswald", weight or Enum.FontWeight.Bold)
	l.TextScaled = true
	l.TextColor3 = color(ink or cream)
	l.TextStrokeColor3 = color("281914")
	l.TextStrokeTransparency = 0.72
	l.Parent = g
	return l
end
local function wheat(gui, x, sgn)
	block(gui, x, 0.5, 0.004, 0.6, gold, 0, 0.5)
	for i = 1, 4 do
		for side = -1, 1, 2 do
			block(gui, x + side * 0.012, 0.29 + i * 0.097, 0.011, 0.123, gold, side * 40, 0.5)
		end
	end
	block(gui, x, 0.235, 0.012, 0.141, gold, 0, 0.5)
end
local function border(ui, c)
	for _, k in { 0.026, 0.974 } do
		block(ui, 0.5, k, 0.987, 0.025, c)
	end
	for _, k in { 0.008, 0.992 } do
		block(ui, k, 0.5, 0.006, 0.955, c)
	end
end
for _, dir in { -1, 1 } do
	local ui = plate(
		g,
		dir == 1 and "Kitchen • trackside" or "Kitchen • counter",
		0,
		9.624,
		dir * 9.09,
		9.15,
		2.456,
		0.21,
		"6f221e",
		CFrame.Angles(0, dir == 1 and 0 or math.pi, 0),
		3.09
	)
	border(ui, cream)
	wheat(ui, 0.069)
	wheat(ui, 0.931)
	word(ui, "GRANDMA'S", 0.5, 0.284, 0.79, 0.476, cream, "Arvo")
	word(ui, "KITCHEN", 0.5, 0.718, 0.74, 0.476, cream, "Arvo")
end
tr.Transparency = 1
for _, dir in { -1, 1 } do
	local group = dir < 0 and "Little" or "Big"
	local ui = plate(tr, group .. " Farmer • Tractor Pull", 8 * dir, dir, 0.039, 13.94, 3.32, 0.04, nil, nil, 3.58)
	ui.CanvasSize = Vector2.new(468, 131)
	word(ui, group, 0.148, 0.297, 0.215, 0.44, cream, "Arvo")
	word(ui, "Farmer", 0.148, 0.69, 0.247, 0.405, cream, "Arvo")
	block(ui, 0.294, 0.5, 0.005, 0.71, gold)
	word(ui, "Tractor Pull", 0.647, 0.491, 0.665, 0.89)
end

local function farm(n)
	return sc["Cherry Crest | " .. n]
end
local function farmface(p, n, x, y, z, w, h, depth, title, logo)
	local ui = plate(p, n, x, y, z, w, h, depth, red)
	ui.CanvasSize = Vector2.new(
		(title == "Tug of War" and 387 or title == "Tug of War Jr." and 470 or not logo and 558 or 575),
		116
	)
	border(ui, "b9ad91")
	if logo then
		block(ui, 0.064, 0.448, 0.042, 0.515, "cd9437", -18, 0.48)
		block(ui, 0.09, 0.575, 0.022, 0.376, "43673b", 31, 0.48)
		block(ui, 0.052, 0.635, 0.018, 0.272, "658047", -36, 0.48)
	end
	word(ui, title, logo and 0.548 or 0.5, 0.488, logo and 0.856 or 0.925, 0.915)
end
local tug = farm("Tug of War")["Hanging signs"]
farmface(tug, "Junior board", -6, 10.18, 0.411, 10.032, 1.977, 0.345, "Tug of War Jr.", true)
farmface(tug, "Senior board", 7, 11.70, 0.411, 12.048, 1.977, 0.345, "Tug of War", true)
for _, p in farm("Straw Bale Hoist"):GetDescendants() do
	if p:IsA("MeshPart") and p.Name == "Signs" then
		farmface(p, "Hoist title", 0, 10.22, 3.818, 9.546, 1.845, 0.299, "Straw Bale Hoist", true)
		for _, dir in { -1, 1 } do
			farmface(
				p,
				"Hoist ratio " .. dir,
				4 * dir,
				4.37,
				5.04,
				4.75,
				0.714,
				0.114,
				dir == -1 and "6:1  Pulley Ratio" or "4:1  Pulley Ratio",
				false
			)
		end
	end
end
for _, row in { { -6, 10.18, 10.04 }, { 7, 11.7, 12.05 } } do
	for _, d in { -1, 0, 1 } do
		local cap = plate(
			tug,
			"Strap " .. row[1] .. " " .. d,
			row[1] + row[3] * d * 0.44,
			row[2] + 1.24,
			0.045,
			0.083,
			0.76,
			0.09,
			"352e24"
		)
		cap:Destroy()
	end
end
local music = farm("Music Barn").MusicMarquee
local ui = plate(music, "Painted stave", -0.56, 11.7, 0.476, 7.616, 2.237, 0.116, "a89c81")
ui.CanvasSize = Vector2.new(438, 160)
word(ui, "MUSIC BARN", 0.5, 0.345, 0.916, 0.652, "752125")
for i = 0, 4 do
	block(ui, 0.5, 0.648 + i * 0.052, 0.89, 0.01, "4a3827")
end
for _, n in
	{ { 0.13, 0.704 }, { 0.195, 0.785 }, { 0.28, 0.648 }, { 0.466, 0.747 }, { 0.65, 0.81 }, { 0.752, 0.675 }, {
		0.838,
		0.736,
	} }
do
	block(ui, n[1], n[2], 0.029, 0.066, "372a22", -21, 0.5)
	block(ui, n[1] + 0.012, n[2] - 0.07, 0.004, 0.15, "372a22")
end
local mill = farm("Feed Mill Playground").Enamel
mill.Transparency = 1
local head = plate(mill, "Checkerboard enamel", 0, 16.03, 5.429, 6.99, 3.715, 0.22, "203656")
for j = 0, 11 do
	for i = 0, 23 do
		if math.min(i, 23 - i, j, 11 - j) < 2 then
			block(head, (i + 0.5) / 24, (j + 0.5) / 12, 1.01 / 24, 1.01 / 12, (i + j) % 2 == 0 and "bdb399" or "85232a")
		end
	end
end
word(head, "CHERRY CREST", 0.5, 0.359, 0.803, 0.316, cream, "RobotoCondensed")
word(head, "FEED MILL", 0.5, 0.637, 0.735, 0.316, cream, "RobotoCondensed")
for _, d in { -1, 1 } do
	local b = plate(mill, "Mill plaque bracket " .. d, 2.81 * d, 16, 5.23, 0.204, 2.85, 1.16, "424343")
	b:Destroy()
end
local grill = farm("The Barn and Grill")
for _, east in { "east", "west" } do
	local p = grill["Raised gable lettering " .. east]
	p.Transparency = 1
	local gable = plate(p, "Gable title", 0, -0.35, 0.105, 12.16, 9.24, 0.136, nil, nil, 1.39)
	gable.CanvasSize = Vector2.new(263, 236)
	local function mark(title, x, y, w, h, font)
		word(gable, title, x + 0.006, y + 0.009, w, h, "756659", font).Rotation = font == "Fondamento" and -7 or 0
		word(gable, title, x, y, w, h, "251f21", font).Rotation = font == "Fondamento" and -7 or 0
	end
	mark("The", 0.258, 0.162, 0.348, 0.253, "Fondamento")
	mark("BARN &", 0.5, 0.458, 0.989, 0.458, "Oswald")
	mark("Grill", 0.637, 0.807, 0.528, 0.325, "Fondamento")
end
local courtyard = farm("Grill Courtyard")
local pickup = courtyard:FindFirstChild("Burger pickup", true)
for _, p in courtyard:GetDescendants() do
	if p:IsA("MeshPart") and p.Name == "Pickup lettering" then
		p.Transparency = 1
	end
end
for i = 0, 1 do
	local r = CFrame.Angles(0, i * math.pi / 4, 0)
	local v = r * V(0, 8.96, 10.475)
	local sheet = plate(pickup, "Pickup arrow " .. i, v.X, v.Y, v.Z, 6.55, 1.252, 0.18, "39281e", r, 5.8)
	sheet.CanvasSize = Vector2.new(704, 124)
	word(sheet, "BURGER PICK UP", 0.581, 0.475, 0.788, 0.915)
	block(sheet, 0.102, 0.5, 0.125, 0.11, cream)
	for _, d in { -1, 1 } do
		block(sheet, 0.069, 0.5 + d * 0.105, 0.078, 0.095, cream, 33 * d)
	end
end
local precise = 0
for _, m in sc:GetChildren() do
	if m.Name:sub(1, 14) == "Cherry Crest |" then
		for _, p in m:GetDescendants() do
			if
				p:IsA("MeshPart")
				and (
					p:FindFirstChildWhichIsA("Part")
						and p:FindFirstChildWhichIsA("Part"):GetAttribute("MillLetterpress")
					or p.Name == "Country Skee Ball"
					or p.Name == "CorralSigns"
					or p.Name == "ArcMarquee"
					or p.Name:lower():find("sign", 1, true)
				)
			then
				if p.RenderFidelity ~= Enum.RenderFidelity.Precise then
					p.RenderFidelity = Enum.RenderFidelity.Precise
					precise += 1
				end
			end
		end
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Cherry Crest | Distance-stable painted signs")
return game.HttpService:JSONEncode({ result, precise })
