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
local m = workspace.Scenery["Leacock Shoe Store"]
assert(game.PlaceId == 5690559708 and m:GetAttribute("Lowered") == 10)
local lot = m["Parking and drives"]
local sg = m["Store signs"]
local front = m.Roadside
local a = sg["Georgia Boot"]
local b = sg.Leacock
assert(a.Size.Y > 4)
local history = game.ChangeHistoryService
history:SetWaypoint("Before Leacock trim")
for _, v in { a, b } do
	v.Size = Vector3.new(v.Size.X, 3.06, v.Size.Z)
	v.Position += Vector3.yAxis * (17.99 - v.Position.Y)
end
for _, v in { lot["Store apron"], lot["Service drive"], front["Garage approach"] } do
	v.Size += Vector3.new(0, 0, 0.26)
	v.CFrame *= CFrame.new(0, 0, 0.13)
end
-- The two crossfall wedges meet the lip of the lane at station 332.
local source = template()
local span = 112
local height = (5.11 - 3.615)
local angle = math.atan(height / span)
local lip = source:Clone()
lip.Name = "Drive joint"
lip.Size = Vector3.new(span / math.cos(angle), 0.55, 0.33)
lip.CFrame = c * CFrame.new(388, 4.3575, -15.947) * CFrame.Angles(0, 0, angle) * CFrame.new(0, -0.275, 0)
lip.Parent = lot
history:SetWaypoint("Leacock sill and drive clearances")
return lot:GetFullName()
