local t = workspace.Terrain
local base = Vector3.new(-17280, 0, 2112)
local region = Region3.new(base, Vector3.new(-17264, 20, 2128))
local m, o = t:ReadVoxels(region, 4)
local f = workspace["West Crossing Fields"]["Black Horse Corn"]
assert(game.PlaceId == 5690559708 and f.Canopy.MeshId == "rbxassetid://140695171937115")
local n = 0
for z, row in { { 0.0, 0.5, 0.0, 0 }, { 0.39, 1.37, 0, 0 }, { 0.4, 1.16, 1.06, 0.54 }, { 0.0, 0.37, 0.33, 0.1 } } do
	for x, d in row do
		if d > 0 then
			local j = 5
			while j > 0 and o[x][j][z] == 0 do
				j -= 1
			end
			assert(j > 0 and m[x][j][z] == Enum.Material.Mud)
			local h = o[x][j][z] + d / 4
			if x == 2 and z == 2 then
				assert(o[x][j][z] < 0.34, "Already fitted")
			end
			o[x][j][z] = math.min(h, 1)
			if h > 1 then
				o[x][j + 1][z] = h - 1
				m[x][j + 1][z] = Enum.Material.Mud
			end
			n += 1
		end
	end
end
if commit then
	game.ChangeHistoryService:SetWaypoint("Before seating corn by rear pasture")
	t:WriteVoxels(region, 4, m, o)
	game.ChangeHistoryService:SetWaypoint("Seat Leacock corn corner")
end
return n
