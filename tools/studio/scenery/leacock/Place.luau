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
local src = template()
assert(
	src.Material == Enum.Material.Concrete
		and src.Color:ToHex() == "555555"
		and #src:GetChildren() == 0
		and src.Anchored
)
local function addpart(g, name, cf, size, color, mat, solid)
	local v = Instance.new("Part")
	v.Anchored = true
	v.Size = size
	v.CFrame = cf
	v.Name = name
	v.Color = Color3.fromHex(color)
	v.Material = mat or Enum.Material.SmoothPlastic
	v.CanCollide = solid or false
	v.CanTouch = false
	v.CastShadow = solid or false
	v.Parent = g
	return v
end
local function pave(md)
	local g = Instance.new("Model")
	g.Name = "Parking and drives"
	g.Parent = md
	local function slab(n, x1, x2, v1, v2, start, finish, bank)
		local a = math.atan2(finish - start, v2 - v1)
		local top = c * CFrame.new((x1 + x2) / 2, (start + finish) / 2, -(v1 + v2) / 2) * CFrame.Angles(a, 0, bank or 0)
		local part = src:Clone()
		part.Name = n
		part.Size = Vector3.new(x2 - x1, 4, (v2 - v1) / math.cos(a))
		part.CFrame = top * CFrame.new(0, -2, 0)
		part.CanCollide = true
		part.Parent = g
	end
	slab("Service drive", 178, 299, 16, 33, 13.615, 15.25)
	slab("Garage forecourt", 178, 299, 33, 66, 15.25, 15.25)
	slab("Store apron", 299, 332, 16, 33, 13.615, 15.25)
	slab("Customer lot", 299, 444, 33, 86, 15.25, 15.25)
	slab("Loading", 284, 316, 86, 129, 15.25, 15.25)

	-- Divide the entrance into two triangular slopes at the crown
	local function triangle(a, b, d)
		local ab, ad, bd = b - a, d - a, d - b
		if ab.Magnitude >= ad.Magnitude and ab.Magnitude >= bd.Magnitude then
			a, d = d, a
		elseif ad.Magnitude >= ab.Magnitude and ad.Magnitude >= bd.Magnitude then
			a, b = b, a
		end
		ab, ad, bd = b - a, d - a, d - b
		local axis = ad:Cross(ab).Unit
		local up = bd:Cross(axis).Unit
		local back = bd.Unit
		for i = 1, 2 do
			local sign = i == 1 and 1 or -1
			local p = Instance.new("WedgePart")
			p.Name = "Graded entrance"
			p.Material = src.Material
			p.MaterialVariant = src.MaterialVariant
			p.Color = src.Color
			p.Reflectance = src.Reflectance
			p.Anchored = true
			p.CanCollide = true
			p.Size = Vector3.new(3, math.abs(ab:Dot(up)), math.abs((i == 1 and ab or ad):Dot(back)))
			local center = (a + (i == 1 and b or d)) * 0.5 - 1.5 * axis * math.sign(axis.Y)
			p.CFrame = CFrame.fromMatrix(center, axis * sign, up, back * sign)
			p.Parent = g
		end
	end
	local A, B, C, D = pt(332, 16, 13.615), pt(444, 16, 15.11), pt(444, 33, 15.25), pt(332, 33, 15.25)
	triangle(A, B, C)
	triangle(A, C, D)
	local function stripe(x, y, w, l, angle)
		addpart(
			g,
			"Paint",
			c * CFrame.new(x, 15.282, -y) * CFrame.Angles(0, math.rad(angle or 0), 0),
			Vector3.new(w, 0.055, l),
			"c9c5b8"
		)
	end
	for i = 0, 10 do
		stripe(350 + i * 9, 45, 0.31, 21.9)
	end
	stripe(395, 34, 90, 0.32)
	for _, v in { 26, 37, 49, 58, 68, 79 } do
		if v >= 34 then
			stripe(310, v, 21, 0.32)
		end
	end
	for i = 0, 6 do
		stripe(301.9 + i * 2.7, 53.5, 0.29, 9.32, 27)
	end
	stripe(320.5, 53.5, 0.31, 9.2)
	for _, u in { 306.5, 311.5 } do
		stripe(u, 43, 0.27, 10, 27 * (u == 306.5 and -1 or 1))
	end
	for _, x in { 352, 386, 420 } do
		stripe(x, 60, 0.27, 8)
	end
	stripe(395, 64, 90, 0.27)
