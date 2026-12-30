-- One server controller per shed. West shutters wind up. Timber leaves swing outside.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local House={}

-- The two crew door levers share a spindle.
local function latch(d)
	local action=d.action
	local stroke=0
	if action then
		local elapsed=d.clock-action.started
		if elapsed<.52 then
			local t=math.clamp(math.min(elapsed/.17,(.52-elapsed)/.28),0,1)
			stroke=t*t*(3-2*t)
		else
			d.action=nil
		end
	end
	local lever=d.panels[1].Lever
	lever:PivotTo(d.panels[1]:GetPivot()*lever:GetAttribute("Offset")*R(-math.rad(31)*stroke,0,0))
end

local function pose(d,u)
	local cf,size=d.cf,d.size
	local h,w=size.Y,size.Z
	local gate=d.model.Barrier
	if d.entry then
		-- Mirror the hinges on the opposite end of the shed.
		local turn=d.sign*math.rad(90)*(.5-.5*math.cos(u*math.pi))
		local frame=cf*C(.29*d.sign,0,-w/2)*R(0,turn,0)*C(-.29*d.sign,0,w/2)
		d.panels[1]:PivotTo(frame)
		latch(d)
		gate.CFrame=frame
		gate.CanCollide=u==0 or u==1
		return
	end
	if d.pair then
		local side=d.index*2-3
		local turn=-side*d.sign*math.rad(90)*(.5-.5*math.cos(u*math.pi))
		local frame=cf*C(.29*d.sign,0,side*w/2)*R(0,turn,0)*C(-.29*d.sign,0,-side*w/4)
		d.leaf:PivotTo(frame)
		local edge=d.index==1 and gate or d.model.OtherLeaf
		edge.CFrame=frame
		edge.CanCollide=(u==0 or u==1) and not (d.train and u<1)
		return
	end
	d.model:SetAttribute("TakeUp",u*h*.25)
	-- The slats roll up inside the exterior drum. The bottom shoe and the
	-- collision volume move together, with no panel train above the rafters.
	local curtain=d.panels[1]
	local lift=h*u
	local height=math.max(.05,h-lift)
	local frame=cf*C(0,lift/2,0)
	curtain:PivotTo(frame)
	curtain.Panel.Size=V(.22,height,w-.13)
	curtain.Shoe.CFrame=cf*C(0,lift-h/2+.39,0)
	gate.CanCollide=u<1 and not d.train
	gate.Size=V(size.X,height,w)
	gate.CFrame=frame
end

local function indicate(d)
	local moving=d.u~=d.goal
	local opening=d.goal>d.u
	local state=if moving then (opening and "RISING" or "LOWERING")
		elseif d.u==0 then "SHUT" elseif d.blocked then "HELD" elseif d.u==1 then "OPEN" else "STOPPED"
	local lock=d.blocked
	if d.state==state and d.lock==lock and d.owner==d.operator then return end
	d.lock,d.owner=lock,d.operator
	local public=if (d.entry or d.pair) and moving then (opening and "OPENING" or "CLOSING") else state
	if d.state~=state then
		d.state=state
		if d.pair then
			d.leaf:SetAttribute("State",public)
			local other=d.panels[3-d.index]:GetAttribute("State") or "SHUT"
			d.model:SetAttribute("State",public==other and public or "PARTIAL")
		else
			d.model:SetAttribute("State",public)
		end
		if Run:IsRunning() then
			local b=d.model.Mechanism
			if not d.entry and not d.pair then
				if moving then b.Hoist:Play() else b.Hoist:Stop() end
			end
			if d.started and (not moving or not d.entry) then b.Latch:Play() end
		end
		d.started=true
	end
	for _,c in d.controls do
		if d.entry or d.pair then
			local enabled=not (d.goal==1 and lock) and not (d.pair and moving)
			c.prompt.ActionText=if d.goal==1 then "Close" elseif d.pair then "Push open" else "Open"
			c.prompt.Enabled=enabled
			c.click.MaxActivationDistance=if enabled then c.prompt.MaxActivationDistance else 0
		else
			local usable=if c.goal==1 then d.u<1 else d.u>0 and not lock
			c.prompt.Enabled=if d.operator then c==d.control else (not moving and usable)
		end
	end
end

