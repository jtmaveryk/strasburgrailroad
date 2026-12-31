local group = workspace["Outer Meadow Hills"]
local panel = group.MeadowLink
assert(
	game.PlaceId == 5690559708
		and panel.MeshId == "rbxassetid://135228189252925"
		and (panel.Position - Vector3.new(-17640, 12.975, 337.5)).Magnitude < 0.01
)
local a = Vector3.new(-17720, -36, -288)
local region = Region3.new(a, Vector3.new(-17608, 76, 960))
local terrain = workspace.Terrain
local mat, oc = terrain:ReadVoxels(region, 4)
local n, cols, protected = 0, 0, 0
for i = 1, oc.Size.X do
	for k = 1, oc.Size.Z do
		local x, z = a.X + 4 * i - 2, a.Z + 4 * k - 2
		if x < -17672 and z < 904 then
			continue
		end
		local seen = false
		for j = oc.Size.Y, 1, -1 do
			if oc[i][j][k] > 0.0001 then
				if mat[i][j][k] ~= Enum.Material.Grass then
					protected += 1
					break
				end
				if not seen then
					cols += 1
					seen = true
				end
				mat[i][j][k] = Enum.Material.Air
				oc[i][j][k] = 0
				n += 1
			end
		end
	end
end
if commit then
	assert(cols >= 3600 and cols < 5400)
	game.ChangeHistoryService:SetWaypoint("Before meadow strip grass conversion")
	terrain:WriteVoxels(region, 4, mat, oc)
	game.ChangeHistoryService:SetWaypoint("Convert Leacock grass strip to meadow mesh")
end
return { cols, n, protected }
