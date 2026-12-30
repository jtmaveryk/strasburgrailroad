-- Coordinate frames are based on the centers of the actual wheel treads.
local store=game.ServerStorage
local coaches={}
for _,k in {"Hourly","Half","prr","atsf","powhatan","cinder"} do
	local rd=store["RailCoach_"..k].Model.Value
	coaches[rd]=true
	for _,r in workspace.Spawners["Coach Spawner"]:GetDescendants() do
		if r.Name=="Model" and r.Parent.Name==k and r:IsA("ObjectValue") then coaches[r.Value]=true end
	end
end
local results={}
local function survey(unit,tender)
	local trucks,ends,axles,visible={},{},{},{}
	for _,o in unit:GetDescendants() do
		if o:IsA("Model") and (o.Name=="Truck" or (o.Name=="Model" and o.Parent:GetAttribute("StockWeldRecipe"))) then
			table.insert(trucks,o)
		elseif o:IsA("BasePart") then
			if o.Name=="Connect" then table.insert(ends,o) end
			if o:IsA("Part") and o.CanCollide and o.Shape==Enum.PartType.Cylinder and o.Size.Y>2 and o.Size.X>.3 and math.abs(o.CFrame.RightVector.Z)>.95 then
				local ax
				for _,g in axles do if math.abs(g.x-o.Position.X)<.35 then ax=g break end end
				if not ax then ax={x=o.Position.X,pos=Vector3.zero,n=0,r=o.Size.Y*.5,parts={}} table.insert(axles,ax) end
				ax.pos+=o.Position ax.n+=1
			elseif o.Transparency<1 and (o.Name=="Coach Axle" or o.Name=="Tender Wheel" or o.Name=="Tire and Flange" or o.Name=="Axle" or (o:IsA("UnionOperation") and o.Size.X<1.6 and math.abs(o.Size.Y-o.Size.Z)<.05 and o.Size.Y>=3) or (o:IsA("Part") and o.Shape==Enum.PartType.Cylinder and math.abs(o.Size.X-8.8)<.1 and o.Size.Y<1.2)) then
				table.insert(visible,o)
			end
		end
	end
	local function sortX(a,b) return a:GetPivot().X<b:GetPivot().X end
	table.sort(ends,sortX) table.sort(trucks,sortX)
	table.sort(axles,function(a,b) return a.x<b.x end)
	assert(#axles==4 or #axles==6,unit:GetFullName().." axles "..#axles)
	local half=#axles/2
	for _,ax in axles do
		assert(ax.n==2)
		ax.pos/=ax.n
		for _,w in visible do
			local d=w.Position-ax.pos
			if math.abs(d.X)<.4 and math.abs(d.Y)<.22 then table.insert(ax.parts,w) end
		end
		assert(#ax.parts>=1,unit:GetFullName().." no wheel at "..tostring(ax.pos))
	end
	local mid=(axles[1].pos+axles[#axles].pos)*.5
	for i=1,2 do
		local first=(i-1)*half+1
		local last=i*half
		local origin=(axles[first].pos+axles[last].pos)*.5
		local truck=trucks[i]
		local base=if truck then truck:FindFirstChild("Coil Springs") or truck:FindFirstChild("Springs") or truck:FindFirstChild("AHandle") or truck:FindFirstChild("90 Truck V2") or truck:FindFirstChildWhichIsA("BasePart") else ends[i]
		assert(base,unit.Name)
		local frame=CFrame.new(origin-Vector3.yAxis*axles[first].r)
		local delta=Vector3.new(axles[first].pos.X-origin.X,axles[first+1].pos.X-origin.X,axles[last].pos.X-origin.X)
		local data={unit=unit,base=base,truck=truck,frame=frame,offsets=delta,phase=(origin.X%53),count=half,wheels={},mid=mid}
		for k=first,last do table.insert(data.wheels,axles[k]) end
		table.insert(results,data)
	end
end
for model in coaches do
	for _,unit in model:GetChildren() do if unit:IsA("Model") then survey(unit,false) end end
end
survey(store.Rail90Button.Model.Value.Model.Tender,true)
for m in coaches do
	for _,p in m:GetDescendants() do
		if p:HasTag("RailContactAudio") then p:RemoveTag("RailContactAudio") end
	end
end
for _,d in results do
	local base=d.base
	local prior=base:FindFirstChild("WheelTruck")
	if prior then prior:Destroy() end
	local marker=Instance.new("Attachment")
	marker.Name="WheelTruck"
	marker.CFrame=base.CFrame:ToObjectSpace(d.frame)
	marker:SetAttribute("Stations",d.offsets)
	marker:SetAttribute("Axles",d.count)
	marker:SetAttribute("JointPhase",d.phase)
	marker.Parent=base
	if d.truck then
		d.truck:SetAttribute("RailCenter",d.frame.Position)
		d.truck:SetAttribute("RailHalfSpan",(d.offsets.Z-d.offsets.X)*.5)
	end
	for _,ax in d.wheels do
		for _,w in ax.parts do
			local ref=Instance.new("ObjectValue")
			ref.Name="WheelVisual"
			ref.Value=w
			local center=Vector3.new(w.Position.X,w.Position.Y,ax.pos.Z)
			local pivot=CFrame.new(center)
			ref:SetAttribute("Pivot",d.frame:ToObjectSpace(pivot))
			ref:SetAttribute("Rest",pivot:ToObjectSpace(w.CFrame))
			ref:SetAttribute("Radius",ax.r)
			ref.Parent=marker
		end
	end
	marker:AddTag("WheelTruck")
end
