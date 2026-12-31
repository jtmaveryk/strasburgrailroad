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
local name = "Red Roof Dairy"
local farm = workspace.Scenery["Bridge Lane | Dairy Farm"]
local lane
for _, p in farm["Farm drives"]:GetChildren() do
	if p.Name == "Narrow lane" and p:IsA("BasePart") then
		local x, y, z = site(p.CFrame * Vector3.new(0, p.Size.Y * 0.5, -p.Size.Z * 0.5))
		if math.abs(x + 57.145) < 0.3 and math.abs(y) < 0.05 and math.abs(z + 23.042) < 0.1 then
			lane = p
		end
	end
end
assert(lane and lane.Material == Enum.Material.Concrete, "The approach road has moved")
-- X or Y slope. All bounds use the top face so adjoining lanes meet at the surface.
local drives = {
	{ "Approach", -57.146, 83, -10.5, 10.5, -23.04236, -28.05, false },
	{ "Forecourt", 83, 129.8, -10.5, 10.5, -28.05, -28.86, false },
	{ "Barn threshold", 129.8, 284, -10.5, -1, -29.47, -28.86, true },
	{ "Cross lane", 129.8, 309, -1, 10.5, -28.86, -28.86, true },
	{ "Garage apron", 134, 309, 10.5, 24.18, -28.86, -28.28, true },
	{ "Sliding door apron", 94, 129.8, -79, -10.5, -29.52, -28.8, true },
	{ "Shop yard", 150, 199.8, 24.18, 55, -28.28, -27.95, true },
}

local root = workspace.Scenery[name]
assert(not root:FindFirstChild("Yard details"))
local m = Instance.new("Model")
m.Name = "Yard details"
local function part(label, x, y, z, w, d, h, kind, hex, shape)
	local p = Instance.new("Part")
	p.Name = label
	p.Size = Vector3.new(w, h, d)
	p.Shape = shape or Enum.PartType.Block
	p.CFrame = CFrame.new(at(x, y, z)) * rc.Rotation
	p.Material = kind
	p.Color = Color3.fromHex(hex)
	p.Anchored = true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local E = Enum.Material
local C = E.Concrete
part("Paddock gate sill", 233.5, 79.8, -26.58, 14.3, 5.1, 4.66, C, "999588")
part("Step", 233.5, 76.55, -27.20, 14.3, 1.42, 4.26, C, "938e81")
part("Step", 233.5, 75.15, -27.7, 14.3, 1.42, 3.6, C, "908b7e")
part("Feed rail footing", 336, -128, -34.73, 2.1, 2, 0.92, C, "908980")
part("Feed rail footing", 341, -103, -34.73, 2.1, 2, 0.92, C, "908980")
part("Concrete pad", 76, -81, -29.64, 11.6, 9.6, 2.36, C, "9a978e")
for _, y in { -83, -79 } do
	part("Sleeper", 76, y, -28.06, 10.9, 0.9, 0.85, E.Wood, "5e5042")
end
for i = -1, 1 do
	local x = 76 + i * 3.38
	local p =
		part("Yard tank", x, -81, -26.25, 7.7, 3, 3, E.Metal, i == 1 and "82524a" or "a2584c", Enum.PartType.Cylinder)
	p.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	for _, y in { -83.63, -78.37 } do
		local band = part("Retaining band", x, y, -26.25, 0.18, 3.08, 3.08, E.Metal, "514740", Enum.PartType.Cylinder)
		band.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	local cap = part("Filler", x, -82.5, -24.63, 0.34, 0.65, 0.65, E.Metal, "484642", Enum.PartType.Cylinder)
	cap.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end
for i, p in
	{ { 77, -94, -29.31, 12, 11.8, 4.9 }, { 82, -96, -29.3, 8, 7.1, 3.2 }, { 74, -92, -29.1, 11, 7.8, 3.3 }, {
		81,
		-92,
		-29.45,
		9.1,
		7.7,
		3.62,
	} }
do
	part("Limestone stockpile", p[1], p[2], p[3], p[4], p[5], p[6], E.Limestone, "bbac90", Enum.PartType.Ball)
end
m.Parent = root
game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | ground the gate and dress the sliding-door yard")
return #m:GetChildren()
