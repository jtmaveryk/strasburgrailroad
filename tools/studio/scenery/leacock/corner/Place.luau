local data = game.HttpService:JSONDecode(
	[=[{"CornerWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":2965,"t":5704,"xyz":[-18213.828125,-2.0264892578125,1501.0954895019531],"size":[130.4814453125,44.87257385253906,128.15441131591797],"placedSize":[1043.8515625,44.87257385253906,1025.2352905273438],"area":770881.9360891357,"coverage":48175,"clearance":2.2625856399536133,"rim":224,"source":"Terrain","id":"131409065988609"},"CornerWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":4830,"t":3084,"xyz":[-18213.816314697266,-0.9379024505615234,1501.2638702392578],"size":[130.9493179321289,45.02975082397461,128.3671989440918],"placedSize":[1047.5945434570312,45.02975082397461,1026.9375915527344],"area":770881.9360891357,"coverage":48175,"clearance":2.2625856399536133,"rim":224,"source":"Terrain","id":"100299065136556"},"CornerCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":2679,"t":5145,"xyz":[-17322.2783203125,12.15533983707428,1459.275390625],"size":[110.795654296875,25.35485529899597,123.515869140625],"placedSize":[886.365234375,25.35485529899597,988.126953125],"area":767894.6296858564,"coverage":48038,"clearance":3.2774322032928467,"rim":211,"source":"Terrain","id":"77484775177805"},"CornerCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":16894,"t":9898,"xyz":[-17321.941955566406,13.762806713581085,1459.2185363769531],"size":[111.26029968261719,27.2697890996933,124.0893783569336],"placedSize":[890.0823974609375,27.2697890996933,992.7150268554688],"area":767894.6296858564,"coverage":48038,"clearance":3.2774322032928467,"rim":211,"source":"Terrain","id":"81667660464274"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
local fields = workspace["West Crossing Fields"]
local title = "Leacock Corner"
local refs = { Wheat = fields["Grove Harvest"]["Grove West Straw"], Corn = fields["Black Horse Corn"] }
local label = { Wheat = "Leacock Wheat", Corn = "Leacock Corn" }
assert(not fields:FindFirstChild(title), "Already planted")
local pair = Instance.new("Model")
pair.Name = title
pair:SetAttribute("Source", "Leacock Corner Fields.blend")
for _, crop in { "Wheat", "Corn" } do
	local f = Instance.new("Model")
	f.Name = label[crop]
	for _, role in { "Canopy", "Stalks" } do
		local d = assert(data["Corner" .. crop .. role])
		local src = refs[crop][role]
		assert(d.crop == crop and d.part == role and src:FindFirstChildOfClass("SurfaceAppearance"))
		local uri = "rbxassetid://" .. d.id
		local v = game.AssetService:CreateMeshPartAsync(
			Content.fromUri(uri),
			{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
		)
		assert((v.MeshSize - Vector3.new(unpack(d.size))).Magnitude < 0.01 and v.MeshId == uri)
		local mesh = src:Clone()
		mesh:ApplyMesh(v)
		v:Destroy()
		mesh.Name = role
		mesh.Size = Vector3.new(unpack(d.placedSize))
		mesh.CFrame = CFrame.new(unpack(d.xyz))
		mesh.PivotOffset = CFrame.identity
		mesh.DoubleSided = true
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanQuery = false
		mesh.CanTouch = false
		mesh:SetAttribute("Triangles", d.t)
		mesh:SetAttribute("FieldAssetURI", uri)
		mesh:SetAttribute("Source", pair:GetAttribute("Source"))
		assert(mesh.MeshId == uri and (mesh.Size - Vector3.new(unpack(d.placedSize))).Magnitude < 0.01)
		mesh.Parent = f
	end
	f.PrimaryPart = f.Canopy
	f.Parent = pair
end
assert(not fields:FindFirstChild(title))
game.ChangeHistoryService:SetWaypoint("Before planting Leacock Corner")
pair.Parent = fields
game.ChangeHistoryService:SetWaypoint("Leacock Corner wheat and corn")
return pair:GetFullName()
