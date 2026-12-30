local target = 10
local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsServer() and rs:IsRunning())
local library=game.ServerStorage:FindFirstChild("RailroadStock") or game.ReplicatedStorage
local entry=game.ServerScriptService:FindFirstChild("StockFactory")
local factory=entry and require(entry)
local result={}
for i=1,target do
	local n=names[i]
	local template=assert(library:FindFirstChild(n),n)
	if workspace:FindFirstChild(n) then continue end
	local worst,over32=0,0
	local monitor=rs.Heartbeat:Connect(function(dt)
		worst=math.max(worst,dt)
		if dt>.032 then over32+=1 end
	end)
	local start=os.clock()
	local clone
	if factory then clone=factory.spawn(template,game.Players:GetPlayers()[1]) else
		clone=template:Clone()
		clone.Parent=workspace
		local smoke=clone:FindFirstChild("Idle_Smoke",true)
		local sound=smoke and smoke:FindFirstChild("Loop")
		if sound and sound:IsA("Sound") then sound:Play() end
	end
	local cloneTime=(os.clock()-start)*1000
	local interval=0
	while interval<3.1 do
		local dt=rs.Heartbeat:Wait()
		interval+=dt
	end
	monitor:Disconnect()
	table.insert(result,{name=n,create=cloneTime,worst=worst*1000,over32=over32})
end
return game.HttpService:JSONEncode(result)
