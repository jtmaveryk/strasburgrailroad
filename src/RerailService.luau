-- Restore the existing assemblies of spawned stock. A derailed truck can
-- have an entirely different yaw from its body, so a model pivot alone
-- would leave the truck across the rails.
local Track=require(game.ReplicatedStorage:WaitForChild("RerailTrack"))
local Service={}
local units={}
local byPort={}

local function registerUnit(model,unit,ports)
	if #ports~=2 then return end
	local p,q=ports[1],ports[2]
	local center=(p.Position+q.Position)*.5
	local delta=(p.Position-q.Position)*Vector3.new(1,0,1)
	if delta.Magnitude<12 or delta.Magnitude>220 then return end
	local proxy=unit:FindFirstChild("GOING",true)
	if proxy and proxy.CFrame.LookVector:Dot(delta)<0 then delta=-delta end
	local rail=Track.snap(center,delta.Unit)
	-- Some archived coach berths are below the map. Their couplers
	-- still describe the original standard gauge centre and rail height.
	local height=if rail then rail.Position.Y else center.Y-3.8
	if center.Y-height<2.7 or center.Y-height>5.5 then return end
	local base=CFrame.lookAlong(Vector3.new(center.X,height,center.Z),delta.Unit)
	local roots,seats,ends={},{},{}
	for _,part in unit:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		local root=part.AssemblyRootPart or part
		if not roots[root] then roots[root]=base:ToObjectSpace(root.CFrame) end
		if part:IsA("Seat") or part:IsA("VehicleSeat") then table.insert(seats,part) end
	end
	for _,port in ports do
		local own=port:FindFirstChild("Attachment")
		if not own then return end
		ends[own]=-base:PointToObjectSpace(own.WorldPosition).Z
	end
	local data={model=model,unit=unit,proxy=proxy,roots=roots,seats=seats,ends=ends,
		length=delta.Magnitude,front=p,back=q,sign=math.sign(delta:Dot(p.Position-q.Position))}
	units[unit]=data
	for at in ends do byPort[at]=data end
	unit.Destroying:Connect(function()
		units[unit]=nil
		for at in ends do byPort[at]=nil end
	end)
end

-- StockFactory calls this once, after welding and before the first physics step.
function Service.register(model,objects)
	local ports={}
	for _,p in objects do
		if p.Name=="Connect" and p:IsA("BasePart") and p:FindFirstChildOfClass("RopeConstraint") then
			table.insert(ports,p)
		end
	end
	if #ports==2 then registerUnit(model,model,ports) return end
	local groups={}
	for _,port in ports do
		local car=port
		while car and car.Parent~=model do car=car.Parent end
		if car and car:IsA("Model") then
			groups[car]=groups[car] or {}
			table.insert(groups[car],port)
		end
	end
	for car,ends in groups do registerUnit(model,car,ends) end
end

local function findUnit(part)
	while part and part~=workspace do
		if units[part] then return units[part] end
		part=part.Parent
	end
end
local function available(d)
	if not d or d.model.Parent~=workspace or not d.unit:IsDescendantOf(workspace)
		or not d.front.Parent or not d.back.Parent then return "Choose a spawned standard-gauge train" end
	if d.front.Anchored or d.back.Anchored then return "Choose assembled rolling stock" end
	if d.model:GetAttribute("RemoteEngineer") then return "Deselect the Train Remote first" end
	for _,seat in d.seats do
		if seat.Occupant or seat:FindFirstChild("SeatWeld") then return "Have everyone leave the seats first" end
		if seat:GetAttribute("Parking") or (seat:GetAttribute("Regulator") or 0)>0 then return "Close power and let the train stop" end
	end
	if d.front.AssemblyLinearVelocity.Magnitude>2 or d.back.AssemblyLinearVelocity.Magnitude>2 then
		return "Wait for the train to stop"
	end
end

-- Follow both incoming and outgoing coupler ropes. Preserve the selected
-- vehicle's midpoint at the cursor, and the orientation of every connected car.
local function consist(first)
	local list,layout,seen={first},{{length=first.length,offset=0,sign=1}},{[first]=true}
	local i=1
	while i<=#list do
		local d,row=list[i],layout[i]
		row.unit=d.unit
		local reason=available(d)
		if reason then return nil,reason end
		for at,z in d.ends do
			for _,rope in at:GetConstraints() do
				if not rope:IsA("RopeConstraint") or not rope.Enabled then continue end
				local far=if rope.Attachment0==at then rope.Attachment1 else rope.Attachment0
				if not far or far==at then continue end
				local other=byPort[far]
				if not other then return nil,"Uncouple unsupported stock first" end
				if seen[other] then continue end
				local side=math.sign(z)*row.sign
				local sign=-side*math.sign(other.ends[far])
				local pos=row.offset+side*(math.abs(z)+math.abs(other.ends[far])+math.min(.4,rope.Length*.5))
				table.insert(list,other)
				table.insert(layout,{length=other.length,offset=pos,sign=sign})
				seen[other]=true
			end
		end
		i+=1
	end
	return list,layout
end
function Service.select(part)
	if typeof(part)~="Instance" or not part:IsA("BasePart") then return nil,"Click a locomotive, tender or car" end
	local d=findUnit(part)
	local reason=available(d)
	if reason then return nil,reason end
	local list,layout=consist(d)
	if not list then return nil,layout end
	local heading=(d.front.Position-d.back.Position)*d.sign
	if heading.Magnitude<1 then return nil,"Couplers are too close together" end
	return {unit=d.unit,list=list,layout=layout,heading=heading.Unit}
end

function Service.place(selection,point,flip)
	local list,layout=consist(selection.list[1])
	if not list then return false,layout end
	if #list~=#selection.list then return false,"Couplings changed. Select again." end
	for i,d in list do
		local old=selection.layout[i]
		if d~=selection.list[i] or old.sign~=layout[i].sign or old.offset~=layout[i].offset then
			return false,"Couplings changed. Select again."
		end
	end
	local frames,reason=Track.plan(point,selection.heading,layout,flip)
	if not frames then return false,reason end
	local blocked=Track.obstruction(frames,layout)
	if blocked then return false,blocked end
	local moves={}
	local touched={}
	for i,d in list do
		for source,rest in d.roots do
			if not source:IsDescendantOf(d.unit) then return false,"Stock has missing parts" end
			local root=source.AssemblyRootPart
			if not root or root.Anchored or not root:IsDescendantOf(d.unit) then return false,"Stock is still assembling or attached elsewhere" end
			if not touched[root] then
				touched[root]=true
				local delta=source.CFrame:ToObjectSpace(root.CFrame)
				table.insert(moves,{root=root,goal=frames[i]*CFrame.new(0,.08,0)*rest*delta})
			end
		end
	end
	-- No yields between final validation and moving all car bodies and axles.
	for _,move in moves do
		local root=move.root
		if root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end
	end
	for _,move in moves do
		local root=move.root
		root.CFrame=move.goal
		root.AssemblyLinearVelocity=Vector3.zero
		root.AssemblyAngularVelocity=Vector3.zero
	end
	task.delay(.6,function()
		for _,move in moves do
			local root=move.root
			if root:IsDescendantOf(workspace) and root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
		end
	end)
	return true,"Rerailed  •  "..selection.unit.Name
end
return Service