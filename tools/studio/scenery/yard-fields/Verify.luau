local data = game.HttpService:JSONDecode(
	[=[{"YardWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":4232,"t":8047,"yaw":0,"xyz":[-19028.1806640625,23.4666109085083,5960.59033203125],"size":[150.828857421875,28.65387535095215,246.3236083984375],"placedSize":[1206.630859375,28.65387535095215,1970.5888671875],"area":637206.0860366821,"coverage":39829,"clearance":4.278324127197266,"rim":415,"source":"Terrain","id":"71656534001993"},"YardWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":7612,"t":5048,"yaw":0,"xyz":[-19028.395385742188,24.881715774536133,5960.053131103516],"size":[151.31436157226562,29.46408462524414,246.6329116821289],"placedSize":[1210.514892578125,29.46408462524414,1973.0632934570312],"area":637206.0860366821,"coverage":39829,"clearance":4.278324127197266,"rim":415,"source":"Terrain","id":"134961709479052"},"YardCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":2993,"t":5619,"yaw":0,"xyz":[-18685.8740234375,33.22528076171875,5946.893310546875],"size":[131.471435546875,29.916587829589844,249.01373291015625],"placedSize":[1051.771484375,29.916587829589844,1992.10986328125],"area":637197.703347683,"coverage":39819,"clearance":7.291118621826172,"rim":365,"source":"Terrain","id":"120921290888766"},"YardCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":24604,"t":14746,"yaw":0,"xyz":[-18686.304718017578,35.85111713409424,5946.636444091797],"size":[132.4496841430664,33.86826133728027,250.00411224365234],"placedSize":[1059.5974731445312,33.86826133728027,2000.0328979492188],"area":637197.703347683,"coverage":39819,"clearance":7.291118621826172,"rim":365,"source":"Terrain","id":"73864646466010"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
local fields = workspace["West Crossing Fields"]
local pair = fields["Rail Yard Fields"]
local function lookup(d)
	local model = pair["Yard " .. d.crop]
	assert(#model:GetChildren() == 2)
	return model[d.part]
end
local function validate(d, ref)
	local src = lookup(d)
	assert(src.Anchored and src.LocalTransparencyModifier == 0 and src:FindFirstChildOfClass("SurfaceAppearance"))
	assert(
		src.MeshId == "rbxassetid://" .. ref.id
			and (src.Position - Vector3.new(unpack(ref.xyz))).Magnitude < 0.01
			and (src.Size - Vector3.new(unpack(ref.size))).Magnitude < 0.01,
		src:GetFullName()
	)
	return src
end

for k, d in data do
	local v = validate(d, { id = d.id, xyz = d.xyz, size = d.placedSize })
	assert((v.CFrame.RightVector - CFrame.Angles(0, math.rad(d.yaw), 0).RightVector).Magnitude < 0.0001)
	local a = v:FindFirstChildOfClass("SurfaceAppearance")
	assert(
		v.DoubleSided
			and not v.CanCollide
			and v.RenderFidelity == Enum.RenderFidelity.Precise
			and v.MeshId == v:GetAttribute("FieldAssetURI")
	)
	local sample = fields["Leacock Corner"]["Leacock " .. d.crop][d.part]
	local source = sample:FindFirstChildOfClass("SurfaceAppearance")
	for _, prop in { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap", "Color", "AlphaMode" } do
		assert(a[prop] == source[prop])
	end
	assert(sample.Color == v.Color)
	local m = game.AssetService:CreateEditableMeshAsync(v.MeshContent, { FixedSize = true })
	local nf = #m:GetFaces()
	local nu = #m:GetUVs()
	m:Destroy()
	assert(nf == d.t and nu > 0)
	d.maps =
		{ ColorMap = a.ColorMap, NormalMap = a.NormalMap, RoughnessMap = a.RoughnessMap, MetalnessMap = a.MetalnessMap }
	d.tint = a.Color:ToHex()
	d.alpha = a.AlphaMode.Name
	d.base = v.Color:ToHex()
	d.uvs = nu
	d.world = { v.CFrame:GetComponents() }
	d.path = v:GetFullName()
end
return game.HttpService:JSONEncode(data)
