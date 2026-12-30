-- Install src/YardTrailingPoints.server.luau into the Script created here before Play.
local storage=game.ServerStorage
local svc=game.ServerScriptService
local stock=storage.RailroadStock
assert(game.PlaceId==5690559708 and not game:GetService("RunService"):IsRunning())
local scriptObject=svc:FindFirstChild("YardTrailingPoints") or Instance.new("Script")
scriptObject.Name="YardTrailingPoints"
local points={Shed=-997.626,Yard=-1395.061,Main=-1602.908}
for name,x in points do
	local ref=scriptObject:FindFirstChild(name) or Instance.new("ObjectValue")
	for _,node in game.CollectionService:GetTagged("RailTurnout") do
		local p=node:GetAttribute("PointFrame").Position
		if math.abs(p.X-x)<.15 and p.Z<10 then ref.Value=node end
	end
	assert(ref.Value and ref.Value.isSwitched and ref.Value.Button.ProximityPrompt)
	ref.Name,ref.Parent=name,scriptObject
end
for _,v in stock:GetChildren() do
	if not v:GetAttribute("EngineerV2") then continue end
	local tender=v:FindFirstChild("Tender",true)
	local rear=tender and tender:FindFirstChild("Connect")
	assert(rear and rear:GetAttribute("StockCoupler"))
	rear:AddTag("V2TenderEnd")
end
scriptObject.Parent=svc
