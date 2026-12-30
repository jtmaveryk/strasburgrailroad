-- The complete turnout is stored inside the atomic model. Route meshes
-- stay in place for stock collision, occupancy checks and path finding.
local tags=game:GetService("CollectionService")
local run=game:GetService("RunService")
local bound={}
local highlights
local duration=.5
local function route(m,state)
	if state:IsA("BoolValue") then return if state.Value then m.R else m.N end
	return ({m.Aa,m.Ba,m.Ca})[state.Value]
end
local function angle(name)
	return ({N=0,R=90,Aa=45,Ba=-45,Ca=0})[name]
end
local function lever(name)
	-- The triangular handle is canted ~3.7 degrees above horizontal at rest.
	-- Mirror that angle on the other stop. The center detent is upright.
	return ({N=0,R=1,Aa=1,Ba=0,Ca=.5})[name]
end
local function stand(t,degrees)
	local spin=CFrame.Angles(0,math.rad(degrees),0)
	local swing=t.axle*CFrame.Angles(math.rad(172.6)*t.lever,0,0)*t.axle:Inverse()
	for _,ref in t.refs do
		local p=ref.Value
		local home=ref:GetAttribute("Home")
		if not p or not home then continue end
		if ref.Name=="Handle" then
			p.CFrame=swing*home
		else
			p.CFrame=CFrame.new(t.pivot)*spin*CFrame.new(home.Position-t.pivot)*home.Rotation
		end
	end
end

local function offset(t,b)
	local closed=b.group.Name==t.route.Name
	if b.group.Name=="Ca" and t.route.Name~="Ca" then
		closed=b.side==(if t.route.Name=="Aa" then 1 else -1)
	end
	return if closed then 0 else b.swing
end

local function fitLink(part,a,z)
	part.Size=Vector3.new(.22,.15,(z-a).Magnitude)
	part.CFrame=CFrame.lookAt((a+z)*.5,z)
end

local function pose(t,f,progress)
	t.angle=t.from+(t.goal-t.from)*f
	t.lever=t.leverFrom+(t.leverGoal-t.leverFrom)*f
	stand(t,t.angle)
	if highlights then highlights.pose(t.model,t.lever,progress) end
	for _,b in t.blades do
		b.travel=b.from+(b.goal-b.from)*f
		b.frame=b.pivot*CFrame.Angles(0,b.travel,0)
		for _,piece in b.parts do piece.part.CFrame=b.frame*piece.localFrame end
	end
	for _,r in t.rods do
		local a=r.left.frame*r.a+r.shift
		local z=r.right.frame*r.z+r.shift
		r.part.CFrame=CFrame.lookAt((a+z)*.5,z)
		r.part.Size=Vector3.new(.19,.12,(z-a).Magnitude)
		if r.throw then
			local joint=(a+z)*.5+r.reach
			fitLink(r.throw,if r.onRight then z else a,joint)
			fitLink(r.link,joint,r.pin)
			r.joint.Position=joint
		end
	end
end

local function sound(node,name,first,last,gain)
	local v=Instance.new("Sound")
	v.Name=name
	v.SoundId="rbxassetid://6342656596"
	v.PlaybackRegionsEnabled=true
	v.PlaybackRegion=NumberRange.new(first,last)
	v.RollOffMode=Enum.RollOffMode.InverseTapered
	v.RollOffMinDistance,v.RollOffMaxDistance=14,145
	v.Volume=gain
	v.Parent=node
	return v
end
local function play(v,skip)
	if not v.IsLoaded then return end
	local r=v.PlaybackRegion
	if skip>=r.Max-r.Min then return end
	v.TimePosition=r.Min+skip
	v:Play()
end

local function change(t,nextRoute,initial)
	if not nextRoute or nextRoute==t.route then return end
	if t.step then t.step:Disconnect() t.step=nil end
	t.route=nextRoute
	t.goal=angle(nextRoute.Name)
	t.leverGoal=lever(nextRoute.Name)
	t.leverFrom=t.lever or t.leverGoal
	t.from=t.angle or t.goal
	for _,b in t.blades do
		b.goal=offset(t,b)
		b.from=b.travel or b.goal
	end
	local camera=workspace.CurrentCamera
	local visibleRoute=highlights and highlights.state(t.model)
	if initial or not camera or ((camera.CFrame.Position-t.center).Magnitude>650 and not visibleRoute) then
		t.model:SetAttribute("PointsMoving",nil)
		pose(t,1)
		return
	end
	t.model:SetAttribute("PointsMoving",true)
	t.slide:Stop()
	t.latch:Stop()
	play(t.slide,0)
	-- The second clip's strike peaks at 2.10 s, 60 ms after its cue.
	local start=os.clock()
	local latched=false
	t.step=run.PreRender:Connect(function()
		local elapsed=os.clock()-start
		if not latched and elapsed>=duration-.06 then
			latched=true
			play(t.latch,math.min(.06,elapsed-(duration-.06)))
		end
		local progress=math.clamp((elapsed-.035)/(duration-.035),0,1)
		pose(t,.5-.5*math.cos(math.pi*progress),progress)
		if elapsed>=duration then t.step:Disconnect() t.step=nil t.model:SetAttribute("PointsMoving",nil) end
	end)