local function newDoor(m,index)
	local kind=m:GetAttribute("Kind")
	local d={model=m,index=index or 1,pair=m:GetAttribute("Paired"),entry=kind=="Entry",rail=kind=="Rail",cf=m:GetAttribute("Closed"),size=m:GetAttribute("Size"),
		sign=m:GetAttribute("Outward"),controls={},panels={},
		clock=0,u=0,goal=0,blocked=false,train=false,cooldown=0,hold=0,
		duration=if kind=="Entry" then .69 elseif m:GetAttribute("Paired") then (kind=="Rail" and 2.1 or 1.48) else 4.25}
	for _,v in m.Panels:GetChildren() do d.panels[tonumber(v.Name)]=v end
	if d.entry or d.pair then
		d.leaf=d.panels[d.index]
		local grip=d.pair and d.leaf.Push or d.leaf.Lever.Grip
		table.insert(d.controls,{grip=grip,prompt=grip.ProximityPrompt,click=grip.ClickDetector})
	else
		for _,chain in {m.WestChain,m.EastChain} do
			for _,grip in {chain.Open,chain.Close} do
				table.insert(d.controls,{grip=grip,prompt=grip.Pull,goal=if grip==chain.Open then 1 else 0})
			end
		end
	end
	pose(d,0)
	indicate(d)
	return d
end

local function inReach(player,c)
	local char=player and player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	return root and hum and hum.Health>0 and (root.Position-c.grip.Position).Magnitude<=c.prompt.MaxActivationDistance+.5
end

-- Only the operator who started this pull can release it. Unattended loops brake.
local function release(d,player,c)
	if d.operator~=player or d.control~=c or not player then return end
	d.operator,d.control=nil,nil
	d.goal=d.u
	pose(d,d.u)
	indicate(d)
end

local function operate(d,player,c)
	if not c.prompt.Enabled or not inReach(player,c) then return false end
	if not d.entry and not d.pair and (player.Character.HumanoidRootPart.Position.X-d.cf.X)*(c.grip.Position.X-d.cf.X)<=0 then return false end
	if d.pair then
		if d.u~=d.goal or (d.goal==1 and d.blocked) then return false end
		d.goal=1-d.goal
	elseif d.entry then
		if d.clock<d.cooldown or (d.goal==1 and d.blocked) then return false end
		d.cooldown=d.clock+.58
		d.action={started=d.clock}
		d.release=d.clock+.17
		d.goal=1-d.goal
		d.hold=d.clock+4.8
	else
		if d.operator or d.goal~=d.u or c.goal==d.u or (c.goal==0 and d.blocked) then return false end
		d.operator,d.control=player,c
		d.deadline=d.clock+c.prompt.HoldDuration+.2
		d.goal=c.goal
	end
	indicate(d)
	return true
end

local function sample(d,stock,people)
	local w=d.size.Z
	local function hit(x,depth,width,query,z)
		if not query then return nil end
		return workspace:GetPartBoundsInBox(C(d.cf.X+x,9,d.cf.Z+(z or 0)),V(depth,17,width),query)[1]
	end
	local crossing=d.rail and hit(d.pair and d.sign*3 or 0,d.pair and 23 or 17,16,stock)
	local person=if d.pair then hit(d.sign*w/4,w/2+2,w/2+.4,people,(d.index*2-3)*w/4) else hit(d.entry and 2*d.sign or 0,d.entry and 8 or 5.6,w+.45,people)
	d.train=not not crossing
	d.blocked=d.train or person~=nil
	if d.entry then
		if person and (d.u>0 or d.goal==1) then
			d.goal=1
			d.hold=d.clock+2.2
		elseif d.clock>=d.hold then
			d.goal=0
		end
		return
	end
	-- A stationary train in the shed must not undo a manual stop. A moving
	-- approach protects the west road, while both ends protect the sill.
	local lead=d.rail and d.sign<0 and hit(-8,164,11,stock)
	if lead then
		local m=lead
		while m.Parent and m.Parent~=workspace and not m:GetAttribute("StockId") and not m:GetAttribute("TrainId") do m=m.Parent end
		d.approach=m:GetAttribute("RailMoving")==true or math.abs(lead.AssemblyLinearVelocity.X)>.55
	else
		d.approach=false
	end
	d.blocked=d.blocked or d.approach
	if d.train or d.approach or (person and d.goal<d.u) then
		d.operator,d.control=nil,nil
		d.goal=1
	end
end

local function filter(list)
	if #list==0 then return nil end
	local p=OverlapParams.new()
	p.MaxParts=1
	p.IncludeInstances=list
	return p