end
local meshes = game.HttpService:JSONDecode(
	[[{"Homestead":{"c":[130.3574981689453,14.125,-61.24749755859375],"size":[72.64498901367188,38.25,65.10499572753906],"nv":3516,"nt":5276,"id":"112254905641801"},"LeacockStore":{"c":[240.94869232177734,14.850000381469727,-74.69113492965698],"size":[121.42738342285156,39.70000076293945,118.97771549224854],"nv":3860,"nt":5952,"id":"73480139530257"},"Garden":{"c":[239.28750610351562,7.957500457763672,-78.19554138183594],"size":[180.07501220703125,17.915000915527344,121.611083984375],"nv":1354,"nt":2176,"id":"139851245051651"},"PicketFence":{"c":[165,5.242500066757202,-106],"size":[140.77999877929688,13.275000095367432,74.77999877929688],"nv":3408,"nt":5112,"id":"79612378595027"},"PastureRails":{"c":[233.85500621795654,3.362499713897705,-89.94249725341797],"size":[420.6900119781494,17.72499942779541,108.88499450683594],"nv":2888,"nt":4388,"id":"117033155129134"}}]]
)
local maps = game.HttpService:JSONDecode(
	[[{"ColorMap":"86783109316434","NormalMap":"82180168752829","RoughnessMap":"111315521256929","MetalnessMap":"113022796889388"}]]
)
local name = "Leacock Shoe Store"
local parent = workspace.Scenery
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not parent:FindFirstChild(name))
local md = Instance.new("Model")
md.Name = name
md.WorldPivot = c * CFrame.new(260, 15.25, -65)
for k, d in meshes do
	local mesh = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Hull, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	local sz = Vector3.new(unpack(d.size))
	assert((mesh.Size - sz).Magnitude < 0.08, k)
	mesh.Size = sz
	mesh.CFrame = c * CFrame.new(0, 15.25, 0) * CFrame.new(unpack(d.c))
	mesh.Name = k
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanTouch = false
	mesh.Color = Color3.new(1, 1, 1)
	mesh.Material = Enum.Material.SmoothPlastic
	local sa = Instance.new("SurfaceAppearance")
	for key, id in maps do
		sa[key] = "rbxassetid://" .. id
	end
	sa.Name = "Leacock | Fieldstone and siding"
	sa.Parent = mesh
	mesh:SetAttribute("Triangles", d.nt)
	mesh.Parent = md
end
pave(md)
local signs = Instance.new("Model")
signs.Name = "Store signs"
signs.Parent = md
local function sign(n, x, v, h, w, ht, ang, base, fg, letters)
	local panel = addpart(
		signs,
		n,
		c * CFrame.new(x, h + 15.25, -v) * CFrame.Angles(0, math.rad(ang), 0),
		Vector3.new(w, ht, 0.32),
		base
	)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Lettering"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 55
	gui.LightInfluence = 0.8
	gui.Brightness = 0.84
	gui.Parent = panel
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.97, 0.94)
	t.Position = UDim2.fromScale(0.015, 0.03)
	t.BackgroundTransparency = 1
	t.Text = letters
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex(fg)
	t.Font = Enum.Font.GothamBold
	t.Parent = gui
end
sign("Georgia Boot", 299.21, 48.5, 12.65, 13.2, 4.15, -90, "302d29", "e1dfd2", "Georgia\nBoot")
sign("Leacock", 299.21, 65, 12.7, 7.2, 3.77, -90, "c69d38", "27201d", "LEACOCK\nSHOE STORE")
sign("Entrance", 280.72, 20.47, 7.7, 2.25, 2.88, 0, "deded2", "922921", "ENTRANCE\n→")
local hit = Instance.new("Folder")
hit.Name = "Building collisions"
hit.Parent = md
for _, a in
	{
		{ 121, 67, 48, 29, 24 },
		{ 154.5, 65, 22, 22, 22 },
		{ 129, 45.5, 37, 26, 16 },
		{ 121, 87, 38, 11, 15 },
		{ 264, 74, 46, 104, 20 },
		{ 290, 77, 18, 112, 15 },
		{ 260.9, 27.8, 39.7, 14, 11 },
		{ 215, 77, 64, 39, 14 },
		{ 188, 133, 9.4, 12, 13 },
		{ 249, 113, 18, 18, 9 },
		{ 308, 111, 12, 23, 11 },
		{ 151, 143, 254, 0.9, 9.5 },
		{ 95, 112, 0.45, 62, 9 },
		{ 360, 144, 166, 0.4, 10.6 },
		{ 443, 117, 0.5, 53, 10.5 },
		{ 380, 86, 128, 1, 11 },
		{ 443.65, 61, 1, 51, 6.5 },
	}
do
	local p = addpart(
		hit,
		"Solid",
		c * CFrame.new(a[1], 15.25 + (a[5] - 2) / 2, -a[2]),
		Vector3.new(a[3], a[5] + 2, a[4]),
		"ffffff",
		nil,
		true
	)
	p.Transparency = 1
	p.CastShadow = false
end
assert(not parent:FindFirstChild(name))
md.Parent = parent
game.ChangeHistoryService:SetWaypoint("Leacock Shoe Store and house")
return md:GetFullName() .. " " .. #md:GetDescendants()
