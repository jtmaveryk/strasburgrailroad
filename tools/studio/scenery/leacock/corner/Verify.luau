local data = game.HttpService:JSONDecode(
	[=[{"CornerWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":2965,"t":5704,"xyz":[-18213.828125,-2.0264892578125,1501.0954895019531],"size":[130.4814453125,44.87257385253906,128.15441131591797],"placedSize":[1043.8515625,44.87257385253906,1025.2352905273438],"area":770881.9360891357,"coverage":48175,"clearance":2.2625856399536133,"rim":224,"source":"Terrain","id":"131409065988609"},"CornerWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":4830,"t":3084,"xyz":[-18213.816314697266,-0.9379024505615234,1501.2638702392578],"size":[130.9493179321289,45.02975082397461,128.3671989440918],"placedSize":[1047.5945434570312,45.02975082397461,1026.9375915527344],"area":770881.9360891357,"coverage":48175,"clearance":2.2625856399536133,"rim":224,"source":"Terrain","id":"100299065136556"},"CornerCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":2679,"t":5145,"xyz":[-17322.2783203125,12.15533983707428,1459.275390625],"size":[110.795654296875,25.35485529899597,123.515869140625],"placedSize":[886.365234375,25.35485529899597,988.126953125],"area":767894.6296858564,"coverage":48038,"clearance":3.2774322032928467,"rim":211,"source":"Terrain","id":"77484775177805"},"CornerCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":16894,"t":9898,"xyz":[-17321.941955566406,13.762806713581085,1459.2185363769531],"size":[111.26029968261719,27.2697890996933,124.0893783569336],"placedSize":[890.0823974609375,27.2697890996933,992.7150268554688],"area":767894.6296858564,"coverage":48038,"clearance":3.2774322032928467,"rim":211,"source":"Terrain","id":"81667660464274"}}]=]
)
local fields = workspace["West Crossing Fields"]
local pair = fields["Leacock Corner"]
local refs = { Wheat = fields["Grove Harvest"]["Grove West Straw"], Corn = fields["Black Horse Corn"] }
assert(#pair:GetChildren() == 2)
for k, d in data do
	local folder = pair["Leacock " .. d.crop]
	assert(#folder:GetChildren() == 2)
	local m = folder[d.part]
	local src = refs[d.crop][d.part]
	local a, b = m:FindFirstChildOfClass("SurfaceAppearance"), src:FindFirstChildOfClass("SurfaceAppearance")
	assert(
		m.MeshId == "rbxassetid://" .. d.id
			and m:GetAttribute("FieldAssetURI") == m.MeshId
			and m.Anchored
			and m.DoubleSided
			and not m.CanCollide
			and m.RenderFidelity == Enum.RenderFidelity.Precise
	)
	assert(
		(m.Position - Vector3.new(unpack(d.xyz))).Magnitude < 0.01
			and (m.Size - Vector3.new(unpack(d.placedSize))).Magnitude < 0.01
			and m.CFrame.UpVector.Y == 1
			and m.CFrame.RightVector.X == 1
	)
	local maps = {}
	for _, key in { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" } do
		assert(a[key] == b[key])
		maps[key] = a[key]
	end
	assert(a.Color == b.Color and a.AlphaMode == b.AlphaMode and m.Color == src.Color)
	local geo = game.AssetService:CreateEditableMeshAsync(m.MeshContent, { FixedSize = true })
	local count = #geo:GetFaces()
	local uvs = #geo:GetUVs()
	geo:Destroy()
	assert(count == d.t and uvs > 0, k .. " " .. count)
	d.uvs = uvs
	d.maps = maps
	d.tint = a.Color:ToHex()
	d.alpha = a.AlphaMode.Name
	d.path = m:GetFullName()
	d.base = m.Color:ToHex()
	d.world = { m.CFrame:GetComponents() }
end
return game.HttpService:JSONEncode(data)
