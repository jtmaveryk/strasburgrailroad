-- Studio Play server. Only remove this single player's tag-checked arrival copies.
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
local copies = {}
for _, name in names do
	local m = assert(workspace:FindFirstChild(name),name)
	local catalog = m:GetAttribute("RailArrivalTrial")
	assert(catalog=="RideOriginals" or catalog=="RailroadStock")
	assert(m:IsA("Model") and m:GetAttribute("SpawnedBy")==player.UserId and m:GetAttribute("StockBuild")==1)
	assert(m:GetAttribute("StockId") == game.ServerStorage[catalog][name]:GetAttribute("StockId"))
	for _, p in m:GetDescendants() do
		if p:IsA("VehicleSeat") or p:IsA("Seat") then assert(not p.Occupant) end
	end
	table.insert(copies,m)
end
for _, m in copies do m:Destroy() run.Heartbeat:Wait() end
task.wait(2)
for _, name in names do assert(not workspace:FindFirstChild(name)) end
return #copies
