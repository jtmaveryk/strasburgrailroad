local group = workspace["Outer Meadow Hills"]
local src = group.Hill29
assert(game.PlaceId == 5690559708 and not group:FindFirstChild("MeadowLink"))
local mesh = game.AssetService:CreateMeshPartAsync(
	Content.fromUri("rbxassetid://135228189252925"),
	{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
)
local size = Vector3.new(144, 86.85, 1265)
assert((mesh.MeshSize - size).Magnitude < 0.02)
local v = src:Clone()
v:ApplyMesh(mesh)
mesh:Destroy()
v.Name = "MeadowLink"
v.CFrame = CFrame.new(-17640, 12.975, 337.5)
v.Size = size
v.Anchored = true
v.CanCollide = false
v.CanQuery = false
v.CanTouch = false
v.CastShadow = false
v.Parent = group
game.ChangeHistoryService:SetWaypoint("Join Outer and North Meadow")
return { v:GetFullName(), v.MeshId, tostring(v.Size), v.SurfaceAppearance.ColorMap }
