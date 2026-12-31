local commit = false
local data = game.HttpService:JSONDecode(
	[=[{"YardWheatCanopy":{"idx":1,"part":"Canopy","crop":"Wheat","n":4232,"t":8047,"yaw":0,"xyz":[-19028.1806640625,23.4666109085083,5960.59033203125],"size":[150.828857421875,28.65387535095215,246.3236083984375],"placedSize":[1206.630859375,28.65387535095215,1970.5888671875],"area":637206.0860366821,"coverage":39829,"clearance":4.278324127197266,"rim":415,"source":"Terrain","id":"71656534001993"},"YardWheatStalks":{"idx":1,"part":"Stalks","crop":"Wheat","n":7612,"t":5048,"yaw":0,"xyz":[-19028.395385742188,24.881715774536133,5960.053131103516],"size":[151.31436157226562,29.46408462524414,246.6329116821289],"placedSize":[1210.514892578125,29.46408462524414,1973.0632934570312],"area":637206.0860366821,"coverage":39829,"clearance":4.278324127197266,"rim":415,"source":"Terrain","id":"134961709479052"},"YardCornCanopy":{"idx":2,"part":"Canopy","crop":"Corn","n":2993,"t":5619,"yaw":0,"xyz":[-18685.8740234375,33.22528076171875,5946.893310546875],"size":[131.471435546875,29.916587829589844,249.01373291015625],"placedSize":[1051.771484375,29.916587829589844,1992.10986328125],"area":637197.703347683,"coverage":39819,"clearance":7.291118621826172,"rim":365,"source":"Terrain","id":"120921290888766"},"YardCornStalks":{"idx":2,"part":"Stalks","crop":"Corn","n":24604,"t":14746,"yaw":0,"xyz":[-18686.304718017578,35.85111713409424,5946.636444091797],"size":[132.4496841430664,33.86826133728027,250.00411224365234],"placedSize":[1059.5974731445312,33.86826133728027,2000.0328979492188],"area":637197.703347683,"coverage":39819,"clearance":7.291118621826172,"rim":365,"source":"Terrain","id":"73864646466010"}}]=]
)
assert(game.PlaceId == 5690559708 and game.CreatorId == 445190 and not game.RunService:IsRunning())
local fields = workspace["West Crossing Fields"]
local pair = fields["Leacock Corner"]
local fieldName = "Rail Yard Fields"
assert(not fields:FindFirstChild(fieldName))
local container = Instance.new("Model")
container.Name = fieldName
container:SetAttribute("Source", "Rail Yard Fields.blend")
local plots = {}
for i, k in { "Yard Wheat", "Yard Corn" } do
	local plot = Instance.new("Model")
	plot.Name = k
	plot:SetAttribute("Crop", k:find("Corn") and "Corn" or "Wheat")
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
	p.CFrame = CFrame.new(unpack(d.xyz)) * CFrame.Angles(0, math.rad(d.yaw), 0)
	p.DoubleSided = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Anchored = true
	assert(p.RenderFidelity == Enum.RenderFidelity.Precise)
	assert((p.Size - Vector3.new(unpack(d.placedSize))).Magnitude < 0.02 and p.MeshId == uri)
	p:SetAttribute("Triangles", d.t)
	p:SetAttribute("FieldAssetURI", uri)
	p:SetAttribute("Source", "Rail Yard Fields.blend")
	p.Parent = plots[d.idx]
	if d.part == "Canopy" then
		plots[d.idx]:SetAttribute("PlantedSquareStuds", d.area)
	end
	total += d.t
end
for _, plot in plots do
	assert(plot:FindFirstChild("Canopy") and plot:FindFirstChild("Stalks"))
end
container:SetAttribute("TriangleCount", total)
if commit then
	container.Parent = fields
	game.ChangeHistoryService:SetWaypoint("Rail Yard Fields | equal wheat and corn plots")
else
	container:Destroy()
end
return tostring(commit) .. " | " .. total .. " triangles"
