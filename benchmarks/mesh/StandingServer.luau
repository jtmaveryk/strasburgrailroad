-- Studio Play server. Run after ArrivalClient. Give each train a fixed 3.5 s
-- measurement window and 0.75 s margin before attempting the next. Leave all
-- copies in place for FleetView and FleetServer. Then run StandingCleanup.
local catalog = "RideOriginals"
local run = game:GetService("RunService")
assert(game.PlaceId == 5690559708 and run:IsStudio() and run:IsRunning() and run:IsServer())
local players = game.Players:GetPlayers()
assert(#players==1)
local player = players[1]
local char = player.Character
assert(char and not char.HumanoidRootPart.Anchored and not char.Humanoid.SeatPart)
local where="shed"
local goal=if where=="shed" then Vector3.new(-702,5,-110) else Vector3.new(-170,5,-68)
assert((char.HumanoidRootPart.Position-goal).Magnitude<1 and char.Humanoid.Health>0 and char.HumanoidRootPart.AssemblyLinearVelocity.Magnitude<.2)
assert(game.ServerStorage.RideOriginals:GetAttribute("LocalArchive")==6105)
local names={"N&W Class J #611","SRC 90 Present Day","Hourly Coaches","Half Hourly Coaches","Santa Fe Coaches","BoxCar Freight Set","Mixed Freight Set","Empty FlatCar Freight Set Paradise","Mixed Freight Set Paradise","FlatCar Freight Set Paradise"}
assert(catalog == "RideOriginals" or catalog == "RailroadStock")
local lib = game.ServerStorage[catalog]
local factory = require(game.ServerScriptService.StockFactory)
local version = if catalog == "RideOriginals" then 0 else 1
local stats = game.Stats
for _, child in workspace:GetChildren() do
	assert(not child:GetAttribute("StockId"),"Clear all spawned stock first")
end
for _, name in names do
	local item = assert(lib:FindFirstChild(name),name)
	assert(item:GetAttribute("StockBuild") == 1 and (item:GetAttribute("RailMeshVersion") or 0) == version)
	assert(not workspace:FindFirstChild(name))
end
local function now()
	return workspace:GetServerTimeNow()
end
-- Leave time for the client to lock its camera after the command returns.
task.wait(1)
local result = {catalog=catalog,starts={},observations={}}
local spawned, frames = {}, {}
local monitor = run.Heartbeat:Connect(function(dt)
	frames[#frames+1] = {now(), math.round(dt*1000000), stats.PhysicsStepTime*1000, stats.HeartbeatTime*1000}
end)
local ok, message = pcall(function()
	for i, name in names do
		local item = lib[name]
		run.Heartbeat:Wait()
		local t = now()
		table.insert(result.starts,t)
		local start = os.clock()
		local clone = assert(factory.spawn(item,player))
		local cost = (os.clock()-start)*1000
		table.insert(spawned,clone)
		assert(clone.Parent == workspace and clone:GetAttribute("SpawnedBy")==player.UserId)
		clone:SetAttribute("RailArrivalTrial",catalog)
		table.insert(result.observations,{name=name,id=item:GetAttribute("StockId"),create=cost,us={}})
		repeat run.Heartbeat:Wait() until now()-t >= 4.25
	end
end)
monitor:Disconnect()
if not ok then
	for _, child in spawned do child:Destroy() end
	error(message)
end
for i, obs in result.observations do
	local physics, heart = {}, {}
	for _, frame in frames do
		local dt = frame[1]-result.starts[i]
		if dt>=0 and dt<3.5 then
			table.insert(obs.us,frame[2])
			table.insert(physics,frame[3])
			table.insert(heart,frame[4])
		end
	end
	table.sort(physics)
	table.sort(heart)
	obs.physics = physics[math.ceil(#physics*.5)]
	obs.physics95 = physics[math.ceil(#physics*.95)]
	obs.heartbeat95 = heart[math.ceil(#heart*.95)]
	assert(spawned[i].Parent == workspace, "Test train left the yard")
end
return game.HttpService:JSONEncode(result)
