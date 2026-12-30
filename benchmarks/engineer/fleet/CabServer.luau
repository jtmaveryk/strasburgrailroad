-- Studio Play Solo Server. Execute as a temporary server Script to share
-- the running Train Remote registry. Run CabPrepare and CabClient first.
local result=Instance.new("StringValue")
result.Name="CabResults"
result.Parent=game.ServerStorage
local ok,value=xpcall(function()
local rs=game:GetService("RunService")
assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer() and game.PlaceId==5690559708)
local players=game.Players:GetPlayers()
assert(#players==1,"single player required")
local pl=players[1]
local ss=game.ServerScriptService
local fleet=require(ss.RailFleet)
local profiles=require(ss.RailProfiles)
local factory=require(ss.StockFactory)
local stock=game.ServerStorage.RailroadStock
local function json(x) return game.HttpService:JSONEncode(x) end
local list,locos,sets={},{},{}
for _,ref in workspace.Spawners:GetDescendants() do
	if not ref:IsA("ObjectValue") or ref.Name~="Model" or not ref.Value or ref.Value.Parent~=stock then continue end
	local id=ref.Value:GetAttribute("StockId")
	if list[id] or id=="stock-103" or id=="stock-765" then continue end
	if ref.Value:FindFirstChild("Drive",true) then
		if not profiles[id] or not profiles[id].weight then continue end
		table.insert(locos,id)
	else
		table.insert(sets,id)
	end
	list[id]=ref.Value
end
table.sort(locos)
table.sort(sets)
assert(#locos==60 and #sets==14,"unexpected roster "..#locos.."/"..#sets)
local function spawnUnit(id)
	local template=assert(list[id],id)
	local source,convert=fleet.resolve(template,true)
	return assert(factory.spawn(source,nil,nil,convert))
end
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local event=assert(game.ReplicatedStorage:FindFirstChild("RailFleetCabTest"))
local char=pl.Character
local human=char.Humanoid
assert(pl.Backpack:FindFirstChild("Train Remote") and not human.SeatPart and not pl.PlayerGui:FindFirstChild("Car"))
local prior,home=pl.ReplicationFocus,char:GetPivot()
local report={rows={},errors={},fit={},driver=0,remote=0,fireman=0}
local function leave()
	if human.SeatPart then
		human.Sit=false
		task.wait(.14)
	end
	human:UnequipTools()
	if human.Health>0 then
		char:PivotTo(home)
		char.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
	end
	pl.ReplicationFocus=prior
	task.wait(.09)
end
for _,id in locos do
	local m
	local row={id=id}
	local ok,message=pcall(function()
		m=spawnUnit(id)
		local key=m:GetAttribute("TrainId")
		local s=m:FindFirstChild("Drive",true)
		local crew=s.Parent:FindFirstChild("FiremanSeat")
		pl.ReplicationFocus=m.RailEngine
		pl:RequestStreamAroundAsync(m.RailEngine.Position,4)
		task.wait(.15)
		local function check(role,seat)
			if seat then
				char:PivotTo(seat.CFrame*CFrame.new(0,2.3,0))
				seat:Sit(human)
				task.wait(.16)
				assert(seat.Occupant==human,role.." occupant")
			else
				human:EquipTool(pl.Backpack["Train Remote"])
				task.wait(.17)
			end
			local data=assert(event:InvokeClient(pl,role,key))
			assert(not data.error,role.." "..tostring(data.error))
			report[role]+=1
			row[role]=data
			if data.fit then table.insert(report.fit,{id=id,role=role,fit=data.fit}) end
			leave()
			assert((s:GetAttribute("RailSpeed") or 0)==0 and not pl.PlayerGui:FindFirstChild("Car"),role.." cleanup")
			pl.ReplicationFocus=m.RailEngine
		end
		check("driver",s)
		check("remote")
		if crew then check("fireman",crew) end
	end)
	if not ok then table.insert(report.errors,{id=id,message=tostring(message)}) leave() end
	pl.ReplicationFocus=prior
	if m then m:Destroy() end
	table.insert(report.rows,row)
	task.wait(.08)
	assert(human.Health>0,"character changed")
end
event:Destroy()
return json(report)
end,debug.traceback)
result.Value=tostring(value)
script:Destroy()
