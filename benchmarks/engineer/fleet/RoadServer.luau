-- Play Solo server after RoadPrepare and RoadClient. Run in a temporary
-- Script to share the same stock directory as the seat and Train Remote.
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
local event=assert(game.ReplicatedStorage:FindFirstChild("FleetRoad"))
local char=pl.Character
local human=char.Humanoid
assert(not human.SeatPart and not pl.PlayerGui:FindFirstChild("Car"))
local prior,home=pl.ReplicationFocus,char:GetPivot()
local report={rows={},errors={}}
local function leave()
	if human.SeatPart then
		human.Sit=false
		task.wait(.2)
	end
	if human.Health>0 then
		char:PivotTo(home)
		char.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
	end
	pl.ReplicationFocus=prior
	task.wait(.11)
end
for _,id in locos do
	if profiles[id].replica then continue end
	local m
	local ok,message=pcall(function()
		local template=list[id]:Clone()
		local seat=template:FindFirstChild("Drive",true)
		template:PivotTo(template:GetPivot()+Vector3.new(-1300-seat.Position.X,0,.404-seat.Parent.GOING.Position.Z))
		m=assert(factory.spawn(template,nil,nil,true))
		template:Destroy()
		local key=m:GetAttribute("TrainId")
		local s=m:FindFirstChild("Drive",true)
		pl.ReplicationFocus=m.RailEngine
		pl:RequestStreamAroundAsync(m.RailEngine.Position,4)
		task.wait(.25)
		char:PivotTo(s.CFrame*CFrame.new(0,2.3,0))
		s:Sit(human)
		task.wait(.27)
		assert(s.Occupant==human,"driver")
		local row=assert(event:InvokeClient(pl,key,id))
		assert(not row.error,tostring(row.error))
		local expected=0
		for _,joint in m:GetDescendants() do
			if joint:IsA("Motor6D") and joint:GetAttribute("Radius") then expected+=1 end
		end
		assert(row.joints==expected,"client has "..row.joints.." of "..expected.." running joints")
		assert(#row.static==0,"no motion on "..table.concat(row.static,", "))
		assert(s:GetAttribute("CylinderPSI")>=68 and s:GetAttribute("CylinderPSI")<=77 and s:GetAttribute("RailSpeed")==0,"server brake")
		table.insert(report.rows,row)
	end)
	if not ok then table.insert(report.errors,{id=id,message=tostring(message)}) end
	leave()
	if m then m:Destroy() end
	task.wait(.14)
	assert(human.Health>0 and not pl.PlayerGui:FindFirstChild("Car"),"seat cleanup")
end
event:Destroy()
return json(report)
