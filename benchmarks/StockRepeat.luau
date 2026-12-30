local rs=game:GetService("RunService")
assert(game.PlaceId==5690559708 and rs:IsStudio() and rs:IsRunning() and rs:IsServer())
local lib=game.ServerStorage.RailroadStock
local baseline=game.ServerStorage.FleetWork.Baseline
local factory=require(game.ServerScriptService.StockFactory)
local result={}
local function read(m)
	local stats={name=m.Name,parts=0,roots=0,mass=0,loose=0,anchored=0,hinges=0,motors=0,axles=0,seats=0,
		welds=0,scripts=0,wheels=0,low=10000,high=-10000,spin=0,moving=0,collision=0,broken=0,drives={}}
	local seen={}
	for _,o in m:GetDescendants() do
		if o:IsA("BasePart") then
			stats.parts+=1
			if o.Anchored then stats.anchored+=1 end
			if o.CanCollide then stats.collision+=1 end
			if o:IsA("Seat") or o:IsA("VehicleSeat") then stats.seats+=1 end
			if o:IsA("VehicleSeat") and (o.Name=="Drive" or o.Name=="GOING") then
				stats.drives[o.Name]={o.MaxSpeed,o.Torque,o.Position.X,o.Position.Y,o.Position.Z}
			end
			if o.Name=="Glider" or o.Name=="Wheel Collide" then
				stats.wheels+=1 stats.low=math.min(stats.low,o.Position.Y) stats.high=math.max(stats.high,o.Position.Y)
			end
			local root=o.AssemblyRootPart
			if root and not seen[root] then
				seen[root]=true stats.roots+=1
				if root.AssemblyMass~=math.huge then stats.mass+=root.AssemblyMass end
				if #root:GetConnectedParts(true)==0 then stats.loose+=1 end
				stats.spin=math.max(stats.spin,root.AssemblyAngularVelocity.Magnitude)
				stats.moving=math.max(stats.moving,root.AssemblyLinearVelocity.Magnitude)
			end
		elseif o:IsA("HingeConstraint") then
			stats.hinges+=1
			if o.ActuatorType==Enum.ActuatorType.Motor then stats.motors+=1 end
			if not o.Attachment0 or not o.Attachment1 then stats.broken+=1 end
		elseif o:IsA("Rotate") then stats.axles+=1
		elseif o:IsA("Weld") or o:IsA("ManualWeld") or o:IsA("WeldConstraint") then stats.welds+=1
		elseif o:IsA("Script") and o.Enabled then stats.scripts+=1 end
	end
	if stats.wheels==0 then stats.low=nil stats.high=nil end
	return stats
end
local function lookup(folder,id)
	for _,m in folder:GetChildren() do if m:GetAttribute("StockId")==id then return m end end
end
local function test(template,optimized)
	local model,trace
	local worst,slow=0,0
	local startTime=os.clock()
	local spikes={}
	local messages={}
	local logging=game:GetService("LogService").MessageOut:Connect(function(message,kind)
		if kind~=Enum.MessageType.MessageError and not message:find("Infinite yield",1,true) then return end
		if not message:find(template.Name,1,true) and not message:find("ServerScriptService",1,true)
			and not message:find("Stock",1,true) then return end
		local key=message:sub(1,240)
		messages[key]=(messages[key] or 0)+1
	end)
	local monitor=rs.Heartbeat:Connect(function(dt)
		worst=math.max(worst,dt)
		if dt>.032 then
			slow+=1
			table.insert(spikes, {math.round(1000*(os.clock()-startTime)),dt*1000})
		end
	end)
	local ok,err=pcall(function()
		local start=os.clock()
		if optimized then
			model=factory.spawn(template,game.Players:GetPlayers()[1])
		else
			model=template:Clone()
			model.Parent=workspace
			local smoke=model:FindFirstChild("Idle_Smoke",true)
			local sound=smoke and smoke:FindFirstChild("Loop")
			if sound and sound:IsA("Sound") then sound:Play() end
		end
		local elapsed=(os.clock()-start)*1000
		task.wait(3.25)
		assert(model and model.Parent==workspace,"Removed while spawning")
		trace=read(model)
		trace.spikes=spikes
		trace.worst=worst*1000 trace.over32=slow trace.create=elapsed
	end)
	monitor:Disconnect()
	logging:Disconnect()
	if trace and next(messages) then trace.errors=messages end
	if model then model:Destroy() end
	task.wait(.28)
	if not ok then return {failure=tostring(err)} end
	return trace
end
local sequence={"stock-083","stock-042"}
for round=1,3 do
for _,id in sequence do
	local before,after=lookup(baseline,id),lookup(lib,id)
	assert(before and after and after:GetAttribute("StockBuild")==1,id)
	local pair={name=after.Name}
	for _,o in workspace:GetChildren() do if o:GetAttribute("StockId") then error("Test berth not clear: "..o.Name) end end
	if round%2==1 then
		pair.after=test(after,true)
		pair.before=test(before,false)
	else
		pair.before=test(before,false)
		pair.after=test(after,true)
	end
	pair.id=id
	pair.round=round
	pair.first=if round%2==1 then "after" else "before"
	table.insert(result,pair)
end
end
return game.HttpService:JSONEncode(result)
