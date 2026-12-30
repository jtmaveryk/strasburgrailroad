-- Run against the installed Edit model, without touching the running server.
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local H=require(game.ServerScriptService.EngineHouseDoors:Clone())
local folder=workspace.EngineHouse.Doors
local t={}
local V,C=Vector3.new,CFrame.new
local test=Instance.new("Folder")
test.Name="EngineHouseCheck"
test.Parent=workspace
local function solid(size)
	local p=Instance.new("Part")
	p.Size=size
	p.Anchored=true
	p.Transparency=1
	p.CanCollide=false
	p.Parent=test
	return p
end
-- Compare faces pointing the same way. Opposing faces meeting at an edge
-- are normal joints. Group by axis and sort by depth before testing overlap.
local function audit(groups,tolerance)
	local faces,issues={},{}
	for _,g in groups do
		for _,p in g:GetDescendants() do
			if not p:IsA("Part") or p.Transparency==1 or p.Shape~=Enum.PartType.Block then continue end
			local cf=p.CFrame
			local aligned=true
			for _,v in {cf.XVector,cf.YVector,cf.ZVector} do
				if math.max(math.abs(v.X),math.abs(v.Y),math.abs(v.Z))<.999999 then aligned=false break end
			end
			if not aligned then continue end
			local size=cf:VectorToWorldSpace(p.Size):Abs()
			local low,high=p.Position-size*.5,p.Position+size*.5
			for i,axis in {"X","Y","Z"} do
				local a,b=({"Y","Z","X"})[i],({"Z","X","Y"})[i]
				for j,side in {low,high} do
					local key=axis..j
					faces[key]=faces[key] or {}
					table.insert(faces[key],{side[axis],low[a],high[a],low[b],high[b],p})
				end
			end
		end
	end
	for key,group in faces do
		table.sort(group,function(a,b) return a[1]<b[1] end)
		for i,u in group do
			for j=i+1,#group do
				local v=group[j]
				local depth=v[1]-u[1]
				if depth>tolerance then break end
				local h=math.min(u[3],v[3])-math.max(u[2],v[2])
				local w=math.min(u[5],v[5])-math.max(u[4],v[4])
				if w>.008 and h>.008 then
					table.insert(issues,("%s and %s near %s, %s spacing %.4f"):format(
						u[6].Name,v[6].Name,tostring(u[6].Position),key,depth))
				end
			end
		end
	end
	return #issues,table.concat(issues,"\n",1,math.min(12,#issues))
