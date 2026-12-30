-- Only Rail Drive stock is tagged. Regular couplers stay entirely server-side.
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local release=game:GetService("ReplicatedStorage"):WaitForChild("UncoupleStock")
local head=script:WaitForChild("Head")
local jaw=script:WaitForChild("Knuckle")
-- AAR Type E, using 6.4 studs per 56.5 inches of track gauge.
-- The casting is 2.02 studs wide and its working knuckle face is 1.276 high.
-- Keep the horizontal plane uniform so the hinge and swept hook still agree.
local studsPerInch=6.4/56.5
local plan=(14+17/64)*studsPerInch/2.02
local casting=Vector3.new(plan,11*studsPerInch/1.276,plan)
local ports,near,partners={},{},{}
local moving,frames={},{}
local function restore(t)
	if t.parts then t.parts:Destroy() end
	t.parts=nil
end
local function register(port)
	if port:IsDescendantOf(workspace) then ports[port]={} end
end
local function remove(port)
	local t=ports[port]
	if t then restore(t) end
	ports[port],near[port]=nil,nil
end
tags:GetInstanceAddedSignal("MovingCoupler"):Connect(register)
tags:GetInstanceRemovedSignal("MovingCoupler"):Connect(remove)
for _,port in tags:GetTagged("MovingCoupler") do register(port) end

local function mount(port,t)
	local anchor=port:FindFirstChild("Attachment")
	local click=port:FindFirstChildOfClass("ClickDetector")
	if not anchor or not click or not t.rope then return end
	local size=casting*(port:GetAttribute("CastingScale") or 1)
	t.stowed=port:GetAttribute("KnuckleStowed")
	if t.stowed then
		local ref=port:FindFirstChild("KnuckleRack")
		local rack=ref and ref.Value
		if not rack then return end
		-- The loose assembly hangs jaw-down. Fit the shank to the rack
		-- between the original pin and the bottom of the spare.
		local tip=jaw.Size.Z*.5-jaw:GetAttribute("Offset").Z
		local length=rack:GetAttribute("Length")
		local tail=head.Size.Z*.5+head:GetAttribute("Offset").Z
		size=Vector3.new(size.X,size.Y,length/(tail+tip))
		t.rack=rack
		t.hanging=CFrame.Angles(math.pi,0,0)*CFrame.new(0,0,tip*size.Z-length*.5)
	end
	local scale=size.X
	t.scale=scale
	-- The casting ends at the bearing. Keep the original alignment for
	-- native engines, including their connections to converted stock.
	local root=port.AssemblyRootPart
	local model=root and root.Parent
	local guided=port:GetAttribute("GuidedCoach") or (model and model:GetAttribute("RailCalibration"))
	t.bearing=if guided then (head.Size.Z*.5+head:GetAttribute("Offset").Z)*size.Z+.088*scale else nil
	t.face=port.CFrame:ToObjectSpace(CFrame.lookAt(anchor.WorldPosition,anchor.WorldPosition+port.CFrame.ZVector*math.sign(anchor.Position.Z)))
	t.pivot=CFrame.new(.61*scale,0,.76*scale)
	t.offset=CFrame.new(head:GetAttribute("Offset")*size)
	t.hook=CFrame.new(jaw:GetAttribute("Offset")*size-Vector3.new(.61*scale,0,.76*scale))
	local parts=Instance.new("Model")
	parts.Name="WorkingCoupler"
	t.head=head:Clone()
	t.jaw=jaw:Clone()
	for _,p in {t.head,t.jaw} do
		p.Size*=size
		p.CanCollide,p.CanTouch,p.CanQuery=false,false,not t.stowed
		p.Parent=parts
	end
	if not t.stowed then
		local detector=Instance.new("ClickDetector")
		detector.MaxActivationDistance=click.MaxActivationDistance
		detector.MouseClick:Connect(function() if partners[port] then release:FireServer(port) end end)
		detector.Parent=parts
	end
	t.stroke=if partners[port] then 1 else 0
	t.last=nil
	t.parts=parts
end
local function reconcile(eye)
	table.clear(partners)
	for part,t in ports do
		local rope=part:FindFirstChild("RopeConstraint")
		if t.rope~=rope or (t.parts and t.stowed~=nil and t.stowed~=part:GetAttribute("KnuckleStowed")) then
			restore(t)
			t.rope=rope
			near[part]=nil
		end
		local other=rope and rope.Enabled and rope.Attachment1
		if other and other~=rope.Attachment0 and other.Parent and other.Parent~=part then
			partners[part]=other.Parent
			partners[other.Parent]=part
		end
	end
	for part,t in ports do
		local delta=part.Position-eye
		local range=if t.parts then 340 else 300
		if delta:Dot(delta)>range*range or not t.rope then
			if t.parts then restore(t) end
			near[part]=nil
			continue
		end
		if not t.parts then mount(part,t) end
		if not t.parts then continue end
		near[part]=t
	end
