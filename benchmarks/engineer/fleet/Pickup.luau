-- Studio Play Solo. Approach the low-X end of each consist with 475 or the shorter 33.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsRunning())
assert(#game.Players:GetPlayers()<=1)
local ss=game.ServerScriptService
local fleet=require(ss.RailFleet)
local factory=require(ss.StockFactory)
-- On a disposable module only, start at the approach instead of the engine house.
local test=ss.RailDrive90:Clone()
test.Name="ApproachTest"
test.Source=test.Source:gsub("local origin=assert%(track.snap%(base,[^\n]+","local origin=model:GetAttribute('ApproachOrigin')")
test.Parent=ss
local rail=require(test)
local track=require(game.ReplicatedStorage.RerailTrack)
local stock=game.ServerStorage.RailroadStock
local seen={}
local perf=require(ss.RailPerformance)
local report={ok=0,errors={},sets={}}
for _,r in workspace.Spawners:GetDescendants() do
	if not r:IsA("ObjectValue") or r.Name~="Model" or not r.Value or r.Value.Parent~=stock or seen[r.Value] or r.Value:FindFirstChild("Drive",true) then continue end
	seen[r.Value]=true
	local source,convert=fleet.resolve(r.Value,true)
	local cars
	local short=r.Value:GetAttribute("StockId")=="stock-026"
	local engine=stock[if short then "SRC 33" else "N&W 475 (2020-2021)"]:Clone()
	local ok,err=pcall(function()
		cars=assert(factory.spawn(source,nil,nil,convert))
		task.wait(.2)
		local entry
		for _,o in cars:GetDescendants() do
			if o:IsA("BasePart") and o:GetAttribute("GuidedCoach") and o.RopeConstraint.Attachment1==o.Attachment and (not entry or o.Position.X<entry.Position.X) then entry=o end
		end
		local axis=-entry.CFrame.ZVector*math.sign(entry.Attachment.Position.Z)
		assert(axis.X>0,"orientation")
		fleet.prepare(engine)
		local s=engine:FindFirstChild("Drive",true)
		local front
		for _,o in engine:GetDescendants() do
			if o:IsA("BasePart") and o.Name=="Connect" and (not front or o.Position.X>front.Position.X) then front=o end
		end
		local baseMin,baseMax=math.huge,-math.huge
		for _,w in engine:GetDescendants() do
			if w:GetAttribute("PoweredGroup") then local x=(if short then w.Collider else w.Wheel).Position.X baseMin=math.min(baseMin,x) baseMax=math.max(baseMax,x) end
		end
		local span=front.Position.X-(baseMin+baseMax)/2+3.2
		local cf=assert(track.snap(entry.Position-Vector3.yAxis*3.94,axis))
		while span>0 do
			local step=math.min(span,2)
			cf=assert(track.snap(cf.Position-cf.LookVector*step,cf.LookVector))
			span-=step
		end
		engine:SetAttribute("ApproachOrigin",cf)
		local d=rail.new(engine,s,s.Parent.GOING)
		engine.Parent=workspace
		task.wait(.1)
		for i=1,80 do
			local speed=if front.RopeConstraint.Attachment1==entry.Attachment then -2 else 2
			assert(d:move(speed,speed,.1),"blocked at "..d.distance)
			if i%10==0 then task.wait() end
		end
		assert(front.RopeConstraint.Attachment1==entry.Attachment,"no contact")
		for _,u in cars:GetChildren() do if u:IsA("Model") then assert(u.RailBody:GetAttribute("RailSpeed")==-2,"disconnected car") end end
		assert(d:move(0,0,.1))
		local train=assert(perf.consist(d.group))
		local id=r.Value:GetAttribute("StockId")
		assert(train.trailing>0 and d.group.cars>0 and train.length>0,"empty load")
		report.sets[id]={cars=d.group.cars,weight=train.trailing,feet=math.round(train.length),brake=math.round(train.carBrake),freight=train.freight}
	end)
	engine:Destroy()
	if cars then cars:Destroy() end
	if ok then report.ok+=1 else table.insert(report.errors,{r.Value.Name,tostring(err)}) end
	task.wait()
end
test:Destroy()
return game.HttpService:JSONEncode(report)