end
local function check()
	local conflicts,detail=audit({workspace.EngineHouse},.065)
	assert(conflicts==0,detail)
	table.insert(t,"No overlapping parallel rectangular faces within 0.065 studs (axis-aligned blocks).")
	local Chain=require(game.ReplicatedStorage.EngineHouseChain:Clone())
	assert(not workspace.EngineHouse:FindFirstChild("West door controls"))
	for _,v in workspace.EngineHouse.Weathering:GetDescendants() do
		assert(not table.find({"Marked floor","Pit edge","Crossing return","Clearance dash","Swing limit","Threshold","Hatch"},v.Name))
	end
	local links=0
	for _,door in folder:GetChildren() do
		if door:GetAttribute("Paired") or door:GetAttribute("Kind")=="Entry" then
			assert(not door:FindFirstChild("WestChain") and not door:FindFirstChild("EastChain"))
			assert(not door:FindFirstChild("AnimateHoist") and not door.Mechanism:FindFirstChild("Hoist"))
			continue
		end
		assert(door.AnimateHoist.RunContext==Enum.RunContext.Client and door.AnimateHoist.Enabled)
		for _,name in {"WestChain","EastChain"} do
			local model=door[name]:Clone()
			assert(not model:FindFirstChildWhichIsA("SurfaceGui",true) and not model:FindFirstChild("Lens"))
			local path=Chain.bind(model)
			for i,link in path.links do
				assert(link:IsA("UnionOperation") and not link.CanCollide and link.Anchored)
				assert(link.CFrame:FuzzyEq(Chain.at(path,i,0),.001))
				links+=1
			end
			-- Test a temporary copy above the scene, including both bends and the returning strand.
			model.Parent=test
			path.frame+=V(0,500,0)
			Chain.draw(path,0)
			local a,b=path.links[12],path.links[path.count-12]
			local first,second=a.CFrame,b.CFrame
			for _,distance in {.12,1.88,4.33,6.2} do
				Chain.draw(path,distance)
				if distance==.12 then assert(a.Position.Y<first.Y and b.Position.Y>second.Y) end
				for i,link in path.links do
					local other=path.links[i%path.count+1]
					local spacing=(link.Position-other.Position).Magnitude
					assert(spacing>.145 and spacing<.167,"link pitch "..spacing)
				end
			end
			Chain.draw(path,0)
			assert(first:FuzzyEq(a.CFrame,.001) and second:FuzzyEq(b.CFrame,.001))
			model:Destroy()
		end
	end
	table.insert(t,links.." solid links, four shutter loops, opposite travel and return passed. No floor paint, control signs or desk.")
	local q=OverlapParams.new()
	q.ExcludeInstances={folder,test}
	q.RespectCanCollide=true
	local probe=solid(V(1,1,1))
	local dummy=solid(V(2,5,3.5))
	local people=H.filter({dummy})
	local sight=RaycastParams.new()
	sight.ExcludeInstances={test}
	local count=0
	for _,m in folder:GetChildren() do
		local g=m:Clone()
		local d=H.newDoor(g)
		local other=d.pair and H.newDoor(g,2)
		assert(not g:FindFirstChild("Button") and not g:FindFirstChild("Pushbutton",true))
		assert(#d.controls==((d.entry or d.pair) and 1 or 4))
		for i,c in d.controls do
			local p=c.grip.Position
			if d.entry or d.pair then
				for _,s in {1,-1} do
					local dir=V(s*5,.5,0)
					local ray=workspace:Raycast(p+dir,-dir,sight)
					assert(ray and ray.Instance.Name==c.grip.Name,m.Name.." handle obscured")
				end
			else
				assert(c.prompt.Enabled==(c.goal==1) and c.prompt.HoldDuration>d.duration)
				local side=math.sign(p.X-d.cf.X)
				local dir=V(5*side,.25,0)
				local ray=workspace:Raycast(p+dir,-dir,sight)
				assert(not ray,m.Name.." chain obscured by "..(ray and ray.Instance:GetFullName() or ""))
				if i%2==1 then
					dummy.CFrame=C((p+d.controls[i+1].grip.Position)/2+V(2*side,-1,0))
					d.goal,d.u=0,.6
					H.sample(d,nil,people)
					assert(not d.blocked,m.Name.." operator blocks close")
				end
			end
		end
		for i=0,40 do
			H.pose(d,i/40)
			if d.pair then
				H.pose(other,i/40)
				assert(g.OtherLeaf.CFrame:FuzzyEq(d.panels[2]:GetPivot(),.001))
				assert(g.Barrier.CFrame:FuzzyEq(d.panels[1]:GetPivot(),.001))
			elseif d.rail then
				local panel=d.panels[1].Panel
				assert(math.abs(panel.Position.Y+panel.Size.Y/2-26.45)<.04,"shutter escaped hood")
				assert(math.abs(panel.Size.Y-g.Barrier.Size.Y)<.01,"barrier lost curtain")
				assert(math.abs(d.panels[1].Shoe.Position.Y-(1.62+d.size.Y*i/40))<.005)
			end
			for _,panel in d.panels do
				if (d.entry or d.pair) and i==40 then
					assert((panel:GetPivot().X-d.cf.X)*d.sign>d.size.Z*.21,m.Name.." swings inside")
				end
				probe.CFrame=panel:GetPivot()
				probe.Size=panel.Panel.Size+V(.12,0,.018)
				for _,x in workspace:GetPartsInPart(probe,q) do error(m.Name.." hits "..x:GetFullName()) end
			end
		end
		dummy.CFrame=d.cf*C(0,4.1-d.cf.Y,0)
		d.goal,d.u=0,.4
		H.sample(d,nil,people)
		assert(d.goal==1 and d.blocked,m.Name.." must reverse on obstruction")
		d.u=1
		H.indicate(d)
		for _,c in d.controls do assert(not c.prompt.Enabled) end
		dummy.CFrame=C(0,500,0)
		H.sample(d,nil,people)
		H.indicate(d)
		assert(d.controls[(d.entry or d.pair) and 1 or 2].prompt.Enabled)
		H.pose(d,0)
		assert(g.Barrier.CanCollide)
		count+=1
		g:Destroy()
		task.wait()
	end
	assert(count==8)
	table.insert(t,"Eight sweeps clear. Both sides reachable. Operator clearance and reversal passed.")
	-- Exercise the installed controller on detached copies, including release at partial travel.
	local copy=Instance.new("Folder")
	local clone=folder:Clone()
	clone.Parent=copy
	local doors,update=H.start(clone)
	local char=Instance.new("Model")
	local root=Instance.new("Part")
	root.Name="HumanoidRootPart"
	root.Parent=char
	Instance.new("Humanoid",char)
	local op={Character=char}
	local other={Character=char}
	local function pull(d,index)
		local c=d.controls[index]
		root.CFrame=c.grip.CFrame
		assert(H.operate(d,op,c),d.model.Name.." pull "..index.." from "..d.state)
		return c
	end
	local function step(n)
		for i=1,n do update(.1) end
	end
	local leaves=0
	for _,d in doors do
		if d.pair then
			leaves+=1
			local grip=d.controls[1].grip
			local face={Character={FindFirstChild=function()
				return {Position=grip.Position-V(d.sign,0,0),AssemblyLinearVelocity=V(5*d.sign,0,0)}
			end}}
			assert(H.pushing(d,face) and grip.CanTouch and grip.ProximityPrompt.ActionText=="Push open")
			local still=d.panels[3-d.index]
			local at=still:GetPivot()
			pull(d,1)
			step(28)
			assert(d.u==1 and (grip.Position.X-d.cf.X)*d.sign>3)
			assert(still:GetPivot():FuzzyEq(at,.001) and d.model:GetAttribute("State")=="PARTIAL")
			step(55)
			assert(d.u==1 and grip.ProximityPrompt.ActionText=="Close")
			pull(d,1)
			step(5)
			dummy.CFrame=d.cf*C(d.sign*d.size.Z*.28,5-d.cf.Y,(d.index*2-3)*d.size.Z*.25)
			H.sample(d,nil,people)
			assert(d.goal==1 and d.blocked,d.model.Name.." close did not reverse")
			dummy.CFrame=C(0,500,0)
			step(26)
			pull(d,1)
			step(26)
			assert(d.u==0 and d.model.Barrier.CanCollide and d.model.OtherLeaf.CanCollide)
			assert(d.model:GetAttribute("State")=="SHUT")
		elseif d.entry then
			assert(d.leaf.Push.CanTouch)
			pull(d,1)
			update(.16)
			assert(d.u==0 and d.panels[1].Lever:GetPivot().ZVector.Y>.3)
			step(10)
			assert(d.u==1)
			step(60)
			assert(d.u==0 and d.model.Barrier.CanCollide)
		else
			local c=pull(d,1)
			local start=d.model:GetAttribute("TakeUp")
			step(9)
			assert(d.u>0 and d.u<1 and d.model:GetAttribute("TakeUp")>start)
			assert(not H.operate(d,other,c))
			H.release(d,other,c)
			assert(d.operator==op)
			H.release(d,op,c)
			local stop=d.u
			assert(d.goal==stop and d.state=="STOPPED" and d.model.Barrier.CanCollide)
			if d.pair then assert(d.model.OtherLeaf.CanCollide) end
			local brake=d.model:GetAttribute("TakeUp")
			step(70)
			assert(d.u==stop and d.model:GetAttribute("TakeUp")==brake)
			pull(d,2)
			step(3)
			root.CFrame=C(0,500,0)
			step(1)
			assert(d.u<stop and d.u>0 and d.u==d.goal and not d.operator)
			pull(d,3)
			step(48)
			assert(d.u==1 and d.state=="OPEN")
			pull(d,4)
			step(48)
			assert(d.u==0 and d.state=="SHUT" and d.model.Barrier.CanCollide)
			assert(d.model:GetAttribute("TakeUp")==0)
		end
		task.wait()
	end
	assert(leaves==8)
	char:Destroy()
	copy:Destroy()
	table.insert(t,"Eight independent push leaves, two crew latches, eight chain pulls, operator lock, partial stops, walk-away and reversal passed.")
	-- Mimic an independent shop switch, without changing the installed one.
	local rig=workspace.EngineHouse["Shop pendants"]:Clone()
	local lamps=0
	for _,v in rig:GetDescendants() do if v:IsA("Light") then lamps+=1 end end
	assert(lamps==18)
	local reference=Instance.new("PointLight")
	H.bindLights(rig,reference)
	for _,on in {false,true} do
		reference.Enabled=on
		task.wait()
		for _,v in rig:GetDescendants() do
			if v:IsA("Light") then
				assert(v.Enabled==on and (v.Parent.Material==Enum.Material.Neon)==on)
			end
		end
	end
	reference:Destroy()
	rig:Destroy()
	table.insert(t,"All 18 pendant, post and bench lights followed the switch.")
	local engine=game.ServerStorage.RailroadStock["765"]:Clone()
	local cf,dim=engine:GetBoundingBox()
	local origin=engine:GetPivot()
	local stock=H.filter({engine})
	for _,x in engine:GetDescendants() do
		if x:IsA("BasePart") then x.Anchored=true end
	end
	engine.Parent=test
	task.wait()
	for _,num in {1,2} do
		local g=folder["WestBay"..num]:Clone()
		local d=H.newDoor(g)
		local offset=d.cf.Z-cf.Z
		engine:PivotTo(origin+V(0,0,offset))
		H.sample(d,stock,nil)
		assert(d.goal==0 and not d.train,"stationary stock overrides brake")
		engine:SetAttribute("RailMoving",true)
		H.sample(d,stock,nil)
		assert(d.goal==1,"open on departure")
		d.u=1
		H.pose(d,1)
		local low=100
		local rp=RaycastParams.new()
		rp.ExcludeInstances={folder,test}
		rp.RespectCanCollide=true
		for x=-769,-571,.5 do
			for dz=-9,9,.5 do
				local hit=workspace:Raycast(V(x,13,d.cf.Z+dz),V(0,35,0),rp)
				if hit then low=math.min(low,hit.Position.Y) end
			end
		end
		probe.Size=V(195.9,21.32,dim.Z+1)
		probe.CFrame=C(-670.3,12.1,d.cf.Z)
		for _,p in workspace:GetPartsInPart(probe,q) do error("Obstruction at "..tostring(probe.Position).." "..tostring(probe.Size).." "..p:GetFullName().." "..tostring(p.Position)) end
		local gap=low-(cf.Y+dim.Y*.5)
		assert(gap>3 and dim.Z<d.size.Z)
		table.insert(t,("Bay %d, lowest rigid overhead %.2f, headroom %.2f, total width margin %.2f"):format(num,low,gap,d.size.Z-dim.Z))
		for delta=20,142,4 do
			engine:PivotTo(origin+V(-delta,0,offset))
			H.sample(d,stock,nil)
			assert(d.goal==1 and d.train and d.blocked,"lost passage at "..delta)
		end
		engine:PivotTo(origin+V(-250,0,offset))
		d.clock=14
		H.sample(d,stock,nil)
		assert(d.goal==1 and not d.train and not d.blocked,"clear")
		engine:SetAttribute("RailMoving",false)
		g:Destroy()
		task.wait()
	end
	table.insert(t,"765 detected through both west portals with safety opening and manual close.")
end
local ok,err=pcall(check)
test:Destroy()
assert(ok,err)
return table.concat(t,"\n")
