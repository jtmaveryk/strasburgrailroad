local data = game.HttpService:JSONDecode(
	[=[{"LagoonWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":4323,"t":8330,"xyz":[-19350.2236328125,-24.571847915649414,1742.1197509765625],"size":[157.481689453125,30.58559799194336,93.87808227539062],"placedSize":[1259.853515625,30.58559799194336,751.024658203125],"area":528518.3942775279,"coverage":33027,"clearance":4.140703201293945,"rim":314,"source":"Terrain","id":"104206227409212"},"LagoonWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":5050,"t":3464,"xyz":[-19349.55615234375,-23.16759729385376,1742.1597290039062],"size":[157.88137817382812,31.37409496307373,94.3422622680664],"placedSize":[1263.051025390625,31.37409496307373,754.7380981445312],"area":528518.3942775279,"coverage":33027,"clearance":4.140703201293945,"rim":314,"source":"Terrain","id":"75781524318048"},"RailWheatCanopy":{"idx":2,"part":"Canopy","crop":"Wheat","n":2659,"t":5121,"xyz":[-18946.6240234375,-1.3394832611083984,2736.9676513671875],"size":[116.555419921875,39.84122848510742,58.037322998046875],"placedSize":[932.443359375,39.84122848510742,464.298583984375],"area":227649.54977989197,"coverage":14231,"clearance":4.212996482849121,"rim":195,"source":"Terrain","id":"87780793784037"},"RailWheatStalks":{"idx":2,"part":"Stalks","crop":"Wheat","n":3336,"t":2250,"xyz":[-18946.408142089844,-0.009143829345703125,2737.012725830078],"size":[116.90841674804688,40.481910705566406,58.483497619628906],"placedSize":[935.267333984375,40.481910705566406,467.86798095703125],"area":227649.54977989197,"coverage":14231,"clearance":4.212996482849121,"rim":195,"source":"Terrain","id":"121586479410457"},"LaneCornCanopy":{"idx":3,"part":"Canopy","crop":"Corn","n":2253,"t":4293,"xyz":[-19060.3994140625,-6.331020355224609,2364.3284912109375],"size":[135.643310546875,34.16807556152344,51.586029052734375],"placedSize":[1085.146484375,34.16807556152344,412.688232421875],"area":291284.2842288017,"coverage":18212,"clearance":7.270549774169922,"rim":211,"source":"Terrain","id":"106631302497215"},"LaneCornStalks":{"idx":3,"part":"Stalks","crop":"Corn","n":15268,"t":9110,"xyz":[-19060.13247680664,-3.9275665283203125,2364.142906188965],"size":[136.6367416381836,37.674983978271484,52.60355186462402],"placedSize":[1093.0939331054688,37.674983978271484,420.8284149169922],"area":291284.2842288017,"coverage":18212,"clearance":7.270549774169922,"rim":211,"source":"Terrain","id":"133859138471473"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
local fields = workspace["West Crossing Fields"]
local pair = fields["Bridge Lane Fields"]
local function lookup(d)
	local model = ({ pair["Lagoon Wheat"], pair["Rail Wheat"], pair["Lane Corn"] })[d.idx]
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
