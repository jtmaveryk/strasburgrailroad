-- Run once on the editable stock library and route. Pair each car's two couplers.
local stock=game.ServerStorage.RailroadStock
local cars,engines,switches=0,0,0
local function mark(part,offset,spacing,phase)
	part:SetAttribute("AxleOffset",part.CFrame:VectorToObjectSpace(offset))
	part:SetAttribute("Wheelbase",spacing)
	part:SetAttribute("JointPhase",phase%53)
	part:AddTag("RailContactAudio")
end
for _,m in stock:GetChildren() do
	local driver=m:FindFirstChild("Drive",true)
	if driver and driver:IsA("VehicleSeat") then
		local motor=driver.Parent:FindFirstChild("GOING",true)
		assert(motor,m.Name)
		mark(motor,Vector3.zero,7,0)
		engines+=1
		continue
	end
	local ends={}
	for _,v in m:GetDescendants() do
		if v.Name~="Connect" or not v:IsA("BasePart") then continue end
		local q=v.Parent
		while q~=stock do
			ends[q]=ends[q] or {}
			table.insert(ends[q],v)
			q=q.Parent
		end
	end
	local axis
	local first=ends[m][1].Position
	local span=0
	for _,v in ends[m] do
		local delta=v.Position-first
		if delta.Magnitude>span then axis=delta.Unit span=delta.Magnitude end
	end
	for group,pair in ends do
		if #pair~=2 or (ends[group.Parent] and #ends[group.Parent]==2) then continue end
		local a,b=pair[1],pair[2]
		local d=b.Position-a.Position
		local offset=d.Unit*math.clamp(d.Magnitude*.14,2,14)
		local spacing=math.clamp(d.Magnitude*.092,2,8.5)
		mark(a,offset,spacing,(a.Position+offset-first):Dot(axis))
		mark(b,-offset,spacing,(b.Position-offset-first):Dot(axis))
		cars+=1
	end
end
for _,v in workspace:GetDescendants() do
	if v:IsA("Model") and v.Name:lower():find("switch") and v:FindFirstChild("N") and v:FindFirstChild("R") then
		local cf,size=v:GetBoundingBox()
		v:SetAttribute("PointFrame",cf)
		v:SetAttribute("PointBounds",size*.5)
		v:AddTag("RailTurnout")
		switches+=1
	end
end
return {cars=cars,engines=engines,switches=switches}
