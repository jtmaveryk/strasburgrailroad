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
assert(
	game.PlaceId == 5690559708
		and game.CreatorId == 445190
		and not workspace.Scenery:FindFirstChild("Leacock Shoe Store")
)
local tr = workspace.Terrain
local r = Region3.new(Vector3.new(-17292, 0, 1924), Vector3.new(-16800, 48, 2156)):ExpandToGrid(4)
local mats, oc = tr:ReadVoxels(r, 4)
local f = r.CFrame.Position - r.Size * 0.5
local function sat(h)
	return math.clamp(h, 0, 1)
end
local changed = 0
for i = 1, mats.Size.X do
	for k = 1, mats.Size.Z do
		local q = c:PointToObjectSpace(f + Vector3.new(i * 4 - 2, 0, k * 4 - 2))
		local x, y = q.X, -q.Z
		local blend = math.min(sat((x - 17) / 11), sat((458 - x) / 13), sat((y - 16) / 10), sat((155 - y) / 10))
		if blend <= 0 and (x < 172 or x > 458 or y < 10 or y > 160) then
			continue
		end
		local yard = math.min(sat((y - 83) / 20), sat((x - 300) / 14))
		local left = math.min(sat((y - 73) / 35), sat((243 - x) / 16))
		local rear = sat((y - 127) / 16)
		local target = 13.65 + math.max(yard * 6, left * 5.3, rear * 6.6)
		if x > 172 and y <= 86 then
			target = 11.5
		end
		if x > 284 and x < 318 and y < 132 then
			target = math.min(target, 12.1)
		end

		if x > 172 and y < 32 then
			target = 10.1
			blend = math.min(sat((x - 172) / 6), sat((458 - x) / 12), sat((y - 9) / 6))
		end
		for j = 1, mats.Size.Y do
			local old = oc[i][j][k]
			local value = old * (1 - blend) + sat((target - (j - 1) * 4) / 4) * blend
			if math.abs(old - value) < 0.001 then
				continue
			end
			changed += 1
			if value <= 0 then
				mats[i][j][k] = Enum.Material.Air
			elseif old == 0 or value < 1 then
				mats[i][j][k] = Enum.Material.LeafyGrass
			end
			oc[i][j][k] = value
		end
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Before Leacock yard")
	tr:WriteVoxels(r, 4, mats, oc)
	game.ChangeHistoryService:SetWaypoint("Leacock yard grade")
end
return changed
