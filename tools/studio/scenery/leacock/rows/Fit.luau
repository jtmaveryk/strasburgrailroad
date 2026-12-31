local data = game.HttpService:JSONDecode(
	[=[{"RoadWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":3378,"t":6425,"xyz":[-17771.4111328125,-2.0920333862304688,1725.64013671875],"size":[222.947998046875,44.55165481567383,72.01824951171875],"placedSize":[1783.583984375,44.55165481567383,576.14599609375],"area":766426.1392058134,"coverage":47901,"clearance":4.249712944030762,"rim":329,"source":"Terrain","id":"132622281643862"},"RoadWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":6216,"t":4092,"xyz":[-17771.217071533203,-0.7509260177612305,1725.963638305664],"size":[223.38626861572266,45.2138729095459,72.42893600463867],"placedSize":[1787.0901489257812,45.2138729095459,579.4314880371094],"area":766426.1392058134,"coverage":47901,"clearance":4.249712944030762,"rim":329,"source":"Terrain","id":"110276432250788"},"RearCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":3794,"t":7251,"xyz":[-17828.892578125,-0.20441341400146484,1271.9781494140625],"size":[226.400390625,48.2857608795166,76.69155883789062],"placedSize":[1811.203125,48.2857608795166,613.532470703125],"area":766583.2953354269,"coverage":47953,"clearance":7.138653755187988,"rim":335,"source":"Terrain","id":"74082804565055"},"RearCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":24208,"t":14444,"xyz":[-17828.842254638672,1.7965984344482422,1272.2257080078125],"size":[227.35417938232422,50.98778533935547,77.61809539794922],"placedSize":[1818.8334350585938,50.98778533935547,620.9447631835938],"area":766583.2953354269,"coverage":47953,"clearance":7.138653755187988,"rim":335,"source":"Terrain","id":"81250780494774"},"TrackCornCanopy":{"idx":3,"part":"Canopy","crop":"Corn","n":2487,"t":4672,"xyz":[-17634.8203125,9.771512031555176,2278.2188720703125],"size":[197.91943359375,66.24227714538574,66.58358764648438],"placedSize":[1583.35546875,66.24227714538574,532.668701171875],"area":447920.1459133625,"coverage":28003,"clearance":6.3139190673828125,"rim":300,"source":"Terrain","id":"106242633204561"},"TrackCornStalks":{"idx":3,"part":"Stalks","crop":"Corn","n":21460,"t":12820,"xyz":[-17635.033905029297,11.302806854248047,2277.795700073242],"size":[198.94200897216797,68.00486755371094,67.7036247253418],"placedSize":[1591.5360717773438,68.00486755371094,541.6289978027344],"area":447920.1459133625,"coverage":28003,"clearance":6.3139190673828125,"rim":300,"source":"Terrain","id":"92850962765434"}}]=]
)
local old = game.HttpService:JSONDecode(
	[=[{"RearCornStalks":{"id":"81667660464274","xyz":[-17321.941955566406,13.762806713581085,1459.2185363769531],"size":[890.0823974609375,27.2697890996933,992.7150268554688]},"RoadWheatStalks":{"id":"100299065136556","xyz":[-18213.816314697266,-0.9379024505615234,1501.2638702392578],"size":[1047.5945434570312,45.02975082397461,1026.9375915527344]},"RoadWheatCanopy":{"id":"131409065988609","xyz":[-18213.828125,-2.0264892578125,1501.0954895019531],"size":[1043.8515625,44.87257385253906,1025.2352905273438]},"RearCornCanopy":{"id":"77484775177805","xyz":[-17322.2783203125,12.15533983707428,1459.275390625],"size":[886.365234375,25.35485529899597,988.126953125]},"TrackCornCanopy":{"id":"140695171937115","xyz":[-17634.8203125,11.404058456420898,2278.2188720703125],"size":[1583.35546875,65.74737167358398,532.668701171875]},"TrackCornStalks":{"id":"77165369184449","xyz":[-17634.786102294922,12.199040412902832,2278.6100158691406],"size":[1587.1801147460938,68.04489707946777,537.11669921875]}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
local fields = workspace["West Crossing Fields"]
local pair = fields["Leacock Corner"]
local function lookup(d)
	local model = ({ pair["Leacock Wheat"], pair["Leacock Corn"], fields["Black Horse Corn"] })[d.idx]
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

local prepared = {}
local service = game:GetService("AssetService")
for k, d in data do
	validate(d, old[k])
	local uri = "rbxassetid://" .. d.id
	local v = service:CreateMeshPartAsync(
		Content.fromUri(uri),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert(v.MeshId == uri and (v.MeshSize - Vector3.new(unpack(d.size))).Magnitude < 0.01)
	prepared[k] = v
end
for k, d in data do
	validate(d, old[k])
end
game.ChangeHistoryService:SetWaypoint("Before lengthwise Leacock rows and rail corn")
for k, d in data do
	local v = lookup(d)
	v:ApplyMesh(prepared[k])
	prepared[k]:Destroy()
	v.Size = Vector3.new(unpack(d.placedSize))
	v.CFrame = CFrame.new(unpack(d.xyz))
	v.DoubleSided = true
	v.CanCollide = false
	v.CanTouch = false
	v.CanQuery = false
	v:SetAttribute("Triangles", d.t)
	v:SetAttribute("FieldAssetURI", v.MeshId)
	v:SetAttribute("Source", "Leacock Rows.blend")
end
pair:SetAttribute("Source", "Leacock Rows.blend")
game.ChangeHistoryService:SetWaypoint("Long Leacock rows and smooth trackside corn")
return "Replaced six meshes"
