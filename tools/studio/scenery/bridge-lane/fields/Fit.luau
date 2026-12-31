local commit = true
local data = game.HttpService:JSONDecode(
	[=[{"LagoonWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":4323,"t":8330,"xyz":[-19350.2236328125,-24.571847915649414,1742.1197509765625],"size":[157.481689453125,30.58559799194336,93.87808227539062],"placedSize":[1259.853515625,30.58559799194336,751.024658203125],"area":528518.3942775279,"coverage":33027,"clearance":4.140703201293945,"rim":314,"source":"Terrain","id":"104206227409212"},"LagoonWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":5050,"t":3464,"xyz":[-19349.55615234375,-23.16759729385376,1742.1597290039062],"size":[157.88137817382812,31.37409496307373,94.3422622680664],"placedSize":[1263.051025390625,31.37409496307373,754.7380981445312],"area":528518.3942775279,"coverage":33027,"clearance":4.140703201293945,"rim":314,"source":"Terrain","id":"75781524318048"},"RailWheatCanopy":{"idx":2,"part":"Canopy","crop":"Wheat","n":2659,"t":5121,"xyz":[-18946.6240234375,-1.3394832611083984,2736.9676513671875],"size":[116.555419921875,39.84122848510742,58.037322998046875],"placedSize":[932.443359375,39.84122848510742,464.298583984375],"area":227649.54977989197,"coverage":14231,"clearance":4.212996482849121,"rim":195,"source":"Terrain","id":"87780793784037"},"RailWheatStalks":{"idx":2,"part":"Stalks","crop":"Wheat","n":3336,"t":2250,"xyz":[-18946.408142089844,-0.009143829345703125,2737.012725830078],"size":[116.90841674804688,40.481910705566406,58.483497619628906],"placedSize":[935.267333984375,40.481910705566406,467.86798095703125],"area":227649.54977989197,"coverage":14231,"clearance":4.212996482849121,"rim":195,"source":"Terrain","id":"121586479410457"},"LaneCornCanopy":{"idx":3,"part":"Canopy","crop":"Corn","n":2253,"t":4293,"xyz":[-19060.3994140625,-6.331020355224609,2364.3284912109375],"size":[135.643310546875,34.16807556152344,51.586029052734375],"placedSize":[1085.146484375,34.16807556152344,412.688232421875],"area":291284.2842288017,"coverage":18212,"clearance":7.270549774169922,"rim":211,"source":"Terrain","id":"106631302497215"},"LaneCornStalks":{"idx":3,"part":"Stalks","crop":"Corn","n":15268,"t":9110,"xyz":[-19060.13247680664,-3.9275665283203125,2364.142906188965],"size":[136.6367416381836,37.674983978271484,52.60355186462402],"placedSize":[1093.0939331054688,37.674983978271484,420.8284149169922],"area":291284.2842288017,"coverage":18212,"clearance":7.270549774169922,"rim":211,"source":"Terrain","id":"133859138471473"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game.RunService:IsRunning())
local fields = workspace["West Crossing Fields"]
local pair = fields["Leacock Corner"]
local farm = workspace.Scenery["Bridge Lane | Dairy Farm"]
assert(farm:FindFirstChild("BridgeLagoon"))
local fieldName = "Bridge Lane Fields"
assert(not fields:FindFirstChild(fieldName))
local container = Instance.new("Model")
container.Name = fieldName
container:SetAttribute("Source", "Bridge Lane Fields.blend")
local plots = {}
for i, k in { "Lagoon Wheat", "Rail Wheat", "Lane Corn" } do
	local plot = Instance.new("Model")
	plot.Name = k
	plot:SetAttribute("Crop", i == 3 and "Corn" or "Wheat")
	plot.Parent = container
	plots[i] = plot
end
local total = 0
for k, d in data do
	local original = pair["Leacock " .. d.crop][d.part]
	assert(original.Anchored and original:FindFirstChildOfClass("SurfaceAppearance"))
	local uri = "rbxassetid://" .. d.id
	local v = game.AssetService:CreateMeshPartAsync(
		Content.fromUri(uri),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert(v.MeshId == uri and (v.MeshSize - Vector3.new(unpack(d.size))).Magnitude < 0.01)
	local p = original:Clone()
	p:ApplyMesh(v)
	v:Destroy()
	p.Size = Vector3.new(unpack(d.placedSize))
	p.CFrame = CFrame.new(unpack(d.xyz))
	p.DoubleSided = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Anchored = true
	assert(p.RenderFidelity == Enum.RenderFidelity.Precise)
	assert((p.Size - Vector3.new(unpack(d.placedSize))).Magnitude < 0.02 and p.MeshId == uri)
	p:SetAttribute("Triangles", d.t)
	p:SetAttribute("FieldAssetURI", uri)
	p:SetAttribute("Source", "Bridge Lane Fields.blend")
	p.Parent = plots[d.idx]
	total += d.t
end
for _, plot in plots do
	assert(plot:FindFirstChild("Canopy") and plot:FindFirstChild("Stalks"))
end
container:SetAttribute("TriangleCount", total)
if commit then
	container.Parent = fields
	game.ChangeHistoryService:SetWaypoint("Bridge Lane | lagoon wheat, roadside corn and rail wheat")
else
	container:Destroy()
end
return tostring(commit) .. " | " .. total .. " triangles"
