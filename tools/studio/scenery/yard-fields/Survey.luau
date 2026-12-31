-- Survey.b64 concatenates 15 slices numbered 0 to 14 in order.
local slice = 0
local ZSTART = 4760 + 160 * slice
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Include
p.FilterDescendantsInstances = { workspace.Terrain }
local b = buffer.create(432 * 40 * 3)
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
for j = 0, 39 do
	for i = 0, 431 do
		local q = (j * 432 + i) * 3
		local hit = workspace:Raycast(Vector3.new(-19760 + i * 4, 180, ZSTART + j * 4), Vector3.new(0, -420, 0), p)
		buffer.writeu8(b, q, hit and (ids[hit.Material] or 9) or 0)
		buffer.writei16(b, q + 1, hit and math.round(hit.Position.Y * 100) or -20000)
	end
end
return buffer.tostring(game.EncodingService:Base64Encode(b))
