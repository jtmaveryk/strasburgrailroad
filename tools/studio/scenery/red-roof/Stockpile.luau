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

local m = workspace.Scenery[name]["Yard details"]
local sizes = { { 77, 12, 11.8, 5.5 }, { 82, 8, 7.1, 3.9 }, { 74, 11, 7.8, 4.2 }, { 81, 9.1, 7.7, 4.45 } }
local n = 0
for _, p in m:GetChildren() do
	if p.Name == "Limestone stockpile" and p.Shape == Enum.PartType.Ball then
		local x = site(p.Position)
		for _, d in sizes do
			if math.abs(d[1] - x) < 0.1 then
				p.Shape = Enum.PartType.Block
				p.Size = Vector3.new(d[2], d[4], d[3])
				local sm = Instance.new("SpecialMesh")
				sm.MeshType = Enum.MeshType.Sphere
				sm.Parent = p
				p.Color = Color3.fromRGB(165, 146, 118)
				p.CanCollide = false
				n += 1
				break
			end
		end
	end
end
game.ChangeHistoryService:SetWaypoint("Red Roof Dairy | shape aggregate beside the tanks")
return n