end
local function move(obj,cf)
	moving[#moving+1]=obj
	frames[#frames+1]=cf
end
-- Distance between casting datums, outward jaw angle (radians), total
-- lateral offset. Swept against the profiles in AnimatedCoupler.luau.
-- Both heads follow ONE path in reverse on release. Rotating in place
-- would sweep the hook tips through the opposing guard arms.
local path={
	{0.176,0,0},
	{0.2,0.08,-0.065},
	{0.3,0.15,-0.1},
	{0.4,0.2,-0.11},
	{0.5,0.265,-0.11},
	{0.6,0.315,-0.1},
	{0.8,0.37,-0.1},
	{1.45,0.37,0},
}
local function profile(gap)
	for i=2,#path do
		local b=path[i]
		if gap<=b[1] then
			local a=path[i-1]
			local f=(gap-a[1])/(b[1]-a[1])
			return a[2]+(b[2]-a[2])*f,a[3]+(b[3]-a[3])*f
		end
	end
	return .37,0
end
local function draw(part,t,cf,angle)
	if t.last~=cf or t.angle~=angle then
		move(t.head,cf*t.offset)
		move(t.jaw,cf*t.pivot*CFrame.Angles(0,-angle,0)*t.hook)
		t.last,t.angle=cf,angle
	end
	if not t.parts.Parent then t.parts.Parent=part end
end
local function pair(a,t,b,u,closed,dt)
	local left,right=t.pose,u.pose
	local normal=left.LookVector-right.LookVector
	if normal.Magnitude<1.8 then return false end
	normal=normal.Unit
	local delta=right.Position-left.Position
	local along=delta:Dot(normal)
	if not closed and (along>3.5 or along< -1.5 or (delta-normal*along).Magnitude>2.35) then return false end
	local sum=left.UpVector+right.UpVector
	if normal:Cross(sum).Magnitude<.01 then return false end
	-- A shared stroke keeps both hooks in phase even when one car
	-- streams in late, the frame rate dips or the cut is reversed.
	local stroke=math.min(t.stroke,u.stroke)
	if closed then stroke=math.min(1,stroke+dt/.19)
	else stroke=math.max(0,stroke-dt/.24) end
	t.stroke,u.stroke=stroke,stroke
	local eased=stroke*stroke*(3-2*stroke)
	-- Evaluate the swept path in mesh coordinates. Keep the actual train
	-- spacing and attachment locations in world units.
	local scale=(t.scale+u.scale)*.5
	local gap=.80-(.80-path[1][1])*eased
	if not closed then gap=math.max(gap,along/scale) end
	local angle,offset=profile(gap)
	local mid=(left.Position+right.Position)*.5
	-- Align a locked pair along the line through both shank bearings.
	-- On a tight curve the pilot and coach overhang by different amounts.
	-- Averaging only their headings would carry the tails outside the pockets.
	if t.bearing and u.bearing and eased>0 then
		local l=left.Position-left.LookVector*t.bearing
		local r=right.Position-right.LookVector*u.bearing
		local span=r-l
		if span:Dot(normal)>.5*(t.bearing+u.bearing) then
			local axis=span.Unit
			local center=l+axis*((span.Magnitude+t.bearing-u.bearing)*.5)
			mid=mid:Lerp(center,eased)
			normal=normal:Lerp(axis,eased).Unit
		end
	end
	local shift=CFrame.new(offset*.5*scale,0,gap*.5*scale)
	local face=CFrame.lookAlong(mid,normal,sum)*shift
	local back=CFrame.lookAlong(mid,-normal,sum)*shift
	-- Take up lateral misalignment before either nose reaches the other.
	if not closed and along>1.6 then
		local blend=math.clamp((along-1.6)/1.9,0,1)
		face,back=face:Lerp(left,blend),back:Lerp(right,blend)
	end
	draw(a,t,face,angle)
	draw(b,u,back,angle)
	return true
end

local nextScan=0
local done,free={},{}
run:BindToRenderStep("RailKnuckles",Enum.RenderPriority.Camera.Value-2,function(dt)
	local cam=workspace.CurrentCamera
	if not cam then return end
	local now=os.clock()
	if now>=nextScan then
		reconcile(cam.CFrame.Position)
		nextScan=now+(if next(near) then .04 else .24)
	end
	table.clear(done)
	table.clear(free)
	for part,t in near do
		if t.stowed then
			draw(part,t,t.rack.WorldCFrame*t.hanging,0)
			done[part]=true
			continue
		end
		t.pose=part.CFrame*t.face
		if not partners[part] then free[#free+1]=part end
	end
	for part,t in near do
		local mate=partners[part]
		if not mate or done[part] then continue end
		local other=near[mate]
		if other and pair(part,t,mate,other,true,dt) then
			done[part],done[mate]=true,true
		else
			t.stroke=1
			draw(part,t,t.pose*CFrame.new(0,0,path[1][1]*.5*t.scale),0)
		end
	end
	-- Only uncoupled ends can approach, and only the server can latch them.
	for i,part in free do
		if done[part] then continue end
		local t=near[part]
		for j=i+1,#free do
			local mate=free[j]
			if done[mate] then continue end
			local u=near[mate]
			local delta=u.pose.Position-t.pose.Position
			if delta:Dot(delta)>18 or t.pose.LookVector:Dot(u.pose.LookVector)>-.91 then continue end
			if pair(part,t,mate,u,false,dt) then
				done[part],done[mate]=true,true
				break
			end
		end
		if not done[part] then
			t.stroke=0
			draw(part,t,t.pose,.37)
		end
	end
	if #moving>0 then
		workspace:BulkMoveTo(moving,frames,Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
end)
