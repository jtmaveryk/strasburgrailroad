local data = game.HttpService:JSONDecode(
	[=[{"RailBendWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":4174,"t":7928,"yaw":30,"xyz":[-19826.987818606318,-3.4951772689819336,3430.2993796569717],"size":[171.77079099221197,37.48852729797363,223.68596741624918],"placedSize":[1374.1663279376958,37.48852729797363,1789.4877393299935],"area":379594.5679207444,"coverage":23710,"clearance":3.9148874282836914,"rim":418,"source":"Terrain","id":"105713689084821"},"RailBendWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":7254,"t":4878,"yaw":30,"xyz":[-19826.551519285073,-1.6837844848632812,3430.564698391176],"size":[172.29544815869144,39.09131622314453,224.1594052277296],"placedSize":[1378.3635852695315,39.09131622314453,1793.2752418218367],"area":379594.5679207444,"coverage":23710,"clearance":3.9148874282836914,"rim":418,"source":"Terrain","id":"120141857633243"},"TerraceCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":3557,"t":6728,"yaw":30,"xyz":[-19991.074545589025,-6.506242275238037,3456.7306289810426],"size":[161.17794611291674,40.88498783111572,227.5471335995276],"placedSize":[1289.423568903334,40.88498783111572,1820.3770687962208],"area":467192.7210755944,"coverage":29181,"clearance":7.081496000289917,"rim":384,"source":"Terrain","id":"70734672955815"},"TerraceCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":24722,"t":14886,"yaw":30,"xyz":[-19990.11256753258,-4.255643844604492,3457.0114306501487],"size":[162.17365635678726,44.086185455322266,228.33081402648278],"placedSize":[1297.389250854298,44.086185455322266,1826.6465122118623],"area":467192.7210755944,"coverage":29181,"clearance":7.081496000289917,"rim":384,"source":"Terrain","id":"131936469213659"},"PondRidgeWheatCanopy":{"idx":3,"part":"Canopy","crop":"Wheat","n":4312,"t":8267,"yaw":30,"xyz":[-20168.950031868942,-13.966176748275757,3517.807243887013],"size":[142.17183051994445,33.531967639923096,224.28546345114842],"placedSize":[1137.3746441595556,33.531967639923096,1794.2837076091873],"area":471574.4647217393,"coverage":29477,"clearance":4.275043964385986,"rim":355,"source":"Terrain","id":"82997718276949"},"PondRidgeWheatStalks":{"idx":3,"part":"Stalks","crop":"Wheat","n":6484,"t":4304,"yaw":30,"xyz":[-20168.656700842996,-12.57565975189209,3517.7093496990196],"size":[142.5586031524079,34.29300498962402,224.72513146865035],"placedSize":[1140.4688252192632,34.29300498962402,1797.8010517492028],"area":471574.4647217393,"coverage":29477,"clearance":4.275043964385986,"rim":355,"source":"Terrain","id":"74389107492281"},"CreekCornCanopy":{"idx":4,"part":"Canopy","crop":"Corn","n":3470,"t":6585,"yaw":0,"xyz":[-20550.599609375,-20.083927750587463,3620.70068359375],"size":[74.5498046875,36.67154574394226,239.412109375],"placedSize":[596.3984375,36.67154574394226,1915.296875],"area":514953.5070796013,"coverage":32185,"clearance":7.2878570556640625,"rim":353,"source":"Terrain","id":"114282315160418"},"CreekCornStalks":{"idx":4,"part":"Stalks","crop":"Corn","n":23270,"t":13984,"yaw":0,"xyz":[-20550.59927368164,-17.87748646736145,3620.5392150878906],"size":[75.5600357055664,39.784425258636475,240.1515884399414],"placedSize":[604.4802856445312,39.784425258636475,1921.2127075195312],"area":514953.5070796013,"coverage":32185,"clearance":7.2878570556640625,"rim":353,"source":"Terrain","id":"112451316154414"},"DairyWheatCanopy":{"idx":5,"part":"Canopy","crop":"Wheat","n":3457,"t":6545,"yaw":0,"xyz":[-20471.04296875,-30.83780288696289,2448.630615234375],"size":[121.7138671875,19.131439208984375,163.5555419921875],"placedSize":[973.7109375,19.131439208984375,1308.4443359375],"area":542413.4168564677,"coverage":33904,"clearance":4.140825271606445,"rim":367,"source":"Terrain","id":"106939359939942"},"DairyWheatStalks":{"idx":5,"part":"Stalks","crop":"Wheat","n":6008,"t":4102,"yaw":0,"xyz":[-20471.20376586914,-29.439775466918945,2449.0293579101562],"size":[122.1370620727539,19.907489776611328,163.93235778808594],"placedSize":[977.0964965820312,19.907489776611328,1311.4588623046875],"area":542413.4168564677,"coverage":33904,"clearance":4.140825271606445,"rim":367,"source":"Terrain","id":"103560583184715"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190)
local fields = workspace["West Crossing Fields"]
local pair = fields["Red Roof Fields"]
local function lookup(d)
	local model = ({
		pair["Rail Bend Wheat"],
		pair["Terrace Corn"],
		pair["Pond Ridge Wheat"],
		pair["Creek Corn"],
		pair["Dairy Wheat"],
	})[d.idx]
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
