-- Server after RenderPrepare and RenderClient. Fresh spawns, local
-- observer only. Remove the test remote and restore camera and streaming.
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
local event=assert(game.ReplicatedStorage:FindFirstChild("RailFleetRenderTest"))
local previous=pl.ReplicationFocus
local report={rows={},errors={}}
for _,id in locos do
	local m
	local ok,r=pcall(function()
		m=spawnUnit(id)
		pl.ReplicationFocus=m.RailEngine
		pl:RequestStreamAroundAsync(m.RailEngine.Position,4)
		return event:InvokeClient(pl,id)
	end)
	pl.ReplicationFocus=previous
	if m then m:Destroy() end
	if ok and type(r)=="table" and not r.error then
		table.insert(report.rows,r)
		if #r.errors>0 then table.insert(report.errors,{id=id,error=table.concat(r.errors,",")}) end
	else
		table.insert(report.errors,{id=id,error=if type(r)=="table" then r.error else tostring(r)})
	end
	task.wait(.08)
end
event:InvokeClient(pl,"restore")
event:Destroy()
return json(report)
