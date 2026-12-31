local data = game.HttpService:JSONDecode(
	[=[{"GroveRidgeCanopy":{"crop":"Wheat","part":"Canopy","n":2322,"t":4412,"size":[125.85482553452016,20.564413833618165,68.13452870995843],"placedSize":[1006.8386042761613,20.564413833618165,545.0762296796674],"xyz":[-16305.105487034922,6.202996457083527,1838.2772531463834],"id":"86840047741936"},"GroveRidgeStalks":{"crop":"Wheat","part":"Stalks","n":4164,"t":2772,"size":[126.30312575669495,21.191531774652095,68.60056999495902],"placedSize":[1010.4250060535596,21.191531774652095,548.8045599596721],"xyz":[-16304.764635046702,7.196555427600492,1837.9820050610167],"id":"106298490561507"}}]=]
)
local m = workspace["West Crossing Fields"]["Grove Harvest"]["Grove West Straw"]
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
assert(m.Canopy.MeshId == "rbxassetid://125224806314340" and m.Stalks.MeshId == "rbxassetid://83140930036827")
local staged = {}
for k, d in data do
	local v = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert((v.MeshSize - Vector3.new(unpack(d.size))).Magnitude < 0.01)
	local p = m[d.part]
	assert(
		(p.Position - Vector3.new(unpack(d.xyz))).Magnitude < 2
			and p:FindFirstChildOfClass("SurfaceAppearance")
			and p.Anchored
	)
	staged[k] = v
end
game.ChangeHistoryService:SetWaypoint("Before Grove Ridge wheat")
for k, d in data do
	local p = m[d.part]
	p:ApplyMesh(staged[k])
	staged[k]:Destroy()
	p.Size = Vector3.new(unpack(d.placedSize))
	p.CFrame = CFrame.new(unpack(d.xyz))
	p.DoubleSided = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p:SetAttribute("Triangles", d.t)
	p:SetAttribute("Source", "Grove Ridge Wheat.blend")
	p:SetAttribute("FieldAssetURI", p.MeshId)
end
game.ChangeHistoryService:SetWaypoint("Fit connected Grove wheat rows to Black Horse Road")
return m:GetFullName()
