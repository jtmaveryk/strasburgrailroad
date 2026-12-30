-- Only the trailing approaches on the westbound exit from the engine house.
-- The branching switch at the crossover remains a manual route choice.
local tags=game:GetService("CollectionService")
local mayThrow=require(script.Parent:WaitForChild("TurnoutLock"))
local trains={}
local function watch(o)
	if o:IsDescendantOf(workspace) then trains[o]=true end
end
tags:GetInstanceAddedSignal("V2TenderEnd"):Connect(watch)
tags:GetInstanceRemovedSignal("V2TenderEnd"):Connect(function(o) trains[o]=nil end)
for _,o in tags:GetTagged("V2TenderEnd") do watch(o) end

-- Use the rear coupler's rail alignment before the first wheel reaches
-- the points. X is the start of the moving rail, z is the approach axis.
local routes={
	{name="Shed",points=script.Shed.Value,x=-953,z=-31.95,slope=.108,curve=false},
	{name="Yard",points=script.Yard.Value,x=-1350,z=-36.345,slope=0,curve=false},
	{name="Main",points=script.Main.Value,x=-1555,z=-7.6,slope=-.186,curve=true},
}
for _,r in routes do
	local owner=Instance.new("ObjectValue")
	owner.Name="ReservedBy"
	owner.Parent=r.points
	r.reservation=owner
end
local function speedX(part)
	return part:GetAttribute("RailSpeedX") or part.AssemblyLinearVelocity.X
end
local function approaching(r,endPart,waiting)
	local pos=endPart.Position
	local dx=pos.X-r.x
	if dx<=(if waiting then 0 else 6) or dx>=68 or math.abs(pos.Y-5)>=2
		or math.abs(pos.Z-r.z-r.slope*dx)>=2.4 then return false end
	if not waiting and speedX(endPart)>=-.12 then return false end
	-- A coach ahead of the tender may itself occupy the switch. Its
	-- route must be set manually before that leading car arrives.
	local own=endPart:FindFirstChild("Attachment")
	if own then
		for _,link in own:GetConstraints() do
			if link:IsA("RopeConstraint") and link.Enabled then
				local far=if link.Attachment0==own then link.Attachment1 else link.Attachment0
				if far and far.Parent~=endPart then return false end
			end
		end
	end
	return true
end
local function inbound(r,part)
	if not trains[part] or not part:IsDescendantOf(workspace) or not approaching(r,part,true) then return false end
	local speed=speedX(part)
	if speed>.12 then return false end
	-- Give a stopped approach a moment to restart. A parked tender must
	-- not reserve empty points indefinitely. Occupancy is checked separately.
	if speed<-.12 or part.Position.X-r.x<=6 then r.stoppedAt=nil return true end
	r.stoppedAt=r.stoppedAt or os.clock()
	return os.clock()-r.stoppedAt<2
end
local function setRoute(r,curve)
	r.points.isSwitched.Value=curve
end
local function trainOf(part)
	local root=part
	while root and root.Parent~=workspace do root=root.Parent end
	if root and root:IsA("Model") and root:GetAttribute("EngineerV2") then return root end
end
local function clearHold(r,part)
	local train=r.waiting[part]
	if train and train.Parent and train:GetAttribute("YardHold")==r.name then
		train:SetAttribute("YardHold",nil)
	end
	r.waiting[part]=nil
end
local function update(r)
	r.waiting=r.waiting or {}
	for part in r.waiting do
		if not trains[part] or not part:IsDescendantOf(workspace) or speedX(part)>.12 or not approaching(r,part,true) then clearHold(r,part) end
	end
	local points=r.points
	if not points or not points.Parent then return end
	local prompt=points.Button.ProximityPrompt
	if r.owner then
		-- Once the approach ends, keep the lock only through the last
		-- vehicle on the actual rails, using the same test as Click Switch.
		if not inbound(r,r.owner) and not mayThrow(points,"occupied") then
			-- Hand the already lined track to a waiting train without
			-- throwing it back and immediately lining it a second time.
			local nextPart
			for part in r.waiting do
				if not nextPart or part.Position.X<nextPart.Position.X then nextPart=part end
			end
			if nextPart and points.isSwitched.Value==r.curve then
				clearHold(r,nextPart)
				r.owner,r.stoppedAt=nextPart,nil
				r.reservation.Value=nextPart
				return
			end
			prompt.Enabled=r.enabled
			r.owner,r.stoppedAt=nil,nil
			r.reservation.Value=nil
			if points.isSwitched.Value==r.curve and r.restore~=r.curve and mayThrow(points) then
				setRoute(r,r.restore)
			end
		end
	end
	for part in trains do
		local waiting=r.waiting[part]
		if r.owner==part or not approaching(r,part,waiting) then continue end
		local train=waiting or trainOf(part)
		-- Never throw under other stock. Hold full service until clear,
		-- even if the waiting engine has already come to a stand.
		if r.owner or not mayThrow(points,"available") then
			if train and not waiting then
				r.waiting[part]=train
				train:SetAttribute("YardHold",r.name)
			end
			continue
		end
		clearHold(r,part)
		r.owner,r.enabled,r.restore=part,prompt.Enabled,points.isSwitched.Value
		r.reservation.Value=part
		prompt.Enabled=false
		if r.restore~=r.curve then setRoute(r,r.curve) end
		return
	end
end
while true do
	for _,r in routes do update(r) end
	task.wait(.10)
end