end

local function attach(m)
	if bound[m] or not m:IsDescendantOf(workspace) then return end
	local state=m:FindFirstChild("isSwitched") or m:FindFirstChild("State")
	local folder=m:FindFirstChild("StandTargets")
	if not state or not folder then return end
	local button=m:FindFirstChild("Button") or m.Show
	local iron=m:FindFirstChild("Turnout points")
	if not iron then return end
	local center=iron:GetAttribute("Center")
	local t={model=m,refs=folder:GetChildren(),pivot=folder:GetAttribute("TargetAxis"),axle=folder:GetAttribute("HandleAxle"),blades={},rods={},center=center,links={}}
	local pairs={Center={},Outer={}}
	for _,g in iron:GetChildren() do
		if g.Name=="Frog" or not g:IsA("Model") then continue end
		for _,blade in g:GetChildren() do
			local pivot=blade:GetAttribute("Closed")
			if not pivot then continue end
			local b={model=blade,pivot=pivot,side=blade:GetAttribute("Side"),swing=blade:GetAttribute("Swing"),group=g}
			b.parts={}
			for _,part in blade:GetChildren() do
				table.insert(b.parts,{part=part,localFrame=part:GetAttribute("AtHeel")})
			end
			local pair=if g.Name=="Ca" then pairs.Center else pairs.Outer
			pair[b.side]=b
			table.insert(t.blades,b)
		end
	end
	for _,rod in iron:GetChildren() do
		if rod.Name~="Switch rod" then continue end
		local key=rod:GetAttribute("Pair")
		local pin=rod:GetAttribute("Lug")
		local a,z=pairs[key][1],pairs[key][-1]
		table.insert(t.rods,{part=rod,left=a,right=z,a=a.model:GetAttribute(pin),z=z.model:GetAttribute(pin),
			shift=if key=="Center" then Vector3.yAxis*.14 else Vector3.zero})
		if key=="Outer" and pin=="Lug1" then
			local r=t.rods[#t.rods]
			r.throw,r.link,r.joint=iron["Throw rod"],iron["Stand link"],iron["Link pin"]
			r.reach,r.pin,r.onRight=r.throw:GetAttribute("Reach"),r.throw:GetAttribute("StandPin"),r.throw:GetAttribute("OnRight")
		end
	end
	for _,v in m:GetDescendants() do
		if v.Name=="MeshRail" and v:IsA("BasePart") then v.LocalTransparencyModifier=1 end
	end
	local node=Instance.new("Attachment")
	node.Name="Point motor"
	node.Position=button.CFrame:PointToObjectSpace(center)
	node.Parent=button
	t.node=node
	t.slide=sound(node,"Point throw",0,.465,.22)
	t.latch=sound(node,"Point seat",2.04,2.31,.245)
	bound[m]=t
	change(t,route(m,state),true)
	for _,ref in t.refs do
		table.insert(t.links,ref.Changed:Connect(function() stand(t,t.angle) end))
	end
	table.insert(t.links,state.Changed:Connect(function() change(t,route(m,state)) end))
end
tags:GetInstanceAddedSignal("RemoteTurnout"):Connect(attach)
tags:GetInstanceRemovedSignal("RemoteTurnout"):Connect(function(m)
	local t=bound[m]
	if not t then return end
	for _,link in t.links do link:Disconnect() end
	if t.step then t.step:Disconnect() end
	t.node:Destroy()
	bound[m]=nil
end)
for _,m in tags:GetTagged("RemoteTurnout") do attach(m) end

-- Listen for the trackside prompts even when Track Switch is not equipped.
highlights=require(script.Parent:WaitForChild("SwitchHighlights"))
highlights.bindLever(function(model)
	local turnout=bound[model]
	return turnout and turnout.lever
end)
