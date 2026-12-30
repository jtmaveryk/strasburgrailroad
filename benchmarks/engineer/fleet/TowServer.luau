-- Play Solo server after TowPrepare and TowClient. Run in a temporary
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
for _,m in workspace:GetChildren() do assert(not m:GetAttribute("StockId"),m.Name) end
local event=assert(game.ReplicatedStorage:FindFirstChild("FleetTow"))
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
	human:UnequipTools()
	if human.Health>0 then
		char:PivotTo(home)
		char.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
	end
	pl.ReplicationFocus=prior
	task.wait(.11)
end

local function port(m,dir)
	local found
	for _,p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name=="Connect" and p:FindFirstChild("RopeConstraint") then
			if not found or p.Position.X*dir>found.Position.X*dir then found=p end
		end
	end
	return assert(found,"no port")
end
local function spawn(id,x,dir)
	local t=list[id]:Clone()
	local s=t:FindFirstChild("Drive",true)
	local p=if dir then port(t,dir) else s
	t:PivotTo(t:GetPivot()+Vector3.new(x-p.Position.X,0,.404-s.Parent.GOING.Position.Z))
	local m=assert(factory.spawn(t,nil,nil,true))
	t:Destroy()
	task.wait(.18)
	return m
end
local function invoke(...)
	local r=assert(event:InvokeClient(pl,...))
	assert(not r.error,tostring(r.error))
	return r
end
assert(pl.Backpack:FindFirstChild("Train Remote"),"use a Lead+ test account")
for _,pair in {{"stock-093","stock-017",1},{"stock-094","stock-057",-1}} do
	local id,display,dir=table.unpack(pair)
	local engine,dummy
	local ok,issue=pcall(function()
		engine=spawn(id,-1300)
		local s=engine:FindFirstChild("Drive",true)
		local p=port(engine,dir)
		dummy=spawn(display,p.Position.X+dir*3.15,-dir)
		local q=port(dummy,-dir)
		local d=dummy:FindFirstChild("Drive",true)
		assert(p:HasTag("MovingCoupler") and q:HasTag("MovingCoupler"),"knuckle")
		assert(math.abs((q.Position-p.Position).Magnitude-3.15)<.07,"approach gap "..(q.Position-p.Position).Magnitude)
		pl.ReplicationFocus=engine.RailEngine
		pl:RequestStreamAroundAsync(p.Position,5)
		task.wait(.28)
		char:PivotTo(s.CFrame*CFrame.new(0,2.3,0))
		s:Sit(human)
		task.wait(.27)
		assert(s.Occupant==human,"driver")
		local row=invoke("tow",engine:GetAttribute("TrainId"),dummy,q,dir)
		row.helper,row.id=id,display
		row.gap=(p.Position-q.Position).Magnitude
		assert(row.load==profiles[display].weight and row.moving==dummy:GetAttribute("PoweredAxles")+2+(if display=="stock-017" then 0 else 4),"weight/gear")
		assert(q.RopeConstraint.Attachment1==p.Attachment and d:GetAttribute("HelperConnected"),"server link")
		human.Sit=false
		task.wait(.3)
		assert(not pl.PlayerGui:FindFirstChild("Car"),"cab teardown")
		char:PivotTo(CFrame.new(q.Position+Vector3.new(0,1,6)))
		char.PrimaryPart.AssemblyLinearVelocity=Vector3.zero
		human:EquipTool(pl.Backpack["Train Remote"])
		task.wait(.28)
		row.cut=invoke("cut",dummy:GetAttribute("TrainId"),dummy,q,dir)
		assert(q.RopeConstraint.Attachment1==q.Attachment and p.RopeConstraint.Attachment1==p.Attachment
			and d:GetAttribute("RimForceLbf")==0 and not d:GetAttribute("HelperConnected"),"server cut")
		table.insert(report.rows,row)
	end)
	if not ok then table.insert(report.errors,{id=display,message=tostring(issue)}) end
	leave()
	if dummy then dummy:Destroy() end
	if engine then engine:Destroy() end
	task.wait(.18)
end
event:Destroy()
return json(report)
