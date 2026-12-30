-- Play Solo Server, after CarPrepare on Server and CarClient on Client.
-- Exercise every car on the installed client. No live remote is retained.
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
local event=assert(game.ReplicatedStorage:FindFirstChild("RailCarRenderTest"))
local previous=pl.ReplicationFocus
local report={rows={},errors={},axles=0,trucks=0}
local expected={["stock-004"]=16,["stock-018"]=12,["stock-019"]=20,["stock-020"]=16,
	["stock-026"]=30,["stock-028"]=12,["stock-029"]=38,["stock-032"]=16,["stock-033"]=20,
	["stock-056"]=24,["stock-058"]=16,["stock-061"]=4,["stock-090"]=20,["stock-098"]=28}
for _,id in sets do
	local m
	local ok,err=pcall(function()
		m=spawnUnit(id)
		local count,n=0,0
		for _,unit in m:GetChildren() do
			if not unit:IsA("Model") then continue end
			n+=1
			local key=id.."/"..n
			unit:SetAttribute("CarProbe",key)
			pl.ReplicationFocus=unit.RailBody
			pl:RequestStreamAroundAsync(unit.RailBody.Position,3)
			task.wait(.1)
			local row=event:InvokeClient(pl,key)
			assert(row and not row.error,row and row.error or "no response")
			table.insert(report.rows,row)
			count+=row.axles
			report.axles+=row.axles
			if row.trucks then report.trucks+=2 end
			if row.angle>.01 or row.worst>.015 then table.insert(report.errors,key.." pose") end
		end
		assert(count==expected[id],"expected "..expected[id].." axles, got "..count)
	end)
	pl.ReplicationFocus=previous
	if m then m:Destroy() end
	if not ok then table.insert(report.errors,id.." "..tostring(err)) end
	task.wait(.1)
end
event:InvokeClient(pl,"restore")
event:Destroy()
assert((#report.rows==65 and report.axles==272 and report.trucks==130) or #report.errors>0,"rolling stock totals")
return json(report)