end
local function filters()
	local stock,people={},{}
	for _,m in workspace:GetChildren() do
		if m:IsA("Model") and (m:GetAttribute("TrainId") or m:GetAttribute("StockId")) then table.insert(stock,m) end
	end
	for _,pl in Players:GetPlayers() do
		if pl.Character then
			-- A tool or accessory hanging over the line isn't a body in the opening.
			for _,part in pl.Character:GetChildren() do
				if part:IsA("BasePart") then table.insert(people,part) end
			end
		end
	end
	return filter(stock),filter(people)
end

-- Follow the existing wall switch without adding the metal shades to its neon list.
local function bindLights(rig,reference)
	if not rig then return end
	if not reference then return end
	local function sync()
		for _,lamp in rig:GetDescendants() do
			if lamp:IsA("Light") then
				lamp.Enabled=reference.Enabled
				lamp.Parent.Material=reference.Enabled and Enum.Material.Neon or Enum.Material.Glass
			end
		end
	end
	reference:GetPropertyChangedSignal("Enabled"):Connect(sync)
	sync()
end

-- A direct walk into the inside face opens only the leaf that was pushed.
local function pushing(d,player)
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	return root and (root.Position.X-d.cf.X)*d.sign<0 and root.AssemblyLinearVelocity.X*d.sign>1
end

function House.start(folder)
	local lights=workspace:FindFirstChild("Lights")
	local bank=lights and lights:FindFirstChild("Lights")
	bindLights(folder.Parent:FindFirstChild("Shop pendants"),bank and bank:FindFirstChildWhichIsA("PointLight",true))
	local doors={}
	local elapsed,scan=0,1
	local function update(dt)
		elapsed+=dt
		scan+=dt
		if elapsed<1/30 then return end
		local delta=math.min(elapsed,.12)
		elapsed=0
		local detect=scan>=.12
		local stock,people
		if detect then
			stock,people=filters()
			scan=0
		end
		for _,d in doors do
			d.clock+=delta
			if detect then sample(d,stock,people) end
			if d.operator and (d.clock>=d.deadline or not inReach(d.operator,d.control)) then
				release(d,d.operator,d.control)
			end
			if d.action then latch(d) end
			if d.goal~=d.u and (not d.release or d.clock>=d.release or d.train) then
				local step=delta/d.duration
				if d.train then step=math.max(step,delta/.82) end
				d.u=if d.goal>d.u then math.min(d.goal,d.u+step) else math.max(d.goal,d.u-step)
				if d.u==d.goal then d.operator,d.control=nil,nil end
				pose(d,d.u)
			end
			indicate(d)
		end
	end
	local function bind(m,index)
		local d=newDoor(m,index)
		doors[index==2 and m.Name.."/2" or m.Name]=d
		for _,c in d.controls do
			local function begin(player)
				if not c.prompt.Enabled or not inReach(player,c) then return end
				sample(d,filters())
				operate(d,player,c)
			end
			if d.entry or d.pair then
				c.prompt.Triggered:Connect(begin)
				c.click.MouseClick:Connect(begin)
				d.leaf.Push.Touched:Connect(function(part)
					if d.u~=0 or d.goal~=0 or not part.Parent then return end
					local pl=Players:GetPlayerFromCharacter(part.Parent)
					if pl and pushing(d,pl) then begin(pl) end
				end)
			else
				local function finish(player) release(d,player,c) end
				c.prompt.PromptButtonHoldBegan:Connect(begin)
				c.prompt.PromptButtonHoldEnded:Connect(finish)
				c.prompt.TriggerEnded:Connect(finish)
				c.prompt.Triggered:Connect(finish)
			end
		end
	end
	for _,m in folder:GetChildren() do
		bind(m,1)
		if m:GetAttribute("Paired") then bind(m,2) end
	end
	if Run:IsStudio() and not Run:IsRunning() then return doors,update end
	Players.PlayerRemoving:Connect(function(player)
		for _,d in doors do
			if d.operator==player then release(d,player,d.control) end
		end
	end)
	Run.Heartbeat:Connect(update)
end

-- Exercise the same motion and interlocks without starting or stopping Play.
if Run:IsStudio() and not Run:IsRunning() then
	House.bindLights=bindLights
	House.pushing=pushing
	House.newDoor,House.operate,House.release,House.sample,House.pose,House.filter,House.indicate=newDoor,operate,release,sample,pose,filter,indicate
end
return House
