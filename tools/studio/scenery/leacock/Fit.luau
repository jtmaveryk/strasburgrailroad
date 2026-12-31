local c = CFrame.new(-16986.125, 0, 1937.955) * CFrame.Angles(0, math.rad(-175), 0) * CFrame.new(-159, 0, 0)
local function pt(u, v, h)
	return c * Vector3.new(u, h, -v)
end
local function template()
	for _, p in workspace["Man Made Objects"]:GetDescendants() do
		if p:IsA("Part") and (p.Position - Vector3.new(-18617.0254, -24.749754, 2080.58447)).Magnitude < 0.05 then
			return p
		end
	end
	error("missing source")
end
local md = workspace.Scenery["Leacock Shoe Store"]
local data = game.HttpService:JSONDecode(
	[[{"Homestead":{"c":[130.3574981689453,14.125,-60.27499771118164],"size":[72.64498901367188,38.25,67.04999542236328],"nv":4220,"nt":5224,"id":"77492733045163","old":"112254905641801"},"LeacockStore":{"c":[240.94869232177734,14.850000381469727,-74.69113492965698],"size":[121.42738342285156,39.70000076293945,118.97771549224854],"nv":6336,"nt":6658,"id":"123419672087868","old":"73480139530257"},"Garden":{"c":[239.78750610351562,7.957500457763672,-79.0225019454956],"size":[179.07501220703125,17.915000915527344,123.96500587463379],"nv":1246,"nt":1888,"id":"94084496798797","old":"139851245051651"},"PicketFence":{"c":[165,5.242500066757202,-106],"size":[140.77999877929688,13.275000095367432,74.77999877929688],"nv":3472,"nt":5208,"id":"88138832324522","old":"79612378595027"}}]]
)
local todo = {}
for name, d in data do
	local v = md[name]
	assert(v.MeshId == "rbxassetid://" .. d.old)
	local a = game.AssetService:CreateMeshPartAsync(
		Content.fromUri("rbxassetid://" .. d.id),
		{ CollisionFidelity = Enum.CollisionFidelity.Hull, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	assert((a.Size - Vector3.new(unpack(d.size))).Magnitude < 0.05)
	todo[name] = a
end
for name, d in data do
	local v = md[name]
	v:ApplyMesh(todo[name])
	todo[name]:Destroy()
	v.Size = Vector3.new(unpack(d.size))
	v.CFrame = c * CFrame.new(0, 15.25 - (md:GetAttribute("Lowered") or 0), 0) * CFrame.new(unpack(d.c))
	v:SetAttribute("Triangles", d.nt)
end
for _, q in md["Building collisions"]:GetChildren() do
	local v = c:PointToObjectSpace(q.Position)
	if math.abs(v.X - 249) < 0.2 then
		q.CFrame = q.CFrame + c:VectorToWorldSpace(Vector3.new(-30, 0, -17))
	end
end
for _, q in md:GetChildren() do
	if q:IsA("MeshPart") then
		q:FindFirstChildOfClass("SurfaceAppearance").Color = Color3.fromRGB(210, 211, 209)
	end
end
game.ChangeHistoryService:SetWaypoint("Leacock doors, glazing and garden")
return "updated"
