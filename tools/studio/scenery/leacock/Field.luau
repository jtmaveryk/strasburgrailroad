local data = game.HttpService:JSONDecode(
	[[{"Canopy":{"idx":1,"part":"Canopy","crop":"Corn","n":2284,"t":3783,"xyz":[-17634.8203125,11.404058456420898,2278.2188720703125],"size":[1583.35546875,65.74737167358398,532.668701171875],"area":447920.1111497879,"coverage":28003,"clearance":3.133443832397461,"rim":261,"source":"Terrain","id":"140695171937115"},"Stalks":{"idx":1,"part":"Stalks","crop":"Corn","n":20570,"t":11196,"xyz":[-17634.786102294922,12.199040412902832,2278.6100158691406],"size":[1587.1801147460938,68.04489707946777,537.11669921875],"area":447920.1111497879,"coverage":28003,"clearance":3.133443832397461,"rim":261,"source":"Terrain","id":"77165369184449"}}]]
)
local p = workspace["West Crossing Fields"]
assert(not p:FindFirstChild("Black Horse Corn") and game.PlaceId == 5690559708)
local m = Instance.new("Model")
m.Name = "Black Horse Corn"
for role, d in data do
	local v = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert((v.Size - Vector3.new(unpack(d.size))).Magnitude < 0.1)
	local mesh = p["Crossing Lane Fields"]["Crossing Lane Corn"][role]:Clone()
	mesh:ApplyMesh(v)
	v:Destroy()
	mesh.DoubleSided = true
	mesh.Size = Vector3.new(unpack(d.size))
	mesh.CFrame = CFrame.new(unpack(d.xyz))
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.CanTouch = false
	mesh:SetAttribute("Triangles", d.t)
	mesh:SetAttribute("FieldAssetURI", mesh.MeshId)
	mesh:SetAttribute("Source", "Style D - Leacock Fields.blend")
	mesh.Parent = m
end
m.Parent = p
game.ChangeHistoryService:SetWaypoint("Corn around Leacock")
return m:GetFullName()
