-- Survey.b64 concatenates 26 slices numbered 0 to 25 in order.
local slice = 0
local ZSTART = 1520 + 128 * slice
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Include
p.FilterDescendantsInstances = { workspace.Terrain }
local b = buffer.create(544 * 32 * 3)
local ids = {
	[Enum.Material.Mud] = 1,
	[Enum.Material.Grass] = 2,
	[Enum.Material.Ground] = 3,
	[Enum.Material.Asphalt] = 4,
	[Enum.Material.LeafyGrass] = 5,
	[Enum.Material.Rock] = 6,
	[Enum.Material.Pavement] = 7,
	[Enum.Material.Sand] = 8,
	[Enum.Material.Limestone] = 10,
}
for j = 0, 31 do
	for i = 0, 543 do
		local q = (j * 544 + i) * 3
		local hit = workspace:Raycast(Vector3.new(-21160 + i * 4, 180, ZSTART + j * 4), Vector3.new(0, -420, 0), p)
		buffer.writeu8(b, q, hit and (ids[hit.Material] or 9) or 0)
		buffer.writei16(b, q + 1, hit and math.round(hit.Position.Y * 100) or -20000)
	end
end
return buffer.tostring(game.EncodingService:Base64Encode(b))
