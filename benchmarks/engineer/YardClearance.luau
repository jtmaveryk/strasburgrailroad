-- Solo Studio server, empty yard. Use the query bounds of No. 765 without
-- cloning any running scripts, sounds or constraints.
local run=game:GetService("RunService")
assert(game.PlaceId==5690559708 and run:IsStudio() and run:IsServer() and run:IsRunning() and #game.Players:GetPlayers()==1)
local yard=game.ServerScriptService.YardTrailingPoints
local lock=require(game.ServerScriptService.TurnoutLock)
local unit=game.ServerStorage.RailroadStock["765"]
local function car()
	local stock=Instance.new("Model")
	stock.Name="Clearance fixture"
	stock:SetAttribute("StockId","clearance")
	return stock
end
local function box(stock,cf,size)
	local p=Instance.new("Part")
	p.Size,p.CFrame=size,cf
	p.Anchored,p.CanCollide,p.CanTouch,p.Transparency=true,false,false,1
	p.Parent=stock
	return p
end
local function waitFor(test)
	local untilTime=os.clock()+1.5
	repeat
		if test() then return end
		task.wait(.03)
	until os.clock()>untilTime
	error("timed out waiting for turnout")
end
local checks={}
local routes={{yard.Shed,-953,-31.95,.108,false,6},{yard.Yard,-1350,-36.345,0,false,6},{yard.Main,-1555,-7.6,-.186,true,7}}
for _,data in routes do
	local ref,x,z,slope,curve,gap=table.unpack(data)
	local m=ref.Value
	local prompt=m.Button.ProximityPrompt
	local flag=m.isSwitched
	local prior=flag.Value
	assert(prompt.Enabled and lock(m,true)=="clear")
	local train,coach,nextTrain=car(),car(),car()
	local ok,reason=pcall(function()
		flag.Value=not curve
		train:SetAttribute("EngineerV2",true)
		nextTrain:SetAttribute("EngineerV2",true)
		local rear
		for _,part in unit:GetDescendants() do
			if part:IsA("BasePart") and part.CanQuery then
				local p=box(train,part.CFrame,part.Size)
				if part==unit.Connect then train.PrimaryPart=p end
				if part==unit.Tender.Connect then rear=p end
			end
		end
		local entry=Vector3.new(x+29,5,z+29*slope)
		train:PivotTo(train:GetPivot()+(entry-rear.Position))
		train.Parent=workspace
		rear:SetAttribute("RailSpeedX",-5)
		rear:AddTag("V2TenderEnd")
		waitFor(function() return not prompt.Enabled and flag.Value==curve end)
		local iron=m["Turnout points"]
		local dir=iron.N:FindFirstChildOfClass("Model"):GetAttribute("Closed").LookVector
		local tip=iron:GetAttribute("Center")+Vector3.yAxis*4.43
		local function place(distance)
			train:PivotTo(CFrame.fromMatrix(tip-dir*distance,dir,Vector3.yAxis)*unit.Connect.CFrame.Rotation)
		end
		place(0)
		task.wait(.25)
		assert(not prompt.Enabled and lock(m,"occupied") and not lock(m),"released under pilot")
		box(coach,CFrame.new(tip+dir*25),Vector3.new(8,5,5))
		coach.Parent=workspace
		place(gap)
		rear:SetAttribute("RailSpeedX",0)
		task.wait(.25)
		local state,stock=lock(m,true)
		assert(not prompt.Enabled and state=="blocked" and #stock==1 and stock[1]==coach,"last car")
		coach:Destroy()
		waitFor(function() return prompt.Enabled and flag.Value==(not curve) end)
		waitFor(function() return lock(m,true)=="clear" end)
		assert(not lock(m,"occupied") and lock(m,"available"),"stale lock")
		-- A second train must wait for the entire first train, then inherit
		-- the lined route without an intermediate throw or unlocked frame.
		train:PivotTo(train:GetPivot()+(entry-rear.Position))
		rear:SetAttribute("RailSpeedX",-5)
		waitFor(function() return not prompt.Enabled and flag.Value==curve end)
		place(0)
		local other=box(nextTrain,CFrame.new(entry),Vector3.one)
		nextTrain.Parent=workspace
		other:SetAttribute("RailSpeedX",-4)
		other:AddTag("V2TenderEnd")
		waitFor(function() return nextTrain:GetAttribute("YardHold")==ref.Name end)
		other:SetAttribute("RailSpeedX",0)
		local flips=0
		local changed=flag.Changed:Connect(function() flips+=1 end)
		local opened=prompt:GetPropertyChangedSignal("Enabled"):Connect(function() flips+=1 end)
		place(gap)
		waitFor(function() return not nextTrain:GetAttribute("YardHold") end)
		task.wait(.15)
		changed:Disconnect()
		opened:Disconnect()
		assert(flips==0 and not prompt.Enabled and flag.Value==curve,"handoff flickered")
		other:SetAttribute("RailSpeedX",4)
		waitFor(function() return prompt.Enabled and flag.Value==(not curve) end)
		checks[ref.Name]=true
	end)
	train:Destroy()
	coach:Destroy()
	nextTrain:Destroy()
	task.wait(.3)
	flag.Value=prior
	assert(ok,ref.Name.." "..tostring(reason))
end
return checks
